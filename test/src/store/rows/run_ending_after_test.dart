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
import 'package:fiber_log/src/store/rows/run_ending_after.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

LogEntry _lastEntry({required LogSeverity severity, required AppLifecycleState? lifecycle}) => LogEntry(
  id: const LogId(1),
  runId: const RunId('a'),
  time: DateTime.utc(2026, 11, 27),
  elapsed: Duration.zero,
  severity: severity,
  message: 'Last.',
  context: LogContext(lifecycle: lifecycle),
);

void main() {
  test('a run whose last entry is fatal crashed, wherever the app was', () {
    // Arrange
    final last = _lastEntry(severity: LogSeverity.fatal, lifecycle: AppLifecycleState.paused);

    // Act
    final ending = runEndingAfter(last);

    // Assert
    expect(ending, RunEnding.crashed);
  });

  test('a run whose last entry was written in the background stopped '
      'there', () {
    // Arrange
    final endings = [
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.detached,
      ])
        runEndingAfter(_lastEntry(severity: LogSeverity.error, lifecycle: state)),
    ];

    // Act
    final distinct = endings.toSet();

    // Assert
    expect(distinct, {RunEnding.stoppedInBackground});
  });

  test('a run whose last entry was written in the foreground, or in a state '
      'not known, stopped in the foreground', () {
    // Arrange
    final resumed = _lastEntry(severity: LogSeverity.info, lifecycle: AppLifecycleState.resumed);
    final unknown = _lastEntry(severity: LogSeverity.info, lifecycle: null);

    // Act
    final endings = [runEndingAfter(resumed), runEndingAfter(unknown)];

    // Assert
    expect(endings, everyElement(RunEnding.stoppedInForeground));
  });
}
