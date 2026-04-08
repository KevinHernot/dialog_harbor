import 'package:dialog_harbor/dialog_harbor.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DialogHarbor', () {
    late DialogHarbor harbor;

    setUp(() {
      harbor = DialogHarbor();
    });

    tearDown(() async {
      await harbor.dispose();
    });

    test('package metadata is exposed', () {
      expect(DialogHarborPackage.name, 'dialog_harbor');
      expect(DialogHarborPackage.version, '0.1.0-dev');
    });

    test('dispatches events to all active listeners', () async {
      final events = <HarborEvent>[];

      final subA = harbor.stream.listen(events.add);
      final subB = harbor.stream.listen(events.add);

      const event = BasicHarborEvent(
        type: 'incoming_call',
        deduplicationId: 'incoming_call_1',
      );

      harbor.dispatch(event);
      await Future<void>.delayed(Duration.zero);

      expect(events, [event, event]);

      await subA.cancel();
      await subB.cancel();
    });

    test('buffers events until a listener attaches', () async {
      const event = BasicHarborEvent(
        type: 'approval_request',
        deduplicationId: 'approval_request_1',
      );

      harbor.dispatch(event);

      final received = <HarborEvent>[];
      final sub = harbor.stream.listen(received.add);
      await Future<void>.delayed(Duration.zero);

      expect(received, [event]);
      await sub.cancel();
    });

    test('flushes buffered events in FIFO order', () async {
      const first = BasicHarborEvent(type: 'a', deduplicationId: 'a_1');
      const second = BasicHarborEvent(type: 'b', deduplicationId: 'b_1');
      const third = BasicHarborEvent(type: 'c', deduplicationId: 'c_1');

      harbor.dispatch(first);
      harbor.dispatch(second);
      harbor.dispatch(third);

      final received = <HarborEvent>[];
      final sub = harbor.stream.listen(received.add);
      await Future<void>.delayed(Duration.zero);

      expect(received, [first, second, third]);
      await sub.cancel();
    });

    test('drops stale non-critical events but keeps critical ones', () async {
      var now = DateTime(2026, 1, 1, 12);
      final timedHarbor = DialogHarbor(
        eventTtl: const Duration(minutes: 5),
        clock: () => now,
      );

      try {
        const stale = BasicHarborEvent(
          type: 'toast',
          deduplicationId: 'toast_1',
        );
        const critical = BasicHarborEvent(
          type: 'incoming_call',
          deduplicationId: 'incoming_call_9',
          isCritical: true,
          priority: HarborPriority.high,
        );

        timedHarbor.dispatch(stale);
        timedHarbor.dispatch(critical);
        now = now.add(const Duration(minutes: 10));

        final received = <HarborEvent>[];
        final sub = timedHarbor.stream.listen(received.add);
        await Future<void>.delayed(Duration.zero);

        expect(received, [critical]);
        await sub.cancel();
      } finally {
        await timedHarbor.dispose();
      }
    });

    test('persists critical events when no listener is attached', () async {
      final persisted = <HarborEvent>[];

      harbor.registerPersistenceCallback((event) async {
        persisted.add(event);
      });

      const event = BasicHarborEvent(
        type: 'incoming_call',
        deduplicationId: 'incoming_call_5',
        isCritical: true,
        priority: HarborPriority.high,
      );

      harbor.dispatch(event);
      await Future<void>.delayed(Duration.zero);

      expect(persisted, [event]);
    });

    test('stats reflect buffered and dropped events', () async {
      final limitedHarbor = DialogHarbor(maxPendingEvents: 1);

      try {
        limitedHarbor.dispatch(
          const BasicHarborEvent(
            type: 'toast',
            deduplicationId: 'toast_1',
            priority: HarborPriority.low,
          ),
        );
        limitedHarbor.dispatch(
          const BasicHarborEvent(
            type: 'incoming_call',
            deduplicationId: 'incoming_call_22',
            isCritical: true,
            priority: HarborPriority.high,
          ),
        );

        final stats = limitedHarbor.stats;
        expect(stats.totalEventsDispatched, 2);
        expect(stats.totalEventsBuffered, 2);
        expect(stats.droppedEvents, 1);
        expect(stats.pendingEvents, 1);
      } finally {
        await limitedHarbor.dispose();
      }
    });

    test('evicts the lowest-priority buffered event first', () async {
      final limitedHarbor = DialogHarbor(maxPendingEvents: 2);

      try {
        const high = BasicHarborEvent(
          type: 'incoming_call',
          deduplicationId: 'incoming_call_11',
          isCritical: true,
          priority: HarborPriority.high,
        );
        const low = BasicHarborEvent(
          type: 'toast',
          deduplicationId: 'toast_11',
          priority: HarborPriority.low,
        );
        const normal = BasicHarborEvent(
          type: 'approval_request',
          deduplicationId: 'approval_request_11',
        );

        limitedHarbor.dispatch(high);
        limitedHarbor.dispatch(low);
        limitedHarbor.dispatch(normal);

        final received = <HarborEvent>[];
        final sub = limitedHarbor.stream.listen(received.add);
        await Future<void>.delayed(Duration.zero);

        expect(received, [high, normal]);
        await sub.cancel();
      } finally {
        await limitedHarbor.dispose();
      }
    });

    test('clear removes pending events', () async {
      harbor.dispatch(
        const BasicHarborEvent(
          type: 'approval_request',
          deduplicationId: 'approval_request_99',
        ),
      );

      harbor.clear();

      final received = <HarborEvent>[];
      final sub = harbor.stream.listen(received.add);
      await Future<void>.delayed(Duration.zero);

      expect(received, isEmpty);
      await sub.cancel();
    });
  });
}
