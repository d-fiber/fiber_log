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

import 'package:fiber_log/fiber_log.dart';
import 'package:fiber_log/src/storage/log_storage.dart';
import 'package:fiber_log/src/store/erasing/log_eraser.dart';
import 'package:fiber_log/src/store/log_store.dart';
import 'package:fiber_log/src/store/reading/log_filter.dart';
import 'package:fiber_log/src/store/reading/log_reader.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

import '../../../support/stored_entries.dart';

const Duration _microsecond = Duration(microseconds: 1);

void main() {
  late LogStorage storage;
  late LogStore store;
  late LogReader reader;

  setUp(() async {
    storage = LogStorage();
    await storage.initialize(database: sqlite3.openInMemory());
    store = LogStore(storage);
    reader = LogReader(storage);
  });

  tearDown(() async {
    store.close();
    await storage.dispose();
  });

  LogEraser eraserKeeping(String currentRun) =>
      LogEraser(storage: storage, feed: store.feed, currentRun: RunId(currentRun));

  void writeAt({required String run, required DateTime time}) => insertDraft(
    store: store,
    draft: draftOf(message: '$time', time: time),
    run: RunId(run),
  );

  List<LogEntry> entriesOf(String run) => reader.entries(
    filter: LogFilter(query: LogQuery(runs: {RunId(run)})),
    limit: null,
    offset: 0,
  );

  test('deleteEntriesBefore deletes the entries before the cutoff and keeps '
      'the one at the cutoff', () {
    // Arrange
    final cutoff = DateTime.utc(2026, 11, 20);
    store
      ..startRun(runOf(id: 'old', startedAt: DateTime.utc(2026, 11, 10)))
      ..startRun(runOf(id: 'new', startedAt: DateTime.utc(2026, 11, 27)));
    writeAt(run: 'old', time: cutoff.subtract(_microsecond));
    writeAt(run: 'old', time: cutoff);

    // Act
    final deleted = eraserKeeping('new').deleteEntriesBefore(cutoff: cutoff, limit: 10);

    // Assert
    expect(deleted, 1);
    expect(entriesOf('old').single.time, cutoff);
  });

  test('deleteEntriesBefore never deletes the entries of the current '
      'run', () {
    // Arrange
    store.startRun(runOf(id: 'current', startedAt: DateTime.utc(2026, 11, 27)));
    writeAt(run: 'current', time: DateTime.utc(2001));

    // Act
    final deleted = eraserKeeping('current').deleteEntriesBefore(cutoff: DateTime.utc(2026, 11, 20), limit: 10);

    // Assert
    expect(deleted, 0);
    expect(entriesOf('current'), hasLength(1));
  });

  test('deleteEntriesBefore deletes at most its limit', () {
    // Arrange
    store
      ..startRun(runOf(id: 'old', startedAt: DateTime.utc(2026, 11, 10)))
      ..startRun(runOf(id: 'new', startedAt: DateTime.utc(2026, 11, 27)));
    for (var day = 1; day <= 5; day++) {
      writeAt(run: 'old', time: DateTime.utc(2026, 11, day));
    }

    // Act
    final deleted = eraserKeeping('new').deleteEntriesBefore(cutoff: DateTime.utc(2026, 11, 20), limit: 2);

    // Assert
    expect(deleted, 2);
    expect(entriesOf('old'), hasLength(3));
  });

  test('deleteEntriesBefore without a limit deletes every old entry', () {
    // Arrange
    store
      ..startRun(runOf(id: 'old', startedAt: DateTime.utc(2026, 11, 10)))
      ..startRun(runOf(id: 'new', startedAt: DateTime.utc(2026, 11, 27)));
    for (var day = 1; day <= 5; day++) {
      writeAt(run: 'old', time: DateTime.utc(2026, 11, day));
    }

    // Act
    final deleted = eraserKeeping('new').deleteEntriesBefore(cutoff: DateTime.utc(2026, 11, 20));

    // Assert
    expect(deleted, 5);
    expect(entriesOf('old'), isEmpty);
  });

  test('deleteEmptyRunsEndedBefore deletes the empty runs ended before the '
      'cutoff with their contexts', () {
    // Arrange
    final cutoff = DateTime.utc(2026, 11, 20);
    store
      ..startRun(runOf(id: 'empty', startedAt: DateTime.utc(2026, 11, 10)))
      ..startRun(runOf(id: 'new', startedAt: DateTime.utc(2026, 11, 27)))
      ..insertContext(
        run: const RunId('empty'),
        context: const LogContext(route: '/a'),
      )
      ..endRun(run: const RunId('empty'), ending: RunEnding.closed, endedAt: DateTime.utc(2026, 11, 11));

    // Act
    eraserKeeping('new').deleteEmptyRunsEndedBefore(cutoff);

    // Assert
    expect(reader.plainRuns().map((run) => run.id), [const RunId('new')]);
    expect(storage.contexts.all.count(), 0);
  });

  test('deleteEmptyRunsEndedBefore keeps the runs with entries, the runs '
      'ended after the cutoff and the current run', () {
    // Arrange
    final cutoff = DateTime.utc(2026, 11, 20);
    store
      ..startRun(runOf(id: 'written', startedAt: DateTime.utc(2026, 11, 10)))
      ..startRun(runOf(id: 'late', startedAt: DateTime.utc(2026, 11, 19)))
      ..startRun(runOf(id: 'current', startedAt: DateTime.utc(2026, 11, 2)))
      ..endRun(run: const RunId('written'), ending: RunEnding.closed, endedAt: DateTime.utc(2026, 11, 11))
      ..endRun(run: const RunId('late'), ending: RunEnding.closed, endedAt: DateTime.utc(2026, 11, 21))
      ..endRun(run: const RunId('current'), ending: RunEnding.closed, endedAt: DateTime.utc(2026, 11, 3));
    writeAt(run: 'written', time: DateTime.utc(2026, 11, 11));

    // Act
    eraserKeeping('current').deleteEmptyRunsEndedBefore(cutoff);

    // Assert
    expect(reader.plainRuns(), hasLength(3));
  });

  test('a run still running is never deleted as empty', () {
    // Arrange
    store
      ..startRun(runOf(id: 'running', startedAt: DateTime.utc(2026, 11, 10)))
      ..startRun(runOf(id: 'new', startedAt: DateTime.utc(2026, 11, 27)));

    // Act
    eraserKeeping('new').deleteEmptyRunsEndedBefore(DateTime.utc(2026, 11, 20));

    // Assert
    expect(reader.plainRuns(), hasLength(2));
  });

  test('delete empties every run and deletes all but the current one', () {
    // Arrange
    store
      ..startRun(runOf(id: 'old', startedAt: DateTime.utc(2026, 11, 10)))
      ..startRun(runOf(id: 'current', startedAt: DateTime.utc(2026, 11, 27)));
    writeAt(run: 'old', time: DateTime.utc(2026, 11, 10));
    writeAt(run: 'current', time: DateTime.utc(2026, 11, 27));

    // Act
    final deleted = eraserKeeping('current').delete();

    // Assert
    expect(deleted, 2);
    expect(reader.plainRuns().map((run) => run.id), [const RunId('current')]);
    expect(reader.lastId(), isNull);
  });

  test('deleteRun deletes a past run with its entries and empties the '
      'current one', () {
    // Arrange
    store
      ..startRun(runOf(id: 'old', startedAt: DateTime.utc(2026, 11, 10)))
      ..startRun(runOf(id: 'current', startedAt: DateTime.utc(2026, 11, 27)));
    writeAt(run: 'old', time: DateTime.utc(2026, 11, 10));
    writeAt(run: 'current', time: DateTime.utc(2026, 11, 27));
    final eraser = eraserKeeping('current');

    // Act
    final deletedOld = eraser.deleteRun(const RunId('old'));
    final deletedCurrent = eraser.deleteRun(const RunId('current'));

    // Assert
    expect(deletedOld, 1);
    expect(deletedCurrent, 1);
    expect(reader.plainRuns().map((run) => run.id), [const RunId('current')]);
  });
}
