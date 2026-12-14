# fiber_log

[![pub package](https://img.shields.io/pub/v/fiber_log.svg)](https://pub.dev/packages/fiber_log)
[![CI](https://github.com/d-fiber/fiber_log/actions/workflows/ci.yml/badge.svg)](https://github.com/d-fiber/fiber_log/actions/workflows/ci.yml)

The logs of your Flutter app, kept on the device in an encrypted database.

Each launch is a run that records the app and device it ran on, and each entry records the context it was written in: the screen, the app state, the network, the battery, the memory, the heat and the display. Nothing leaves the device unless your app sends it, for example as the JSON of `Log.logs.toJson`, to replay a bug on the developer side.

## Installation

```sh
dart pub add fiber_log
```

The logs live in the database of [fiber_database](https://pub.dev/packages/fiber_database), which the `pubspec.yaml` of the app encrypts with SQLite3MultipleCiphers:

```yaml
hooks:
  user_defines:
    sqlite3:
      source: sqlite3mc
```

## Usage

```dart
import 'package:fiber_log/fiber_log.dart';
import 'package:material_ui/material_ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Log.initialize(device: const LogDeviceSource.none());
  log.info(message: 'App started.');
  runApp(MaterialApp(navigatorObservers: [LogNavigatorObserver()], home: const Placeholder()));
}
```

Code that only writes entries imports `package:fiber_log/write.dart`, which cannot read or delete the logs. See the [example app](https://github.com/d-fiber/fiber_log/blob/main/example/lib/main.dart) for a screen that writes entries, lists them live and exports them.

The changes are in [CHANGELOG.md](https://github.com/d-fiber/fiber_log/blob/main/CHANGELOG.md).
