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
import 'package:fiber_log/src/store/log_store.dart';
import 'package:fiber_log/src/store/reading/log_filter.dart';
import 'package:fiber_log/src/store/reading/log_reader.dart';
import 'package:fiber_log/src/write/entry_draft.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

import '../../support/stored_entries.dart';

void _writeLast({required LogStore store, required LogSeverity severity, required AppLifecycleState lifecycle}) =>
    insertDraft(
      store: store,
      draft: EntryDraft(
        severity: severity,
        message: 'Last entry.',
        time: DateTime.utc(2026, 11, 27, 10),
        elapsed: const Duration(seconds: 5),
      ),
      run: const RunId('a'),
      context: store.insertContext(
        run: const RunId('a'),
        context: LogContext(lifecycle: lifecycle),
      ),
    );

List<LogEntry> _entriesOf({required LogReader reader, required RunId run}) => reader.entries(
  filter: LogFilter(
    query: LogQuery(runs: [run], order: LogOrder.oldestFirst),
  ),
  limit: null,
  offset: 0,
);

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

  test('a run that stopped on a fatal entry ended crashed at its time', () {
    // Arrange
    store.startRun(runOf(id: 'a', startedAt: DateTime.utc(2026, 11, 27, 9)));
    _writeLast(store: store, severity: LogSeverity.fatal, lifecycle: AppLifecycleState.resumed);

    // Act
    store.settleUnfinished(const RunId('b'));

    // Assert
    final run = reader.runSummary(const RunId('a'))?.run;
    expect(run?.ending, RunEnding.crashed);
    expect(run?.endedAt, DateTime.utc(2026, 11, 27, 10));
  });

  test('a run that stopped in the background ended there', () {
    // Arrange
    store.startRun(runOf(id: 'a', startedAt: DateTime.utc(2026, 11, 27, 9)));
    _writeLast(store: store, severity: LogSeverity.info, lifecycle: AppLifecycleState.paused);

    // Act
    store.settleUnfinished(const RunId('b'));

    // Assert
    expect(reader.runSummary(const RunId('a'))?.run.ending, RunEnding.stoppedInBackground);
  });

  test('a run that stopped in the foreground without a fatal entry ended '
      'there', () {
    // Arrange
    store.startRun(runOf(id: 'a', startedAt: DateTime.utc(2026, 11, 27, 9)));
    _writeLast(store: store, severity: LogSeverity.info, lifecycle: AppLifecycleState.resumed);

    // Act
    store.settleUnfinished(const RunId('b'));

    // Assert
    expect(reader.runSummary(const RunId('a'))?.run.ending, RunEnding.stoppedInForeground);
  });

  test('a run that stopped without an entry ended in the foreground at its '
      'start', () {
    // Arrange
    final startedAt = DateTime.utc(2026, 11, 27, 9);
    store.startRun(runOf(id: 'a', startedAt: startedAt));

    // Act
    store.settleUnfinished(const RunId('b'));

    // Assert
    final run = reader.runSummary(const RunId('a'))?.run;
    expect(run?.ending, RunEnding.stoppedInForeground);
    expect(run?.endedAt, startedAt);
  });

  test('settling leaves the current run running', () {
    // Arrange
    store.startRun(runOf(id: 'current', startedAt: DateTime.utc(2026, 11, 27, 9)));

    // Act
    store.settleUnfinished(const RunId('current'));

    // Assert
    expect(reader.runSummary(const RunId('current'))?.run.ending, RunEnding.running);
  });

  test('the entries written in the same context share it', () {
    // Arrange
    store.startRun(runOf(id: 'a', startedAt: DateTime.utc(2026, 11, 27)));
    final context = store.insertContext(
      run: const RunId('a'),
      context: const LogContext(route: '/cart'),
    );

    // Act
    for (var index = 0; index < 3; index++) {
      insertDraft(
        store: store,
        draft: draftOf(message: 'Entry $index.'),
        run: const RunId('a'),
        context: context,
      );
    }

    // Assert
    final entries = _entriesOf(reader: reader, run: const RunId('a'));
    expect(entries, hasLength(3));
    expect(identical(entries.first.context, entries.last.context), isTrue);
  });

  test('each entry is read back with the id its insert gave', () {
    // Arrange
    store.startRun(runOf(id: 'a', startedAt: DateTime.utc(2026, 11, 27)));
    final context = store.insertContext(
      run: const RunId('a'),
      context: const LogContext(route: '/cart'),
    );

    // Act
    final ids = ['First.', 'Second.']
        .map(
          (message) => insertDraft(
            store: store,
            draft: draftOf(message: message),
            run: const RunId('a'),
            context: context,
          ),
        )
        .toList();

    // Assert
    final entries = _entriesOf(reader: reader, run: const RunId('a'));
    expect(entries.map((entry) => entry.id), ids);
    expect(ids.last.value, greaterThan(ids.first.value));
  });

  test('an entry keeps its error and its data as written', () {
    // Arrange
    store.startRun(runOf(id: 'a', startedAt: DateTime.utc(2026, 11, 27)));
    final draft = EntryDraft(
      severity: LogSeverity.error,
      message: 'Sync failed.',
      time: DateTime.utc(2026, 11, 27),
      elapsed: Duration.zero,
      tag: const LogTag('sync'),
      error: const LogError(type: 'FormatException', description: 'bad'),
      data: '{"attempt":2}',
    );

    // Act
    insertDraft(store: store, draft: draft, run: const RunId('a'));

    // Assert
    final entry = _entriesOf(reader: reader, run: const RunId('a')).single;
    expect(entry.tag, const LogTag('sync'));
    expect(entry.error?.type, 'FormatException');
    expect(entry.data, {'attempt': 2});
  });
}
