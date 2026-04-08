import 'package:flutter/foundation.dart';

/// Priority used when the harbor must evict buffered events.
enum HarborPriority { low, normal, high }

/// Base contract for events that travel through [DialogHarbor].
abstract class HarborEvent {
  const HarborEvent();

  String get type;
  String get deduplicationId;

  bool get isCritical => false;
  HarborPriority get priority => HarborPriority.normal;
  Object? get payload => null;

  Map<String, Object?>? toJsonMap() => null;
}

/// Simple built-in event type for apps that do not need a custom class.
@immutable
class BasicHarborEvent extends HarborEvent {
  const BasicHarborEvent({
    required this.type,
    required this.deduplicationId,
    this.isCritical = false,
    this.priority = HarborPriority.normal,
    this.payload,
    Map<String, Object?>? jsonData,
  }) : _jsonData = jsonData;

  @override
  final String type;

  @override
  final String deduplicationId;

  @override
  final bool isCritical;

  @override
  final HarborPriority priority;

  @override
  final Object? payload;

  final Map<String, Object?>? _jsonData;

  @override
  Map<String, Object?>? toJsonMap() => _jsonData;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BasicHarborEvent &&
          runtimeType == other.runtimeType &&
          type == other.type &&
          deduplicationId == other.deduplicationId &&
          isCritical == other.isCritical &&
          priority == other.priority &&
          mapEquals(_jsonData, other._jsonData) &&
          payload == other.payload;

  @override
  int get hashCode =>
      Object.hash(type, deduplicationId, isCritical, priority, payload);
}
