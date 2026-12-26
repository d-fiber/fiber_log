<h1 align="center">fiber_log</h1>

<p align="center">
  <strong>The logs of your Flutter app, kept on the device in an encrypted database.</strong>
</p>

<p align="center">
  <a href="https://pub.dev/packages/fiber_log"><img src="https://img.shields.io/pub/v/fiber_log.svg" alt="pub version"></a>
  <a href="https://github.com/d-fiber/fiber_log/actions/workflows/ci.yml"><img src="https://github.com/d-fiber/fiber_log/actions/workflows/ci.yml/badge.svg?branch=main" alt="CI"></a>
  <a href="https://pub.dev/packages/fiber_log/score"><img src="https://img.shields.io/pub/points/fiber_log" alt="pub points"></a>
  <a href="https://github.com/d-fiber/fiber_log/blob/main/LICENSE"><img src="https://img.shields.io/badge/license-proprietary-lightgrey.svg" alt="License"></a>
</p>

<p align="center">
  <a href="https://pub.dev/documentation/fiber_log/latest/">API reference</a> |
  <a href="https://github.com/d-fiber/fiber_log/blob/main/example/lib/main.dart">Example</a> |
  <a href="https://github.com/d-fiber/fiber_log/blob/main/CHANGELOG.md">Changelog</a>
</p>

Each launch is a run that records the app and the device it ran on, and each entry records the context it was written in. Nothing leaves the device unless your app sends it.

## Features

- **Context with every entry.** The screen, the app state, the network, the battery, the memory, the heat and the display at the moment of the entry.
- **Private by default.** The logs live in the encrypted database of [fiber_database](https://pub.dev/packages/fiber_database), which only the app can read.
- **Ready to replay.** `Logan.logs.toJson` exports the logs as JSON, so a developer can replay a bug on their side.
- **Kept 30 days at most.** Entries older than `keepFor` are deleted on their own at launch and about once a day after, and `keepFor` never goes past 30 days, its default.
- **Write-only access.** Code that only writes entries imports `package:fiber_log/write.dart`, which cannot read or delete the logs.
- **Uncaught errors kept.** Logan writes the errors nothing caught, and hands each one to the `Logan.uncaughtListeners` first, so another package can keep them too without replacing `FlutterError.onError`.
- **Console mode.** `Logan.initializeConsole` logs without a database, for a web page without `sqlite3.wasm` or a test without SQLite.

## Installation

```sh
flutter pub add fiber_log
```

The `pubspec.yaml` of the app encrypts the database with SQLite3MultipleCiphers:

```yaml
hooks:
  user_defines:
    sqlite3:
      source: sqlite3mc
```

## Quick start

```dart
import 'package:fiber_log/fiber_log.dart';
import 'package:material_ui/material_ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Logan.initialize(device: const LogDeviceSource.none());
  log.info(message: 'App started.');
  runApp(MaterialApp(navigatorObservers: [LogNavigatorObserver()], home: const Placeholder()));
}
```

`LogDeviceSource.none()` reports no device reading; an app passes its own `LogDeviceSource` to record the battery, the network and the rest.

Without the database, the entries are printed to the console in a debug build and the last 500 are kept in memory:

```dart
await Logan.initializeConsole();
log.info(message: 'Page shown.');
final latest = Logan.recentEntries.value.last; // Page shown.
```

The logs are read through `Logan.logs`: a selector says which entries, then `value`, `stream` or `delete()` says what to do with them:

```dart
final errors = Logan.logs.atLeast(LogSeverity.error).value;
Logan.logs.tag(const LogTag('sync')).count.stream.listen(print);
final crashed = Logan.logs.run(Logan.run!.previousRunId!).value;
Logan.logs.before(DateTime.now().subtract(const Duration(days: 7))).delete();
Logan.logs.all.delete();
```

## Documentation

- [API reference](https://pub.dev/documentation/fiber_log/latest/) for `Logan`, the levels, the tags and the export.
- [Example](https://github.com/d-fiber/fiber_log/blob/main/example/lib/main.dart) for a screen that writes entries, lists them live and exports them.
- [Changelog](https://github.com/d-fiber/fiber_log/blob/main/CHANGELOG.md) for the changes of each version.

## License

Copyright (C) 2026 Fiber. All rights reserved. The terms are in [LICENSE](https://github.com/d-fiber/fiber_log/blob/main/LICENSE).
