import 'dart:async';

import 'package:flutter/foundation.dart';

import 'harbor_event.dart';

typedef HarborPersistenceCallback = Future<void> Function(HarborEvent event);
typedef HarborPersistenceErrorCallback =
    void Function(Object error, StackTrace stackTrace);

/// Runtime statistics for a [DialogHarbor] instance.
@immutable
class HarborStats {
  const HarborStats({
    required this.totalEventsDispatched,
    required this.totalEventsBuffered,
    required this.droppedEvents,
    required this.pendingEvents,
    required this.maxPendingEvents,
    required this.hasListener,
  });

  final int totalEventsDispatched;
  final int totalEventsBuffered;
  final int droppedEvents;
  final int pendingEvents;
  final int maxPendingEvents;
  final bool hasListener;
}

/// Reliable buffered delivery for dialog-style app intents.
class DialogHarbor {
  DialogHarbor({
    this.eventTtl = const Duration(minutes: 15),
    this.maxPendingEvents = 100,
    DateTime Function()? clock,
    HarborPersistenceCallback? persistenceCallback,
    HarborPersistenceErrorCallback? onPersistenceError,
  }) : _clock = clock ?? DateTime.now,
       _persistenceCallback = persistenceCallback,
       _onPersistenceError = onPersistenceError {
    _controller = StreamController<HarborEvent>.broadcast(
      onListen: _flushPendingEvents,
    );
  }

  final Duration eventTtl;
  final int maxPendingEvents;
  final DateTime Function() _clock;

  HarborPersistenceCallback? _persistenceCallback;
  HarborPersistenceErrorCallback? _onPersistenceError;

  final List<_BufferedEvent> _pendingEvents = <_BufferedEvent>[];

  late final StreamController<HarborEvent> _controller;

  int _droppedEvents = 0;
  int _totalEventsDispatched = 0;
  int _totalEventsBuffered = 0;

  /// Broadcast stream of delivered harbor events.
  Stream<HarborEvent> get stream => _controller.stream;

  /// Current runtime counters for observability and debugging.
  HarborStats get stats => HarborStats(
    totalEventsDispatched: _totalEventsDispatched,
    totalEventsBuffered: _totalEventsBuffered,
    droppedEvents: _droppedEvents,
    pendingEvents: _pendingEvents.length,
    maxPendingEvents: maxPendingEvents,
    hasListener: _controller.hasListener,
  );

  /// Registers the callback used to persist critical events while detached.
  void registerPersistenceCallback(HarborPersistenceCallback callback) {
    _persistenceCallback = callback;
  }

  /// Registers a callback for persistence failures.
  void registerPersistenceErrorCallback(
    HarborPersistenceErrorCallback callback,
  ) {
    _onPersistenceError = callback;
  }

  /// Dispatches an event to listeners or buffers it until a listener attaches.
  void dispatch(HarborEvent event) {
    _totalEventsDispatched++;

    if (_controller.hasListener) {
      _controller.add(event);
      return;
    }

    if (_persistenceCallback != null && event.isCritical) {
      unawaited(
        _persistenceCallback!(event).catchError((Object error, StackTrace st) {
          _onPersistenceError?.call(error, st);
        }),
      );
    }

    if (_pendingEvents.length >= maxPendingEvents) {
      final evictionIndex = _findEvictionIndex();
      _pendingEvents.removeAt(evictionIndex);
      _droppedEvents++;
    }

    _pendingEvents.add(_BufferedEvent(bufferedAt: _clock(), event: event));
    _totalEventsBuffered++;
  }

  /// Clears any currently buffered events.
  void clear() {
    _pendingEvents.clear();
  }

  /// Disposes the internal stream controller.
  Future<void> dispose() => _controller.close();

  void _flushPendingEvents() {
    if (_pendingEvents.isEmpty) {
      return;
    }

    final now = _clock();
    final eventsToFlush = <HarborEvent>[];

    for (final entry in _pendingEvents) {
      final age = now.difference(entry.bufferedAt);
      if (age > eventTtl && !entry.event.isCritical) {
        _droppedEvents++;
        continue;
      }
      eventsToFlush.add(entry.event);
    }

    _pendingEvents.clear();

    for (final event in eventsToFlush) {
      _controller.add(event);
    }
  }

  int _findEvictionIndex() {
    var evictionIndex = 0;
    var lowestPriority = HarborPriority.high.index + 1;

    for (var i = 0; i < _pendingEvents.length; i++) {
      final priority = _pendingEvents[i].event.priority.index;
      if (priority < lowestPriority) {
        lowestPriority = priority;
        evictionIndex = i;
        if (priority == HarborPriority.low.index) {
          break;
        }
      }
    }

    return evictionIndex;
  }
}

class _BufferedEvent {
  const _BufferedEvent({required this.bufferedAt, required this.event});

  final DateTime bufferedAt;
  final HarborEvent event;
}
