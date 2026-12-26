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

import 'dart:async';

import 'package:fiber_database/fiber_database.dart';
import 'package:fiber_log/fiber_log.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart' hide Database;

import '../support/fake_device_source.dart';
import '../support/scenario_log.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(Logan.dispose);

  test('the entries of a run are read back at the next launch', () async {
    // Arrange
    final file = DatabaseFile();
    await startLog(database: file.open());
    final firstRunId = Logan.run!.id;
    Logan.info(message: 'Before the restart.');
    await Logan.dispose();

    // Act
    await startLog(database: file.open());

    // Assert
    expect(entriesOf(firstRunId).map((entry) => entry.message), ['Before the restart.']);
  });

  test('a run that stopped without dispose is settled at the next '
      'launch', () async {
    // Arrange
    final file = DatabaseFile();
    await startLog(database: file.open());
    final firstRunId = Logan.run!.id;
    Logan.fatal(message: 'Out of memory.');
    await Logan.dispose();
    file.execute("UPDATE logan_runs SET ending = 'running', ended_at = NULL");

    // Act
    await startLog(database: file.open());

    // Assert
    final first = keptRuns().singleWhere((run) => run.id == firstRunId);
    expect(first.ending, RunEnding.crashed);
    expect(first.endedAt, entriesOf(firstRunId).last.time);
  });

  test('an unfinished run without entries ended in the foreground when it '
      'started', () async {
    // Arrange
    final file = DatabaseFile();
    await startLog(database: file.open());
    final firstRun = Logan.run!;
    await Logan.dispose();
    file.execute("UPDATE logan_runs SET ending = 'running', ended_at = NULL");

    // Act
    await startLog(database: file.open());

    // Assert
    final first = keptRuns().singleWhere((run) => run.id == firstRun.id);
    expect(first.ending, RunEnding.stoppedInForeground);
    expect(first.endedAt, firstRun.startedAt);
  });

  test('an unfinished run whose last entry another writer broke does not '
      'stop the next launch', () async {
    // Arrange
    final file = DatabaseFile();
    await startLog(database: file.open());
    final firstRunId = Logan.run!.id;
    Logan.info(message: 'Last words.');
    await Logan.dispose();
    file
      ..execute("UPDATE logan_runs SET ending = 'running', ended_at = NULL")
      ..execute("UPDATE logan_contexts SET json = 'not json'")
      ..execute('UPDATE logan_entries SET severity = -1');

    // Act
    await startLog(database: file.open());

    // Assert
    final first = keptRuns().singleWhere((run) => run.id == firstRunId);
    expect(first.ending, RunEnding.stoppedInForeground);
    expect(Logan.isInitialized.value, isTrue);
  });

  test('entries another writer broke are read back as far as they can '
      'be', () async {
    // Arrange
    final file = DatabaseFile();
    await startLog(database: file.open());
    Logan.info(message: 'Broken.', data: {'a': 1});
    final runId = Logan.run!.id;
    await Logan.dispose();
    file
      ..execute("UPDATE logan_contexts SET json = 'not json'")
      ..execute("UPDATE logan_entries SET severity = 42, data = '{'")
      ..execute("UPDATE logan_runs SET app = '[', device = 'null'");

    // Act
    await startLog(database: file.open());

    // Assert
    final entry = entriesOf(runId).single;
    expect(entry.message, 'Broken.');
    expect(entry.severity, LogSeverity.fatal);
    expect(entry.data, isNull);
    expect(entry.context.route, isNull);
    expect(keptRuns().last.app.version, isNull);
    expect(Logan.logs.toJson, returnsNormally);
  });

  test('a deleted database file starts over without a previous run', () async {
    // Arrange
    final file = DatabaseFile();
    await startLog(database: file.open());
    await Logan.dispose();
    file.delete();

    // Act
    await startLog(database: file.open());

    // Assert
    expect(keptRuns(), hasLength(1));
    expect(Logan.run!.previousRunId, isNull);
  });

  test('a database locked by another connection makes initialize throw, '
      'and a later try works with the entries kept', () async {
    // Arrange
    final file = DatabaseFile();
    final locker = file.open()..execute('BEGIN EXCLUSIVE');
    file.open().close();
    Logan.info(message: 'While locked.');
    Object? failure;
    try {
      await startLog(database: file.open());
    } on Object catch (error) {
      failure = error;
    }
    locker
      ..execute('COMMIT')
      ..close();

    // Act
    await startLog(database: file.open());

    // Assert
    expect(
      failure,
      isA<LogException>()
          .having((failure) => failure.code, 'code', LogErrorCode.unavailable)
          .having((failure) => failure.cause, 'cause', isA<SqliteException>()),
    );
    expect(currentMessages(), ['While locked.']);
  });

  test('an entry written while another connection holds the lock is '
      'dropped without throwing', () async {
    // Arrange
    final file = DatabaseFile();
    await startLog(database: file.open());
    final locker = file.open()..execute('BEGIN IMMEDIATE');
    addTearDown(locker.close);

    // Act
    Logan.info(message: 'Lost to the lock.');
    locker.execute('COMMIT');
    Logan.info(message: 'After the lock.');

    // Assert
    expect(currentMessages(), ['After the lock.']);
  });

  test('a full disk drops the entries without throwing, and dispose still '
      'completes', () async {
    // Arrange
    final database = sqlite3.openInMemory();
    await startLog(database: database);
    final pages = database.select('PRAGMA page_count').first.values.first;
    database.execute('PRAGMA max_page_count = $pages');

    // Act
    for (var index = 0; index < 20; index++) {
      Logan.info(message: 'Big $index ${'x' * 10000}');
    }
    final disposing = Logan.dispose();

    // Assert
    await expectLater(disposing, completes);
    expect(Database.isInitialized.value, isFalse);
  });

  test('a database that turned read-only drops the entries without '
      'throwing, and dispose still completes', () async {
    // Arrange
    final database = sqlite3.openInMemory();
    await startLog(database: database);
    database.execute('PRAGMA query_only = ON');

    // Act
    Logan.error(message: 'Not written.');
    final disposing = Logan.dispose();

    // Assert
    await expectLater(disposing, completes);
    expect(Logan.isInitialized.value, isFalse);
  });

  test('a description that cannot be written does not break the run', () async {
    // Arrange
    final database = sqlite3.openInMemory();
    final device = _SlowDevice();
    await startLog(database: database, device: device);
    database.execute('PRAGMA query_only = ON');

    // Act
    device.answer();
    final describing = Logan.described;

    // Assert
    await expectLater(describing, completes);
    await expectLater(Logan.dispose(), completes);
  });

  test('a device whose readings throw before giving a future still describes '
      'the run, and dispose closes it', () async {
    // Arrange
    final file = DatabaseFile();
    final device = _ThrowingDevice();
    addTearDown(device.close);
    await startLog(database: file.open(), device: device);
    final firstRunId = Logan.run!.id;

    // Act
    await Logan.described;
    await Logan.dispose();
    await startLog(database: file.open());

    // Assert
    final first = Logan.logs.runSummary(firstRunId).value!.run;
    expect(first.ending, RunEnding.closed);
    expect(first.app.name, isNull);
    expect(first.device.osName, isNull);
  });

  test('a read-only database file makes initialize throw, and keeps the '
      'entries', () async {
    // Arrange
    final file = DatabaseFile();
    await startLog(database: file.open());
    await Logan.dispose();
    Logan.info(message: 'Kept.');
    final readOnly = sqlite3.open(file.path, mode: OpenMode.readOnly);

    // Act
    final starting = startLog(database: readOnly);

    // Assert
    await expectLater(
      starting,
      throwsA(
        isA<LogException>()
            .having((failure) => failure.code, 'code', LogErrorCode.unavailable)
            .having((failure) => failure.cause, 'cause', isA<SqliteException>()),
      ),
    );
    await startLog(database: file.open());
    expect(currentMessages(), ['Kept.']);
  });

  test('a database holding a newer version of the logs is refused with a '
      'typed error, and keeps the entries', () async {
    // Arrange
    final file = DatabaseFile();
    await startLog(database: file.open());
    await Logan.dispose();
    file.execute("UPDATE app_database_modules SET version = 99 WHERE name = 'logan'");
    Logan.info(message: 'Kept.');

    // Act
    final starting = startLog(database: file.open());

    // Assert
    await expectLater(
      starting,
      throwsA(
        isA<LogException>()
            .having((failure) => failure.code, 'code', LogErrorCode.newerVersion)
            .having((failure) => failure.cause, 'cause', isA<DatabaseDowngradeError>()),
      ),
    );
    expect(Database.isInitialized.value, isFalse);
    await startLog();
    expect(currentMessages(), ['Kept.']);
  });

  test('a read of a table another writer dropped throws an unavailable '
      'LogException that keeps the error of SQLite', () async {
    // Arrange
    final file = DatabaseFile();
    await startLog(database: file.open());
    file.execute('DROP TABLE logan_entries');

    // Act
    Object? failure;
    try {
      currentEntries();
    } on LogException catch (error) {
      failure = error;
    }

    // Assert
    expect(
      failure,
      isA<LogException>()
          .having((failure) => failure.code, 'code', LogErrorCode.unavailable)
          .having((failure) => failure.cause, 'cause', isA<SqliteException>())
          .having((failure) => failure.message, 'message', contains('be read')),
    );
    expect(
      Logan.logs.toJson,
      throwsA(isA<LogException>().having((failure) => failure.code, 'code', LogErrorCode.unavailable)),
    );
  });

  test('the previous run is the one launched before, whatever the clock '
      'said', () async {
    // Arrange
    final file = DatabaseFile();
    await startLog(database: file.open());
    await Logan.dispose();
    await startLog(database: file.open());
    final lastRunId = Logan.run!.id;
    await Logan.dispose();
    final past = DateTime.utc(2001).microsecondsSinceEpoch;
    file.execute("UPDATE logan_runs SET started_at = $past WHERE id = '${lastRunId.value}'");

    // Act
    await startLog(database: file.open());

    // Assert
    expect(Logan.run!.previousRunId, lastRunId);
    expect(keptRuns()[1].id, lastRunId);
  });

  test('a change of the device after dispose writes nothing', () async {
    // Arrange
    final device = FakeDeviceSource();
    addTearDown(device.close);
    await startLog(device: device);
    device.networks.add(const LogNetworkReading(kind: LogNetworkKind.wifi, isOnline: true));
    await Logan.dispose();

    // Act
    device.networks.add(const LogNetworkReading(kind: LogNetworkKind.none, isOnline: false));
    await startLog();

    // Assert
    expect(currentMessages(), isEmpty);
  });
}

/// A device whose app is described only when the test answers.
final class _SlowDevice extends FakeDeviceSource {
  final Completer<LogAppReading?> _app = Completer<LogAppReading?>();

  /// Gives the description of the app.
  void answer() => _app.complete(
    const LogAppReading(name: 'Shop', packageName: 'com.example.shop', version: '1.0.0', buildNumber: '1'),
  );

  @override
  Future<LogAppReading?> app() => _app.future;
}

/// A device whose readings throw at once, before giving a future, as a
/// plugin that is not registered.
final class _ThrowingDevice extends FakeDeviceSource {
  @override
  Future<LogAppReading?> app() => throw StateError('No app plugin.');

  @override
  Future<LogHardwareReading?> hardware() => throw StateError('No hardware plugin.');

  @override
  Future<String?> timeZone() => throw StateError('No time zone plugin.');
}
