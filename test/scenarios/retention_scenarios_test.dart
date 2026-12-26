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

import 'package:clock/clock.dart';
import 'package:fake_async/fake_async.dart';
import 'package:fiber_log/fiber_log.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/scenario_log.dart';

final DateTime _start = DateTime.utc(2026, 11, 1, 12);

const Duration _month = Duration(days: 30);

const Duration _microsecond = Duration(microseconds: 1);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(Logan.dispose);

  late DateTime now;

  Future<T> at<T>({required DateTime time, required Future<T> Function() body}) {
    now = time;
    return withClock(Clock(() => now), body);
  }

  Future<RunId> launchAndWrite({required DatabaseFile file, required DateTime time, required String message}) => at(
    time: time,
    body: () async {
      await startLog(database: file.open());
      Logan.info(message: message);
      final runId = Logan.run!.id;
      await Logan.dispose();
      return runId;
    },
  );

  test('an entry older than keepFor is deleted at the next launch, and one '
      'at the cutoff is kept', () async {
    // Arrange
    final file = DatabaseFile();
    final oldRunId = await launchAndWrite(file: file, time: _start, message: 'Outside.');
    await at(
      time: _start.add(_microsecond),
      body: () async {
        await startLog(database: file.open());
        Logan.info(message: 'At the cutoff.');
        await Logan.dispose();
      },
    );

    // Act
    await at(
      time: _start.add(_month).add(_microsecond),
      body: () async {
        await startLog(database: file.open());
        await Logan.pruned;
      },
    );

    // Assert
    final kept = keptRuns().expand((run) => entriesOf(run.id));
    expect(kept.map((entry) => entry.message), ['At the cutoff.']);
    expect(keptRuns().map((run) => run.id), isNot(contains(oldRunId)));
  });

  test('a run left without entries is deleted with its contexts once it '
      'ended before the cutoff', () async {
    // Arrange
    final file = DatabaseFile();
    final oldRunId = await launchAndWrite(file: file, time: _start, message: 'Old.');

    // Act
    await at(
      time: _start.add(_month).add(const Duration(days: 1)),
      body: () async {
        await startLog(database: file.open());
        await Logan.pruned;
      },
    );

    // Assert
    expect(keptRuns().single.id, Logan.run!.id);
    final reader = file.open();
    addTearDown(reader.close);
    final contexts = reader.select('SELECT id FROM logan_contexts WHERE run_id = ?', [oldRunId.value]);
    expect(contexts, isEmpty);
  });

  test('a shorter keepFor deletes more', () async {
    // Arrange
    final file = DatabaseFile();
    await launchAndWrite(file: file, time: _start, message: 'Two days old.');

    // Act
    await at(
      time: _start.add(const Duration(days: 2)),
      body: () async {
        await startLog(database: file.open(), keepFor: const Duration(days: 1));
        await Logan.pruned;
      },
    );

    // Assert
    expect(keptRuns().single.id, Logan.run!.id);
  });

  test('an entry older than 30 days is deleted at the next launch', () async {
    // Arrange
    final file = DatabaseFile();
    final oldRunId = await launchAndWrite(file: file, time: _start, message: 'Old.');

    // Act
    await at(
      time: _start.add(const Duration(days: 31)),
      body: () async {
        await startLog(database: file.open());
        await Logan.pruned;
      },
    );

    // Assert
    expect(keptRuns().map((run) => run.id), isNot(contains(oldRunId)));
  });

  test('an entry of the last 30 days is kept at the next launch', () async {
    // Arrange
    final file = DatabaseFile();
    final oldRunId = await launchAndWrite(file: file, time: _start, message: 'Old.');

    // Act
    await at(
      time: _start.add(const Duration(days: 29)),
      body: () async {
        await startLog(database: file.open());
        await Logan.pruned;
      },
    );

    // Assert
    expect(entriesOf(oldRunId).map((entry) => entry.message), ['Old.']);
  });

  test('a keepFor of 7 days deletes an entry of 8 days ago at the next launch', () async {
    // Arrange
    final file = DatabaseFile();
    final oldRunId = await launchAndWrite(file: file, time: _start, message: 'Old.');

    // Act
    await at(
      time: _start.add(const Duration(days: 8)),
      body: () async {
        await startLog(database: file.open(), keepFor: const Duration(days: 7));
        await Logan.pruned;
      },
    );

    // Assert
    expect(keptRuns().map((run) => run.id), isNot(contains(oldRunId)));
  });

  test('a keepFor of 7 days keeps an entry of 6 days ago at the next launch', () async {
    // Arrange
    final file = DatabaseFile();
    final oldRunId = await launchAndWrite(file: file, time: _start, message: 'Old.');

    // Act
    await at(
      time: _start.add(const Duration(days: 6)),
      body: () async {
        await startLog(database: file.open(), keepFor: const Duration(days: 7));
        await Logan.pruned;
      },
    );

    // Assert
    expect(entriesOf(oldRunId).map((entry) => entry.message), ['Old.']);
  });

  test('a keepFor longer than thirty days deletes the entries older than '
      'thirty days, and says so in a warning entry', () async {
    // Arrange
    final file = DatabaseFile();
    final oldRunId = await launchAndWrite(file: file, time: _start, message: 'Thirty-one days old.');

    // Act
    await at(
      time: _start.add(const Duration(days: 31)),
      body: () async {
        await startLog(database: file.open(), keepFor: const Duration(days: 90));
        await Logan.pruned;
      },
    );

    // Assert
    expect(keptRuns().map((run) => run.id), isNot(contains(oldRunId)));
    final warning = currentEntries().single;
    expect(warning.severity, LogSeverity.warning);
    expect(warning.message, contains('kept for 30 days'));
  });

  test('the entries of the current run are never deleted, even dated before '
      'the cutoff after the clock moved forward', () {
    // Arrange
    final file = DatabaseFile();
    fakeAsync((async) {
      startLog(database: file.open(), keepFor: const Duration(days: 1));
      async.flushMicrotasks();
      Logan.info(message: 'Written at launch.');

      // Act
      async.elapse(const Duration(days: 3));
      Logan.info(message: 'Written three days later.');
      async.elapse(Duration.zero);

      // Assert
      expect(currentMessages(), ['Written at launch.', 'Written three days later.']);
      expect(keptRuns().single.id, Logan.run!.id);
      Logan.dispose();
      async.flushMicrotasks();
    }, initialTime: _start);
  });

  test('an entry dated after now, written before the clock went back, is '
      'kept until the clock passes it', () async {
    // Arrange
    final file = DatabaseFile();
    final futureRunId = await launchAndWrite(
      file: file,
      time: _start.add(const Duration(days: 30)),
      message: 'From the future.',
    );

    // Act
    await at(
      time: _start,
      body: () async {
        await startLog(database: file.open());
        await Logan.pruned;
      },
    );

    // Assert
    final messages = entriesOf(futureRunId).map((entry) => entry.message);
    expect(messages, ['From the future.']);
    expect(Logan.run!.previousRunId, futureRunId);
  });

  test('an entry stamped in the future by a wrong clock is deleted once its run ended before the cutoff', () async {
    // Arrange
    final file = DatabaseFile();
    final wrongRunId = await at(
      time: _start,
      body: () async {
        await startLog(database: file.open());
        writeAt(time: DateTime.utc(2099), message: 'From a wrong clock.');
        final runId = Logan.run!.id;
        now = _start.add(const Duration(days: 3));
        await Logan.dispose();
        return runId;
      },
    );

    // Act
    await at(
      time: _start.add(const Duration(days: 40)),
      body: () async {
        await startLog(database: file.open());
        await Logan.pruned;
      },
    );

    // Assert
    expect(entriesOf(wrongRunId), isEmpty);
    expect(keptRuns().map((run) => run.id), isNot(contains(wrongRunId)));
  });

  test('the old entries are deleted with the first entry written once a day '
      'has passed', () {
    // Arrange
    final file = DatabaseFile();
    fakeAsync((async) {
      startLog(database: file.open(), keepFor: const Duration(days: 2));
      async.flushMicrotasks();
      final oldRunId = Logan.run!.id;
      Logan.info(message: 'Old.');
      Logan.dispose();
      async
        ..flushMicrotasks()
        ..elapse(const Duration(days: 1));
      startLog(database: file.open(), keepFor: const Duration(days: 2));
      async
        ..flushMicrotasks()
        ..elapse(const Duration(days: 2));
      final keptBeforeAnEntry = entriesOf(oldRunId).length;

      // Act
      Logan.info(message: 'A day later.');
      async.elapse(Duration.zero);

      // Assert
      expect(keptBeforeAnEntry, 1);
      expect(entriesOf(oldRunId), isEmpty);
      expect(keptRuns().single.id, Logan.run!.id);
      Logan.dispose();
      async.flushMicrotasks();
    }, initialTime: _start);
  });

  test('an entry written less than a day after the last pruning prunes '
      'nothing', () {
    // Arrange
    final file = DatabaseFile();
    fakeAsync((async) {
      startLog(database: file.open(), keepFor: const Duration(days: 1));
      async.flushMicrotasks();
      final oldRunId = Logan.run!.id;
      Logan.info(message: 'Old.');
      Logan.dispose();
      async
        ..flushMicrotasks()
        ..elapse(const Duration(hours: 12));
      startLog(database: file.open(), keepFor: const Duration(days: 1));
      async
        ..flushMicrotasks()
        ..elapse(const Duration(hours: 23));

      // Act
      Logan.info(message: 'Within the day.');
      async.elapse(Duration.zero);

      // Assert
      expect(entriesOf(oldRunId), hasLength(1));
      Logan.dispose();
      async.flushMicrotasks();
    }, initialTime: _start);
  });

  test('dispose leaves no timer behind', () {
    // Arrange
    fakeAsync((async) {
      startLog();
      async.flushMicrotasks();

      // Act
      Logan.dispose();
      async.flushMicrotasks();

      // Assert
      expect(async.pendingTimers, isEmpty);
    }, initialTime: _start);
  });

  testWidgets('a widget test that starts Logan and disposes it in a '
      'tear-down leaves no timer behind', (_) async {
    // Arrange
    addTearDown(Logan.dispose);

    // Act
    await startLog();

    // Assert
    expect(Logan.isInitialized.value, isTrue);
  });

  test('an entry written while the old ones are deleted is written at '
      'once', () async {
    // Arrange
    final file = DatabaseFile();
    await launchAndWrite(file: file, time: _start, message: 'Old.');
    await at(
      time: _start.add(const Duration(days: 30)),
      body: () async {
        await startLog(database: file.open());

        // Act
        Logan.info(message: 'While pruning.');

        // Assert
        expect(currentMessages(), ['While pruning.']);
        await Logan.pruned;
        expect(currentMessages(), ['While pruning.']);
      },
    );
  });

  test('a database of the first version of the module gets the indexes of '
      'the retention and of the reads, and keeps its entries', () async {
    // Arrange
    final file = DatabaseFile();
    final runId = await launchAndWrite(file: file, time: DateTime.now().toUtc(), message: 'Kept.');
    file
      ..execute('DROP INDEX logan_entries_time_index')
      ..execute('DROP INDEX logan_entries_context_id_index')
      ..execute('DROP INDEX logan_entries_severity_id_index')
      ..execute('DROP INDEX logan_entries_tag_id_index')
      ..execute('DROP INDEX logan_entries_run_id_id_index')
      ..execute("UPDATE app_database_modules SET version = 1 WHERE name = 'logan'");

    // Act
    await startLog(database: file.open());

    // Assert
    expect(_indexesOf(file), _entryIndexes);
    final messages = entriesOf(runId).map((entry) => entry.message);
    expect(messages, ['Kept.']);
  });

  test('a database of the second version of the module gets the indexes of '
      'the reads, and keeps its entries', () async {
    // Arrange
    final file = DatabaseFile();
    final runId = await launchAndWrite(file: file, time: DateTime.now().toUtc(), message: 'Kept.');
    file
      ..execute('DROP INDEX logan_entries_severity_id_index')
      ..execute('DROP INDEX logan_entries_tag_id_index')
      ..execute('DROP INDEX logan_entries_run_id_id_index')
      ..execute("UPDATE app_database_modules SET version = 2 WHERE name = 'logan'");

    // Act
    await startLog(database: file.open());

    // Assert
    expect(_indexesOf(file), _entryIndexes);
    final messages = entriesOf(runId).map((entry) => entry.message);
    expect(messages, ['Kept.']);
  });
}

const List<String> _entryIndexes = [
  'logan_entries_context_id_index',
  'logan_entries_run_id_id_index',
  'logan_entries_run_id_severity_index',
  'logan_entries_severity_id_index',
  'logan_entries_tag_id_index',
  'logan_entries_time_index',
];

List<String> _indexesOf(DatabaseFile file) {
  final reader = file.open();
  addTearDown(reader.close);
  return reader
      .select(
        "SELECT name FROM sqlite_master WHERE type = 'index' "
        "AND tbl_name = 'logan_entries' ORDER BY name",
      )
      .map((row) => row['name']! as String)
      .toList();
}
