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
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('two queries of the same filters are equal, whatever the order of '
      'their sets', () {
    // Arrange
    final first = LogQuery(
      runs: const {RunId('a'), RunId('b')},
      from: DateTime.utc(2026),
      severities: const {LogSeverity.error, LogSeverity.fatal},
      tags: const {LogTag('x'), LogTag('y')},
      text: 'paid',
      limit: 10,
    );

    // Act
    final second = LogQuery(
      runs: const {RunId('b'), RunId('a')},
      from: DateTime.utc(2026),
      severities: const {LogSeverity.fatal, LogSeverity.error},
      tags: const {LogTag('y'), LogTag('x')},
      text: 'paid',
      limit: 10,
    );

    // Assert
    expect(second, first);
    expect(second.hashCode, first.hashCode);
  });

  test('a query differs from one of another filter', () {
    // Arrange
    const query = LogQuery(minSeverity: LogSeverity.warning);

    // Act
    final others = [
      const LogQuery(),
      const LogQuery(minSeverity: LogSeverity.error),
      const LogQuery(minSeverity: LogSeverity.warning, tags: {}),
      const LogQuery(minSeverity: LogSeverity.warning, order: LogOrder.oldestFirst),
      const LogQuery(minSeverity: LogSeverity.warning, offset: 1),
    ];

    // Assert
    for (final other in others) {
      expect(other, isNot(query));
    }
  });

  test('a query left empty reads every entry, the newest first', () {
    // Arrange
    const query = LogQuery();

    // Act
    final values = [
      query.runs,
      query.from,
      query.to,
      query.minSeverity,
      query.severities,
      query.tags,
      query.route,
      query.text,
      query.isFailed,
      query.limit,
    ];

    // Assert
    expect(values, everyElement(isNull));
    expect(query.order, LogOrder.newestFirst);
    expect(query.offset, 0);
  });
}
