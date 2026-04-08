import 'dart:async';

import 'package:dialog_harbor/dialog_harbor.dart';
import 'package:flutter/material.dart';

void main() {
  runApp(const ExampleApp());
}

class ExampleApp extends StatelessWidget {
  const ExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Dialog Harbor Example',
      theme: ThemeData(colorSchemeSeed: Colors.teal),
      home: const ExampleHomePage(),
    );
  }
}

class ExampleHomePage extends StatefulWidget {
  const ExampleHomePage({super.key});

  @override
  State<ExampleHomePage> createState() => _ExampleHomePageState();
}

class _ExampleHomePageState extends State<ExampleHomePage> {
  late final DialogHarbor _harbor;
  StreamSubscription<HarborEvent>? _subscription;
  final List<String> _events = <String>[];
  final List<String> _persisted = <String>[];

  @override
  void initState() {
    super.initState();
    _harbor = DialogHarbor();
    _harbor.registerPersistenceCallback((event) async {
      setState(() {
        _persisted.add(event.deduplicationId);
      });
    });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    unawaited(_harbor.dispose());
    super.dispose();
  }

  void _attachListener() {
    _subscription ??= _harbor.stream.listen((event) {
      setState(() {
        _events.add('${event.type} (${event.deduplicationId})');
      });
    });
    setState(() {});
  }

  void _dispatchBuffered() {
    _harbor.dispatch(
      const BasicHarborEvent(
        type: 'approval_request',
        deduplicationId: 'approval_request_1',
        priority: HarborPriority.normal,
      ),
    );
    setState(() {});
  }

  void _dispatchCritical() {
    _harbor.dispatch(
      const BasicHarborEvent(
        type: 'incoming_call',
        deduplicationId: 'incoming_call_1',
        isCritical: true,
        priority: HarborPriority.high,
        payload: <String, Object?>{'caller': 'Kevin'},
      ),
    );
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final stats = _harbor.stats;

    return Scaffold(
      appBar: AppBar(title: const Text('Dialog Harbor Example')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: <Widget>[
                FilledButton(
                  onPressed: _attachListener,
                  child: Text(
                    _subscription == null
                        ? 'Attach listener'
                        : 'Listener attached',
                  ),
                ),
                FilledButton(
                  onPressed: _dispatchBuffered,
                  child: const Text('Dispatch buffered event'),
                ),
                FilledButton(
                  onPressed: _dispatchCritical,
                  child: const Text('Dispatch critical event'),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              'Stats: dispatched=${stats.totalEventsDispatched}, '
              'buffered=${stats.totalEventsBuffered}, '
              'dropped=${stats.droppedEvents}, '
              'pending=${stats.pendingEvents}, '
              'hasListener=${stats.hasListener}',
            ),
            const SizedBox(height: 20),
            const Text('Persisted critical events:'),
            Expanded(
              child: ListView(
                children: <Widget>[
                  ..._persisted.map(Text.new),
                  const SizedBox(height: 12),
                  const Text('Delivered events:'),
                  ..._events.map(Text.new),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
