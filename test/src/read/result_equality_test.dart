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
import 'package:fiber_log/src/read/result_equality.dart';
import 'package:flutter_test/flutter_test.dart';

LogEntry _entry({required int id, required DateTime time}) => LogEntry(
  id: LogId(id),
  runId: const RunId('a'),
  time: time,
  elapsed: Duration.zero,
  severity: LogSeverity.info,
  message: 'Entry $id.',
  context: const LogContext(),
);

LogRunSummary _summary({required int entryCount, RunEnding ending = RunEnding.running}) => LogRunSummary(
  run: LogRun(
    id: const RunId('a'),
    startedAt: DateTime.utc(2026, 11, 27),
    ending: ending,
    app: const LogApp(buildMode: BuildMode.release),
    device: const LogDevice(platform: LogPlatform.android),
  ),
  entryCount: entryCount,
  errorCount: 0,
);

void main() {
  final morning = DateTime.utc(2026, 11, 27, 9);

  test('two entries with the same id and time are the same, whatever their '
      'instance', () {
    // Arrange
    final first = _entry(id: 1, time: morning);
    final second = _entry(id: 1, time: morning);

    // Act
    final isSame = sameEntry(previous: first, next: second);

    // Assert
    expect(isSame, isTrue);
  });

  test('an id given again after a deletion is a new entry, told by its '
      'time', () {
    // Arrange
    final deleted = _entry(id: 1, time: morning);
    final reused = _entry(id: 1, time: morning.add(const Duration(seconds: 1)));

    // Act
    final isSame = sameEntry(previous: deleted, next: reused);

    // Assert
    expect(isSame, isFalse);
  });

  test('two lists of entries are the same only in the same order', () {
    // Arrange
    final first = _entry(id: 1, time: morning);
    final second = _entry(id: 2, time: morning);

    // Act
    final isSameInOrder = sameEntries(previous: [first, second], next: [first, second]);
    final isSameWhenSwapped = sameEntries(previous: [first, second], next: [second, first]);
    final isSameWhenShorter = sameEntries(previous: [first, second], next: [first]);

    // Assert
    expect(isSameInOrder, isTrue);
    expect(isSameWhenSwapped, isFalse);
    expect(isSameWhenShorter, isFalse);
  });

  test('a run changes with its counts and with its description', () {
    // Arrange
    final before = _summary(entryCount: 1);

    // Act
    final isSameWhenUnchanged = sameRun(previous: before, next: _summary(entryCount: 1));
    final isSameWhenCounted = sameRun(previous: before, next: _summary(entryCount: 2));
    final isSameWhenEnded = sameRun(
      previous: before,
      next: _summary(entryCount: 1, ending: RunEnding.closed),
    );

    // Assert
    expect(isSameWhenUnchanged, isTrue);
    expect(isSameWhenCounted, isFalse);
    expect(isSameWhenEnded, isFalse);
  });

  test('null is the same only as null', () {
    // Arrange
    final entry = _entry(id: 1, time: morning);

    // Act
    final isSameWhenBothNull = sameEntry(previous: null, next: null);
    final isSameWhenOneNull = sameEntry(previous: entry, next: null);
    final isSameWithoutRuns = sameRun(previous: null, next: null);

    // Assert
    expect(isSameWhenBothNull, isTrue);
    expect(isSameWhenOneNull, isFalse);
    expect(isSameWithoutRuns, isTrue);
  });
}
