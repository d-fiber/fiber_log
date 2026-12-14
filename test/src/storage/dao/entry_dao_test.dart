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
    storage = await openStorage();
    storage.runs
      ..insert(runRow(id: _first.value, startedAt: DateTime.utc(2026)))
      ..insert(runRow(id: _second.value, startedAt: DateTime.utc(2026)));
    cart = storage.contexts.insert(run: _first, json: '{"route":"/cart"}');
    home = storage.contexts.insert(run: _second, json: '{"route":"/home"}');
  });

  tearDown(() => storage.close());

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

  test('insert gives growing ids, and find reads the entry with its '
      'context', () {
    // Arrange
    final first = insert(message: 'First.', tag: 'network', error: '{}');

    // Act
    final second = insert(message: 'Second.');

    // Assert
    expect(second.value, greaterThan(first.value));
    final found = storage.entries.find(first);
    expect(found?.entry.message, 'First.');
    expect(found?.entry.tag, 'network');
    expect(found?.entry.error, '{}');
    expect(found?.entry.severity, infoRank);
    expect(found?.context.json, '{"route":"/cart"}');
    expect(storage.entries.find(const LogId(999)), isNull);
  });

  test('read gives the entries in the order of the filter, with its limit '
      'and its offset', () {
    // Arrange
    for (final message in ['A', 'B', 'C', 'D']) {
      insert(message: message);
    }

    // Act
    final newest = storage.entries.read(const EntryFilter(), limit: 2);
    final oldest = storage.entries.read(const EntryFilter(isNewestFirst: false), limit: 2, offset: 1);

    // Assert
    expect([for (final row in newest) row.entry.message], ['D', 'C']);
    expect([for (final row in oldest) row.entry.message], ['B', 'C']);
  });

  test('read keeps the entries of a route, a run, a tag, a severity and an '
      'error', () {
    // Arrange
    insert(message: 'Cart.');
    insert(run: _second, context: home, message: 'Home.', tag: 'network');
    insert(message: 'Failed.', severity: errorRank, error: '{"type":"E"}');

    // Act
    List<String> messages(EntryFilter filter) => [for (final row in storage.entries.read(filter)) row.entry.message];

    // Assert
    expect(messages(const EntryFilter(route: '/home')), ['Home.']);
    expect(messages(const EntryFilter(runs: [_first])), ['Failed.', 'Cart.']);
    expect(messages(const EntryFilter(tags: ['network'])), ['Home.']);
    expect(messages(const EntryFilter(minSeverity: errorRank)), ['Failed.']);
    expect(messages(const EntryFilter(isFailed: false)), ['Home.', 'Cart.']);
  });

  test('read keeps the entries from the start included to the end '
      'excluded', () {
    // Arrange
    for (var day = 1; day <= 4; day++) {
      insert(message: '$day', time: DateTime.utc(2026, 1, day));
    }

    // Act
    final rows = storage.entries.read(EntryFilter(from: DateTime.utc(2026, 1, 2), to: DateTime.utc(2026, 1, 4)));

    // Assert
    expect([for (final row in rows) row.entry.message], ['3', '2']);
  });

  test('count and exists agree with read', () {
    // Arrange
    insert(message: 'Paid.');
    insert(message: 'Refused.', severity: errorRank);

    // Act
    final all = storage.entries.count(const EntryFilter());
    final errors = storage.entries.count(const EntryFilter(minSeverity: errorRank));

    // Assert
    expect(all, 2);
    expect(errors, 1);
    expect(storage.entries.exists(const EntryFilter(text: 'paid')), isTrue);
    expect(storage.entries.exists(const EntryFilter(text: 'lost')), isFalse);
  });

  test('lastId and lastOf give the entry written last, overall and in a '
      'run', () {
    // Arrange
    final inFirst = insert(message: 'First run.');
    final inSecond = insert(run: _second, context: home, message: 'Second.');

    // Act
    final last = storage.entries.lastId();
    final lastOfFirst = storage.entries.lastOf(_first);

    // Assert
    expect(last, inSecond);
    expect(lastOfFirst?.entry.id, inFirst);
    expect(lastOfFirst?.context.id, cart);
    expect(storage.entries.lastOf(const RunId('none')), isNull);
  });

  test('countIn counts the entries of a run, and those at least as '
      'serious', () {
    // Arrange
    insert(message: 'Info.');
    insert(message: 'Error.', severity: errorRank);
    insert(run: _second, context: home, message: 'Elsewhere.');

    // Act
    final all = storage.entries.countIn(_first);
    final errors = storage.entries.countIn(_first, atLeast: errorRank);

    // Assert
    expect(all, 2);
    expect(errors, 1);
  });

  test('tally counts the entries by severity, by tag and by run', () {
    // Arrange
    insert(tag: 'network');
    insert(tag: 'network', severity: errorRank, error: '{}');
    insert(run: _second, context: home);

    // Act
    final tally = storage.entries.tally(const EntryFilter());

    // Assert
    Map<K, int> asMap<K>(List<Group<K, int>> groups) => {for (final group in groups) group.key: group.value};
    expect(asMap(tally.bySeverity), {infoRank: 2, errorRank: 1});
    expect(asMap(tally.byTag), {'network': 2, null: 1});
    expect(asMap(tally.byRun), {_first: 2, _second: 1});
    expect(tally.withError, 1);
  });

  test('deleteBefore deletes the old entries by batches, never those of the '
      'run it keeps', () {
    // Arrange
    for (var index = 0; index < 5; index++) {
      insert(time: DateTime.utc(2025));
    }
    insert(run: _second, context: home, time: DateTime.utc(2025));
    insert(time: DateTime.utc(2027));
    final cutoff = DateTime.utc(2026);

    // Act
    final firstBatch = storage.entries.deleteBefore(cutoff: cutoff, keep: _second, limit: 3);
    final rest = storage.entries.deleteBefore(cutoff: cutoff, keep: _second);

    // Assert
    expect(firstBatch, 3);
    expect(rest, 2);
    expect(storage.entries.count(const EntryFilter()), 2);
  });

  test('deleteRun deletes the entries of one run, deleteAll every one', () {
    // Arrange
    insert();
    insert();
    insert(run: _second, context: home);

    // Act
    final ofFirst = storage.entries.deleteRun(_first);
    final remaining = storage.entries.deleteAll();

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
      storage.entries.deleteAll();
      throw StateError('Stopped halfway.');
    });

    // Assert
    expect(clearThenFail, throwsStateError);
    expect(storage.entries.count(const EntryFilter()), 1);
  });
}
