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

import 'package:fiber_database/fiber_database.dart';
import 'package:fiber_log/fiber_log.dart';
import 'package:fiber_log/testing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart' hide Database;

import '../support/scenario_log.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(Logan.dispose);

  test('initialize twice at once starts one run', () async {
    // Arrange
    final first = startLog();

    // Act
    final second = startLog();
    await Future.wait([first, second]);

    // Assert
    expect(keptRuns(), hasLength(1));
    expect(Database.leaseCount, 1);
  });

  test('initialize again while initialized keeps the run and does not read '
      'its options', () async {
    // Arrange
    await startLog();
    final runId = Logan.run!.id;

    // Act
    final again = startLog(keepFor: Duration.zero);

    // Assert
    await expectLater(again, completes);
    expect(Logan.run!.id, runId);
  });

  test('dispose twice at once ends the run once', () async {
    // Arrange
    await startLog();

    // Act
    await Future.wait([Logan.dispose(), Logan.dispose()]);

    // Assert
    expect(Logan.isInitialized.value, isFalse);
    expect(Database.isInitialized.value, isFalse);
  });

  test('dispose before initialize does nothing', () async {
    // Arrange
    final isOpenBefore = Database.isInitialized.value;

    // Act
    await Logan.dispose();

    // Assert
    expect(isOpenBefore, isFalse);
    expect(Logan.isInitialized.value, isFalse);
  });

  test('dispose while initialize runs waits for it, then ends the run', () async {
    // Arrange
    final starting = startLog();

    // Act
    await Logan.dispose();
    await starting;

    // Assert
    expect(Logan.isInitialized.value, isFalse);
    expect(Database.isInitialized.value, isFalse);
  });

  test('reopening after dispose starts a new run that points to the '
      'previous one', () async {
    // Arrange
    final database = DatabaseFile();
    await startLog(database: database.open());
    final firstRunId = Logan.run!.id;
    await Logan.dispose();

    // Act
    await startLog(database: database.open());

    // Assert
    expect(Logan.run!.previousRunId, firstRunId);
    expect(keptRuns().last.ending, RunEnding.closed);
    expect(keptRuns().last.endedAt, isNotNull);
  });

  test('initialize right after dispose, without waiting, gives a working '
      'run', () async {
    // Arrange
    await startLog();

    // Act
    final disposing = Logan.dispose();
    final starting = startLog();
    await Future.wait([disposing, starting]);
    Logan.info(message: 'Fresh run.');

    // Assert
    expect(Logan.isInitialized.value, isTrue);
    expect(currentMessages(), ['Fresh run.']);
  });

  test('initialize and dispose twice without waiting, then initialize, gives '
      'one working run', () async {
    // Arrange
    final steps = [startLog(), Logan.dispose(), startLog(), Logan.dispose()];
    await Future.wait(steps);

    // Act
    await startLog();
    Logan.info(message: 'Final run.');

    // Assert
    expect(Logan.isInitialized.value, isTrue);
    expect(currentMessages(), ['Final run.']);
  });

  test('every read throws a typed error after dispose', () async {
    // Arrange
    await startLog();

    // Act
    await Logan.dispose();

    // Assert
    expect(() => Logan.logs.runSummaries.value, throwsA(_notInitialized));
    expect(() => Logan.logs.run(const RunId('any')).value, throwsA(_notInitialized));
    expect(Logan.logs.toJson, throwsA(_notInitialized));
    expect(Logan.logs.writeFile, throwsA(_notInitialized));
    expect(Logan.run, isNull);
  });

  for (final keepFor in const [Duration.zero, Duration(days: -1)]) {
    test('a keepFor of $keepFor is refused with a typed error before '
        'opening anything', () async {
      // Arrange
      final options = LogOptions(keepFor: keepFor, isPrintingToConsole: false);

      // Act
      final starting = startLogForTest(options: options, database: sqlite3.openInMemory());

      // Assert
      await expectLater(
        starting,
        throwsA(
          isA<LogException>()
              .having((failure) => failure.code, 'code', LogErrorCode.invalidKeepFor)
              .having((failure) => failure.message, 'message', contains('$keepFor'))
              .having((failure) => failure.cause, 'cause', isNull),
        ),
      );
      expect(Database.isInitialized.value, isFalse);
    });
  }

  test('Logan.initialize takes the options one by one and checks them '
      'before opening anything', () async {
    // Arrange
    const keepFor = Duration.zero;

    // Act
    final starting = Logan.initialize(device: const LogDeviceSource.none(), keepFor: keepFor);

    // Assert
    await expectLater(
      starting,
      throwsA(isA<LogException>().having((failure) => failure.code, 'code', LogErrorCode.invalidKeepFor)),
    );
    expect(Database.isInitialized.value, isFalse);
  });

  test('a database another package already opened is shared, not '
      'replaced', () async {
    // Arrange
    final first = sqlite3.openInMemory();
    final other = await Database.open(module: const _NotesModule(), database: first);
    addTearDown(other.release);

    // Act
    await startLog(database: sqlite3.openInMemory());

    // Assert
    final tables = first.select("SELECT name FROM sqlite_master WHERE name = 'logan_entries'");
    expect(tables, hasLength(1));
  });
}

final class _NotesModule extends DatabaseModule {
  const _NotesModule();

  @override
  ModuleName get name => ModuleName('notes');

  @override
  List<DatabaseMigration> get migrations => const [
    DatabaseMigration.sql(['CREATE TABLE notes_items (id INTEGER NOT NULL PRIMARY KEY) STRICT']),
  ];
}

final Matcher _notInitialized = isA<LogException>().having(
  (failure) => failure.code,
  'code',
  LogErrorCode.notInitialized,
);
