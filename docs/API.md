# API Overview

## Core Concepts

### `DialogHarbor`

`DialogHarbor` is the central reliability primitive.

It provides:

- buffered event delivery for late listeners
- TTL eviction for stale non-critical events
- priority-aware overflow eviction
- persistence hooks for critical events

### `HarborEvent`

`HarborEvent` is the base interface for events handled by the harbor.

Required:

- `type`
- `deduplicationId`

Optional:

- `isCritical`
- `priority`
- `payload`
- `toJsonMap()`

### `BasicHarborEvent`

`BasicHarborEvent` is the built-in simple event implementation for apps that do not need a custom class hierarchy.

## Typical Flow

```dart
final harbor = DialogHarbor();

harbor.registerPersistenceCallback((event) async {
  // Save to SQLite, local storage, or your own queue.
});

final sub = harbor.stream.listen((event) {
  // Show dialog or enqueue UI work.
});

harbor.dispatch(
  const BasicHarborEvent(
    type: 'incoming_call',
    deduplicationId: 'incoming_call_42',
    isCritical: true,
    priority: HarborPriority.high,
  ),
);
```

## Stats

Use `harbor.stats` to inspect runtime behavior:

- total dispatched
- total buffered
- dropped events
- current pending count
- whether a listener is attached

## When To Use This Package

Good fit:

- modal prompts that may arrive before UI init
- incoming-call or approval flows
- reconnect-sensitive intent delivery
- apps that need reliability without adopting a full event bus

Less ideal:

- fully durable workflow orchestration across devices
- heavy offline sync engines
- complete navigation frameworks

