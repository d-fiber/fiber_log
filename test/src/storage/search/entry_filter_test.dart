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

import 'package:fiber_log/src/storage/log_storage.dart';
import 'package:fiber_log/src/storage/search/entry_filter.dart';
import 'package:fiber_log/src/storage/search/folded_text_search.dart';
import 'package:fiber_log/src/storage/value/log_id.dart';
import 'package:fiber_log/src/storage/value/run_id.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/log_rows.dart';

const RunId _runId = RunId('a');

void main() {
  late LogStorage storage;

  setUp(() async {
    storage = await initializeStorage();
    storage.runs.insert(runRow(id: _runId.value, startedAt: DateTime.utc(2026, 11, 27)));
  });

  tearDown(() => storage.dispose());

  List<LogId> write(List<String> messages) => writeMessages(storage: storage, run: _runId, messages: messages);

  List<String> read(EntryFilter filter) => storage.entries.where(filter).get().map((row) => row.entry.message).toList();

  test('an empty filter has no condition and reads the newest first', () {
    // Arrange
    const filter = EntryFilter();

    // Act
    final isFiltering = filter.isFiltering;

    // Assert
    expect(isFiltering, isFalse);
    expect(filter.isFilteringBesideFoldedText, isFalse);
    expect(filter.isNewestFirst, isTrue);
    expect(filter.foldedText, isNull);
  });

  test('every value is bound, never written into the SQL', () {
    // Arrange
    write(["x'); DROP TABLE logan_entries; --"]);
    final filter = EntryFilter(
      runs: const [RunId("x'); DROP TABLE logan_entries; --")],
      from: DateTime.utc(2026),
      to: DateTime.utc(2027),
      minSeverity: infoRank,
      severities: const [errorRank],
      tags: const ["t' OR 1=1"],
      route: "/r' OR 1=1",
      text: "' OR 1=1",
      isFailed: true,
      isNewestFirst: false,
    );

    // Act
    final messages = read(filter);

    // Assert
    expect(messages, isEmpty);
    expect(read(const EntryFilter()), hasLength(1));
  });

  test('the wildcards of LIKE are taken as written in an ASCII text', () {
    // Arrange
    write([r'50%_A\b', r'50xyA\b', '50%_ab']);
    const filter = EntryFilter(text: r'50%_a\b');

    // Act
    final messages = read(filter);

    // Assert
    expect(messages, [r'50%_A\b']);
  });

  test('a text outside ASCII is folded and found in Dart', () {
    // Arrange
    write(['Un ÉTÉ chaud.', 'Un hiver.', 'un été.']);
    const filter = EntryFilter(text: 'ÉtÉ');

    // Act
    final messages = read(filter);

    // Assert
    expect(filter.foldedText, 'été');
    expect(filter.isFiltering, isTrue);
    expect(filter.isFilteringBesideFoldedText, isFalse);
    expect(messages, ['un été.', 'Un ÉTÉ chaud.']);
  });

  test('a text outside ASCII is found across the batches of its search', () {
    // Arrange
    write([
      for (var index = 0; index < FoldedTextSearch.batchSize * 2 + 3; index++)
        if (index.isEven) 'Été $index.' else 'Hiver $index.',
    ]);
    const filter = EntryFilter(text: 'été');

    // Act
    final rows = storage.entries.where(filter).get(limit: 5, offset: FoldedTextSearch.batchSize);
    final count = storage.entries.where(filter).count();

    // Assert
    expect(count, FoldedTextSearch.batchSize + 2);
    expect(rows.map((row) => row.entry.message), ['Été 2.', 'Été 0.']);
  });

  test('a cursor reads before its entry newest first and after it oldest '
      'first', () {
    // Arrange
    final ids = write(['First.', 'Second.', 'Third.']);

    // Act
    final newest = read(EntryFilter(after: ids[1]));
    final oldest = read(EntryFilter(after: ids[1], isNewestFirst: false));

    // Assert
    expect(newest, ['First.']);
    expect(oldest, ['Third.']);
  });

  test('newerThan keeps the entries written after it in either order', () {
    // Arrange
    final ids = write(['First.', 'Second.', 'Third.']);

    // Act
    final newest = read(EntryFilter(newerThan: ids[0]));
    final oldest = read(EntryFilter(newerThan: ids[0], isNewestFirst: false));

    // Assert
    expect(newest, ['Third.', 'Second.']);
    expect(oldest, ['Second.', 'Third.']);
  });

  test('an empty list matches no entry', () {
    // Arrange
    write(['Tagged nowhere.']);
    const filter = EntryFilter(tags: []);

    // Act
    final messages = read(filter);

    // Assert
    expect(messages, isEmpty);
  });

  test('fold lowers accented letters too', () {
    // Arrange
    const text = 'ÉTÉ Œuvre';

    // Act
    final folded = EntryFilter.fold(text);

    // Assert
    expect(folded, 'été œuvre');
  });
}
