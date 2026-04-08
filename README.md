# Dialog Harbor

[![CI](https://github.com/KevinHernot/dialog_harbor/actions/workflows/ci.yml/badge.svg)](https://github.com/KevinHernot/dialog_harbor/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)
[![Release](https://img.shields.io/github/v/tag/KevinHernot/dialog_harbor?label=release)](https://github.com/KevinHernot/dialog_harbor/releases)

Reliable dialog-intent delivery for Flutter apps.

`dialog_harbor` is an early open-source extraction from Hopen's client-side dialog reliability system. This first release focuses on one reusable core primitive: buffering and safely delivering dialog events when listeners attach late, apps reconnect, or critical intents need persistence hooks.

## Status

Experimental, but real and usable.

## What Is Included Today

- buffered broadcast delivery for dialog events
- TTL-based eviction for stale non-critical events
- priority-aware overflow eviction
- persistence callbacks for critical events
- simple event model for app integration

## Quick Start

```dart
import 'package:dialog_harbor/dialog_harbor.dart';

void main() async {
  final harbor = DialogHarbor();

  harbor.registerPersistenceCallback((event) async {
    print('persisting critical event: ${event.deduplicationId}');
  });

  harbor.dispatch(
    const BasicHarborEvent(
      type: 'incoming_call',
      deduplicationId: 'incoming_call_42',
      isCritical: true,
      priority: HarborPriority.high,
      payload: {'callerName': 'Kevin'},
    ),
  );

  final sub = harbor.stream.listen((event) {
    print('show dialog for ${event.type}');
  });

  await Future<void>.delayed(Duration.zero);
  await sub.cancel();
  await harbor.dispose();
}
```

## Package Focus

This package currently ships the reliability core, not a full widget library.

The next extraction candidates are documented in [docs/EXTRACTION_PLAN.md](docs/EXTRACTION_PLAN.md).

## Development

```bash
flutter test
```

## Examples

- [example](example)
- [docs/API.md](docs/API.md)

## License

[MIT](LICENSE)
