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
import 'package:fiber_log/src/storage/log_storage.dart';
import 'package:fiber_log/src/storage/search/entry_filter.dart';
import 'package:fiber_log/src/storage/value/context_id.dart';
import 'package:fiber_log/src/storage/value/log_id.dart';
import 'package:fiber_log/src/storage/value/run_id.dart';
import 'package:fiber_log/src/storage/value/severity_rank.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/log_rows.dart';

const RunId _first = RunId('first');
const RunId _second = RunId('second');

void main() {
  late LogStorage storage;
  late ContextId cart;
  late ContextId home;

  setUp(() async {
    storage = await initializeStorage();
    storage.runs
      ..insert(runRow(id: _first.value, startedAt: DateTime.utc(2026)))
      ..insert(runRow(id: _second.value, startedAt: DateTime.utc(2026)));
    cart = storage.contexts.insert(run: _first, json: '{"route":"/cart"}');
    home = storage.contexts.insert(run: _second, json: '{"route":"/home"}');
  });

  tearDown(() => storage.dispose());

  LogId insert({
    RunId run = _first,
    ContextId? context,
    String message = 'Entry.',
    DateTime? time,
    SeverityRank severity = infoRank,
    String? tag,
    String? error,
  }) => storage.entries.insert(
    entryDraft(
      run: run,
      context: context ?? cart,
      message: message,
      time: time,
      severity: severity,
      tag: tag,
      error: error,
    ),
  );

  test('insert gives growing ids, and key(id).get() reads the entry with its '
      'context', () {
    // Arrange
    final first = insert(message: 'First.', tag: 'network', error: '{}');

    // Act
    final second = insert(message: 'Second.');

    // Assert
    expect(second.value, greaterThan(first.value));
    final found = storage.entries.key(first).get();
    expect(found?.entry.message, 'First.');
    expect(found?.entry.tag, 'network');
    expect(found?.entry.error, '{}');
    expect(found?.entry.severity, infoRank);
    expect(found?.context.json, '{"route":"/cart"}');
    expect(storage.entries.key(const LogId(999)).get(), isNull);
  });

  test('where(filter).get gives the entries in the order of the filter, with its limit '
      'and its offset', () {
    // Arrange
    for (final message in ['A', 'B', 'C', 'D']) {
      insert(message: message);
    }

    // Act
    final newest = storage.entries.where(const EntryFilter()).get(limit: 2);
    final oldest = storage.entries.where(const EntryFilter(isNewestFirst: false)).get(limit: 2, offset: 1);

    // Assert
    expect(newest.map((row) => row.entry.message).toList(), ['D', 'C']);
    expect(oldest.map((row) => row.entry.message).toList(), ['B', 'C']);
  });

  test('where(filter).get keeps the entries of a route, a run, a tag, a severity and an '
      'error', () {
    // Arrange
    insert(message: 'Cart.');
    insert(run: _second, context: home, message: 'Home.', tag: 'network');
    insert(message: 'Failed.', severity: errorRank, error: '{"type":"E"}');

    // Act
    List<String> messages(EntryFilter filter) =>
        storage.entries.where(filter).get().map((row) => row.entry.message).toList();

    // Assert
    expect(messages(const EntryFilter(route: '/home')), ['Home.']);
    expect(messages(const EntryFilter(runs: [_first])), ['Failed.', 'Cart.']);
    expect(messages(const EntryFilter(tags: ['network'])), ['Home.']);
    expect(messages(const EntryFilter(minSeverity: errorRank)), ['Failed.']);
    expect(messages(const EntryFilter(isFailed: false)), ['Home.', 'Cart.']);
  });

  test('where(filter).get keeps the entries from the start included to the end '
      'excluded', () {
    // Arrange
    for (var day = 1; day <= 4; day++) {
      insert(message: '$day', time: DateTime.utc(2026, 1, day));
    }

    // Act
    final rows = storage.entries.where(EntryFilter(from: DateTime.utc(2026, 1, 2), to: DateTime.utc(2026, 1, 4))).get();

    // Assert
    expect(rows.map((row) => row.entry.message).toList(), ['3', '2']);
  });

  test('count and exists agree with get', () {
    // Arrange
    insert(message: 'Paid.');
    insert(message: 'Refused.', severity: errorRank);

    // Act
    final all = storage.entries.where(const EntryFilter()).count();
    final errors = storage.entries.where(const EntryFilter(minSeverity: errorRank)).count();

    // Assert
    expect(all, 2);
    expect(errors, 1);
    expect(storage.entries.where(const EntryFilter(text: 'paid')).exists(), isTrue);
    expect(storage.entries.where(const EntryFilter(text: 'lost')).exists(), isFalse);
  });

  test('lastId and run(run).last() give the entry written last, overall and in a '
      'run', () {
    // Arrange
    final inFirst = insert(message: 'First run.');
    final inSecond = insert(run: _second, context: home, message: 'Second.');

    // Act
    final last = storage.entries.lastId();
    final lastOfFirst = storage.entries.run(_first).last();

    // Assert
    expect(last, inSecond);
    expect(lastOfFirst?.entry.id, inFirst);
    expect(lastOfFirst?.context.id, cart);
    expect(storage.entries.run(const RunId('none')).last(), isNull);
  });

  test('run(run).count counts the entries of a run, and those at least as '
      'serious', () {
    // Arrange
    insert(message: 'Info.');
    insert(message: 'Error.', severity: errorRank);
    insert(run: _second, context: home, message: 'Elsewhere.');

    // Act
    final all = storage.entries.run(_first).count();
    final errors = storage.entries.run(_first).count(atLeast: errorRank);

    // Assert
    expect(all, 2);
    expect(errors, 1);
  });

  test('where(filter).tally counts the entries by severity, by tag and by run', () {
    // Arrange
    insert(tag: 'network');
    insert(tag: 'network', severity: errorRank, error: '{}');
    insert(run: _second, context: home);

    // Act
    final tally = storage.entries.where(const EntryFilter()).tally();

    // Assert
    Map<K, int> asMap<K>(List<Group<K, int>> groups) => {for (final group in groups) group.key: group.value};
    expect(asMap(tally.bySeverity), {infoRank: 2, errorRank: 1});
    expect(asMap(tally.byTag), {'network': 2, null: 1});
    expect(asMap(tally.byRun), {_first: 2, _second: 1});
    expect(tally.withError, 1);
  });

  test('before(cutoff).delete deletes the old entries by batches, never those of the '
      'run it keeps', () {
    // Arrange
    for (var index = 0; index < 5; index++) {
      insert(time: DateTime.utc(2025));
    }
    insert(run: _second, context: home, time: DateTime.utc(2025));
    insert(time: DateTime.utc(2027));
    final cutoff = DateTime.utc(2026);

    // Act
    final firstBatch = storage.entries.before(cutoff).delete(keep: _second, limit: 3);
    final rest = storage.entries.before(cutoff).delete(keep: _second);

    // Assert
    expect(firstBatch, 3);
    expect(rest, 2);
    expect(storage.entries.where(const EntryFilter()).count(), 2);
  });

  test('run(run).delete() deletes the entries of one run, all.delete() every one', () {
    // Arrange
    insert();
    insert();
    insert(run: _second, context: home);

    // Act
    final ofFirst = storage.entries.run(_first).delete();
    final remaining = storage.entries.all.delete();

    // Assert
    expect(ofFirst, 2);
    expect(remaining, 1);
    expect(storage.entries.lastId(), isNull);
  });

  test('a transaction that throws leaves every entry in place', () {
    // Arrange
    insert();

    // Act
    void clearThenFail() => storage.transaction<void>(() {
      storage.entries.all.delete();
      throw StateError('Stopped halfway.');
    });

    // Assert
    expect(clearThenFail, throwsStateError);
    expect(storage.entries.where(const EntryFilter()).count(), 1);
  });
}
