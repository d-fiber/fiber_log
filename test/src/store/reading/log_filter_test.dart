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
import 'package:fiber_log/src/storage/value/severity_rank.dart';
import 'package:fiber_log/src/store/reading/log_filter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('an empty query keeps every entry, the newest first', () {
    // Arrange
    const query = LogQuery();

    // Act
    final stored = LogFilter(query: query).stored;

    // Assert
    expect(stored.isFiltering, isFalse);
    expect(stored.isNewestFirst, isTrue);
    expect(stored.severities, isNull);
    expect(stored.tags, isNull);
  });

  test('a value listed twice in the query is given to the tables once', () {
    // Arrange
    const query = LogQuery(
      runs: [RunId('a'), RunId('b'), RunId('a')],
      severities: [LogSeverity.error, LogSeverity.error],
      tags: [LogTag.network, LogTag.network],
    );

    // Act
    final stored = LogFilter(query: query).stored;

    // Assert
    expect(stored.runs, [const RunId('a'), const RunId('b')]);
    expect(stored.severities, [SeverityRank(LogSeverity.error.index)]);
    expect(stored.tags, ['network']);
  });

  test('every condition of the query is given to the tables', () {
    // Arrange
    final query = LogQuery(
      runs: const [RunId('a')],
      from: DateTime.utc(2026),
      to: DateTime.utc(2027),
      minSeverity: LogSeverity.warning,
      severities: const [LogSeverity.error, LogSeverity.fatal],
      tags: const [LogTag.network],
      route: '/cart',
      text: 'paid',
      isFailed: true,
      order: LogOrder.oldestFirst,
    );

    // Act
    final stored = LogFilter(query: query, after: const LogCursor(LogId(7)), newerThan: const LogId(3)).stored;

    // Assert
    expect(stored.runs, [const RunId('a')]);
    expect(stored.from, DateTime.utc(2026));
    expect(stored.to, DateTime.utc(2027));
    expect(stored.minSeverity, SeverityRank(LogSeverity.warning.index));
    expect(stored.severities, [SeverityRank(LogSeverity.error.index), SeverityRank(LogSeverity.fatal.index)]);
    expect(stored.tags, ['network']);
    expect(stored.route, '/cart');
    expect(stored.text, 'paid');
    expect(stored.isFailed, isTrue);
    expect(stored.after, const LogId(7));
    expect(stored.newerThan, const LogId(3));
    expect(stored.isNewestFirst, isFalse);
  });

  test('an empty set stays a condition that keeps no entry', () {
    // Arrange
    const query = LogQuery(tags: [], severities: []);

    // Act
    final stored = LogFilter(query: query).stored;

    // Assert
    expect(stored.tags, isEmpty);
    expect(stored.severities, isEmpty);
  });

  test('a query it cannot run is refused with an invalidQuery '
      'LogException', () {
    // Arrange
    final queries = [
      const LogQuery(limit: -1),
      const LogQuery(offset: -1),
      LogQuery(from: DateTime.utc(2027), to: DateTime.utc(2026)),
    ];

    // Act
    final checks = queries
        .map(
          (query) =>
              () => LogFilter(query: query),
        )
        .toList();

    // Assert
    for (final check in checks) {
      expect(check, throwsA(isA<LogException>().having((failure) => failure.code, 'code', LogErrorCode.invalidQuery)));
    }
  });
}
