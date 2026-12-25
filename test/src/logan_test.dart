// Copyright (C) 2026 Fiber
//
// All rights reserved. This script, including its code and logic, is the
// exclusive property of Fiber. Redistribution, reproduction,
// or modification of any part of this script is strictly prohibited
// without prior written permission from Fiber.
//
// Conditions of use:
// - The code may not be copied, duplicated, or used, in whole or in part,
//   for any purpose without explicit authorization.
// - Redistribution of this code, with or without modification, is not
//   permitted unless expressly agreed upon by Fiber.
// - The name "Fiber" and any associated branding, logos, or
//   trademarks may not be used to endorse or promote derived products
//   or services without prior written approval.
//
// Disclaimer:
// THIS SCRIPT AND ITS CODE ARE PROVIDED "AS IS" WITHOUT WARRANTY OF ANY KIND,
// EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE, OR NON-INFRINGEMENT. IN NO EVENT SHALL
// Fiber BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL,
// EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING BUT NOT LIMITED TO LOSS OF USE,
// DATA, PROFITS, OR BUSINESS INTERRUPTION) ARISING OUT OF OR RELATED TO THE USE
// OR INABILITY TO USE THIS SCRIPT, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
//
// Unauthorized copying or reproduction of this script, in whole or in part,
// is a violation of applicable intellectual property laws and will result
// in legal action.

import 'dart:convert';

import 'package:fiber_database/fiber_database.dart';
import 'package:fiber_log/fiber_log.dart';
import 'package:fiber_log/testing.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/common.dart' show CommonDatabase;
import 'package:sqlite3/sqlite3.dart' hide Database;

import '../support/fake_device_source.dart';
import '../support/other_module.dart';
import '../support/scenario_log.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeDeviceSource device;

  Future<void> initialize([CommonDatabase? database]) =>
      startLogForTest(device: device, database: database ?? sqlite3.openInMemory());

  setUp(() => device = FakeDeviceSource());

  tearDown(() async {
    await Logan.dispose();
    await device.close();
  });

  test('a run gets an id made of its date and starts running', () async {
    // Arrange
    final id = RegExp(r'^\d{8}T\d{6}Z-[0-9a-f]{16}$');

    // Act
    await initialize();

    // Assert
    expect(Logan.run!.id, matches(id));
    expect(Logan.run!.ending, RunEnding.running);
    expect(keptRuns(), hasLength(1));
  });

  test('the entries written before initialize go to the run', () async {
    // Arrange
    Logan.info(message: 'Before initialize.');

    // Act
    await initialize();

    // Assert
    final entries = currentEntries();
    expect(entries.map((entry) => entry.message), contains('Before initialize.'));
  });

  test('an entry keeps its error, its data and its tag', () async {
    // Arrange
    await initialize();
    final stackTrace = StackTrace.current;

    // Act
    Logan.error(
      message: 'Payment refused.',
      error: const FormatException('bad amount'),
      stackTrace: stackTrace,
      tag: const LogTag('payment'),
      data: {'items': 3, 'at': DateTime.utc(2026)},
    );

    // Assert
    final entry = currentEntries().last;
    expect(entry.severity, LogSeverity.error);
    expect(entry.tag, const LogTag('payment'));
    expect(entry.error!.type, 'FormatException');
    expect(entry.error!.stackTrace, stackTrace.toString());
    expect(entry.data, {'items': 3, 'at': '2026-01-01T00:00:00.000Z'});
  });

  test('an entry of every severity is written, trace included', () async {
    // Arrange
    await initialize();

    // Act
    for (final severity in LogSeverity.values) {
      Logan.log(severity: severity, message: severity.name);
    }

    // Assert
    final severities = currentEntries().map((entry) => entry.severity);
    expect(severities, LogSeverity.values);
  });

  test('a trace entry describes its error once', () async {
    // Arrange
    await initialize();
    final error = _CountingError();

    // Act
    Logan.log(severity: LogSeverity.trace, message: 'Traced.', error: error);

    // Assert
    expect(error.descriptions, 1);
    expect(currentEntries().single.error!.type, '_CountingError');
  });

  test('entries reads from a severity up', () async {
    // Arrange
    await initialize();
    Logan.info(message: 'Info.');
    Logan.error(message: 'Error.');

    // Act
    final entries = Logan.logs
        .where(LogQuery(runs: {Logan.run!.id}, minSeverity: LogSeverity.error, order: LogOrder.oldestFirst))
        .value;

    // Assert
    expect(entries.map((entry) => entry.message), ['Error.']);
  });

  test('a change of network is written and carried by the next entries', () async {
    // Arrange
    await initialize();
    device.networks.add(const LogNetworkReading(kind: LogNetworkKind.wifi, isOnline: true));

    // Act
    device.networks.add(const LogNetworkReading(kind: LogNetworkKind.cellular, isOnline: false));
    Logan.info(message: 'Sync failed.');

    // Assert
    final entries = currentEntries();
    final change = entries.singleWhere((entry) => entry.tag == LogTag.network);
    expect(change.message, 'The network is cellular, offline.');
    expect(entries.last.context.network, LogNetworkKind.cellular);
    expect(entries.last.context.isOnline, isFalse);
  });

  test('a change of screen is written with the screen on top', () async {
    // Arrange
    await initialize();
    final observer = LogNavigatorObserver();
    final route = PageRouteBuilder<void>(
      settings: const RouteSettings(name: '/cart'),
      pageBuilder: (context, animation, secondaryAnimation) => const SizedBox(),
    );

    // Act
    observer.didPush(route, null);
    Logan.info(message: 'Cart shown.');

    // Assert
    final entries = currentEntries();
    expect(entries.map((entry) => entry.message), contains('Opened /cart.'));
    expect(entries.last.context.route, '/cart');
  });

  test('an uncaught Flutter error is written', () async {
    // Arrange
    await initialize();

    // Act
    FlutterError.onError!(FlutterErrorDetails(exception: StateError('broken layout')));

    // Assert
    final entry = currentEntries().last;
    expect(entry.tag, LogTag.uncaught);
    expect(entry.severity, LogSeverity.error);
    expect(entry.error!.type, 'StateError');
  });

  test('the run is described by the platform in the background', () async {
    // Arrange
    await initialize();

    // Act
    await Logan.described;

    // Assert
    final run = keptRuns().single;
    expect(run.app.version, '1.4.0');
    expect(run.app.buildNumber, '42');
    expect(run.device.model, 'iPhone15,2');
    expect(run.device.osVersion, '17.4');
  });

  test('toJson gives the runs and their entries as JSON', () async {
    // Arrange
    await initialize();
    Logan.warning(message: 'Slow screen.', data: {'milliseconds': 900});

    // Act
    final json = jsonDecode(Logan.logs.toJson()) as Map<String, Object?>;

    // Assert
    final runs = json['runs']! as List<Object?>;
    final run = runs.single! as Map<String, Object?>;
    final entries = run['entries']! as List<Object?>;
    expect(json['format'], 'log');
    expect(run['id'], Logan.run!.id.value);
    expect(entries.map((entry) => (entry! as Map<String, Object?>)['message']), contains('Slow screen.'));
  });

  test('a writer gives its tag to the entries that give none', () async {
    // Arrange
    await initialize();
    const writer = LogWriter(LogTag('payment'));

    // Act
    writer
      ..info(message: 'Cart paid.')
      ..warning(message: 'Card expires soon.', tag: const LogTag('card'));

    // Assert
    final entries = currentEntries();
    expect(entries[entries.length - 2].tag, const LogTag('payment'));
    expect(entries.last.tag, const LogTag('card'));
  });

  test('runs throws before initialize', () {
    // Arrange
    List<LogRunSummary> read() => Logan.logs.runs.value;

    // Act
    final reading = expectLater(
      read,
      throwsA(isA<LogException>().having((failure) => failure.code, 'code', LogErrorCode.notInitialized)),
    );

    // Assert
    return reading;
  });

  test('the logs live in the log tables of the database of the app', () async {
    // Arrange
    final database = sqlite3.openInMemory();

    // Act
    await initialize(database);

    // Assert
    final tables = database
        .select(
          "SELECT name FROM sqlite_master WHERE type = 'table' "
          "AND name LIKE 'logan_%' ORDER BY name",
        )
        .map((row) => row['name']);
    expect(tables, ['logan_contexts', 'logan_entries', 'logan_runs']);
    expect(Database.versionOf(ModuleName('logan')), 3);
  });

  test('dispose leaves the database open for another module', () async {
    // Arrange
    final other = await Database.open(module: const OtherModule(), database: sqlite3.openInMemory());
    addTearDown(other.release);
    await initialize();

    // Act
    await Logan.dispose();

    // Assert
    expect(Database.isInitialized.value, isTrue);
    expect(other.database.select('SELECT * FROM other_notes'), isEmpty);
  });

  test('another module releasing its lease while Logan starts keeps the '
      'database open', () async {
    // Arrange
    final other = await Database.open(module: const OtherModule(), database: sqlite3.openInMemory());
    final starting = initialize();

    // Act
    other.release();
    await starting;

    // Assert
    expect(Database.isInitialized.value, isTrue);
    expect(keptRuns(), hasLength(1));
  });

  test('dispose closes the database when Logan held the last lease', () async {
    // Arrange
    await initialize();

    // Act
    await Logan.dispose();

    // Assert
    expect(Database.isInitialized.value, isFalse);
  });

  group('isInitialized', () {
    test('is false before initialize', () {
      // Arrange
      final isInitialized = Logan.isInitialized;

      // Act
      final isReady = isInitialized.value;

      // Assert
      expect(isReady, isFalse);
    });

    test('is true once initialize completes', () async {
      // Arrange
      final isInitialized = Logan.isInitialized;

      // Act
      await initialize();

      // Assert
      expect(isInitialized.value, isTrue);
    });

    test('is false again after dispose', () async {
      // Arrange
      await initialize();

      // Act
      await Logan.dispose();

      // Assert
      expect(Logan.isInitialized.value, isFalse);
    });

    test('its stream follows one initialize and dispose', () async {
      // Arrange
      final values = <bool>[];
      final subscription = Logan.isInitialized.stream.listen(values.add);

      // Act
      await initialize();
      await Logan.dispose();
      await settle();

      // Assert
      expect(values, [false, true, false]);
      await subscription.cancel();
    });

    test('stays false when the run fails to start', () async {
      // Arrange
      final values = <bool>[];
      final subscription = Logan.isInitialized.stream.listen(values.add);

      // Act
      final initializing = startLogForTest(device: _UnreachableNetworkSource(), database: sqlite3.openInMemory());

      // Assert
      await expectLater(initializing, throwsLogException(LogErrorCode.unavailable));
      expect(Logan.isInitialized.value, isFalse);
      expect(values, [false]);
      await subscription.cancel();
    });

    test('stays false when initialize throws', () async {
      // Arrange
      final values = <bool>[];
      final subscription = Logan.isInitialized.stream.listen(values.add);

      // Act
      final initializing = startLogForTest(
        options: const LogOptions(keepFor: Duration.zero),
        database: sqlite3.openInMemory(),
      );

      // Assert
      await expectLater(initializing, throwsLogException(LogErrorCode.invalidKeepFor));
      expect(Logan.isInitialized.value, isFalse);
      expect(values, [false]);
      await subscription.cancel();
    });
  });

  testWidgets('initialize and dispose complete in the fake time of a widget '
      'test', (tester) async {
    // Arrange
    await startLogForTest(database: sqlite3.openInMemory());

    // Act
    await Logan.dispose();

    // Assert
    expect(Logan.isInitialized.value, isFalse);
    expect(Database.isInitialized.value, isFalse);
  });
}

final class _CountingError extends Error {
  int descriptions = 0;

  @override
  String toString() {
    descriptions++;
    return 'CountingError';
  }
}

/// A device whose network cannot be followed, so that starting the run
/// throws after the database is open.
final class _UnreachableNetworkSource extends FakeDeviceSource {
  @override
  Stream<LogNetworkReading> get network => throw const _NoNetwork();
}

/// The failure of [_UnreachableNetworkSource.network].
final class _NoNetwork implements Exception {
  const _NoNetwork();
}
