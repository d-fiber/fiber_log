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

import 'dart:async';

import 'package:fiber_log/fiber_log.dart';
import 'package:fiber_log/testing.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart' hide Database;

import '../support/scenario_log.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(Logan.dispose);

  test('fifty initialize and dispose calls without waiting end on one '
      'working run', () async {
    // Arrange
    final file = DatabaseFile();
    final calls = <Future<void>>[];

    // Act
    for (var index = 0; index < 50; index++) {
      calls
        ..add(startLog(database: file.open()))
        ..add(Logan.dispose());
    }
    calls.add(startLog(database: file.open()));
    await Future.wait(calls);
    Logan.info(message: 'Last run.');

    // Assert
    expect(Logan.isInitialized.value, isTrue);
    expect(messagesOf(Logan.logs.currentRun.value), ['Last run.']);
    final runs = Logan.logs.runSummaries.value;
    expect(runs.first.run.id, Logan.run!.id);
    expect(runs.skip(1).map((summary) => summary.run.ending), everyElement(RunEnding.closed));
  });

  test('a read during dispose either reads or throws notInitialized, never '
      'anything else', () async {
    // Arrange
    await startLog();
    Logan.info(message: 'Read.');

    // Act
    final disposing = Logan.dispose();
    Object? outcome;
    try {
      outcome = Logan.logs.count.value;
    } on LogException catch (failure) {
      outcome = failure.code;
    }
    await disposing;

    // Assert
    expect(outcome, anyOf(1, LogErrorCode.notInitialized));
  });

  test('a stream listened to while initialize runs is refused at the call', () async {
    // Arrange
    final starting = startLog();

    // Act
    Stream<LogEntry> tail() => Logan.logs.tail();

    // Assert
    expect(tail, throwsLogException(LogErrorCode.notInitialized));
    await starting;
  });

  test('startLogForTest prints nothing, reads no device and starts a run '
      'on the given database', () async {
    // Arrange
    final printed = <String>[];
    final previous = debugPrint;
    debugPrint = (message, {wrapWidth}) => printed.add(message ?? '');
    addTearDown(() => debugPrint = previous);
    final database = sqlite3.openInMemory();

    // Act
    await startLogForTest(database: database);
    Logan.info(message: 'Quiet.');

    // Assert
    expect(printed, isEmpty);
    expect(Logan.logs.latest(1).value.single.context.network, isNull);
    expect(database.select('SELECT COUNT(*) AS count FROM logan_entries').first['count'], 1);
  });

  test('startLogForTest throws what initialize throws', () async {
    // Arrange
    const options = LogOptions(keepFor: Duration(days: -1));

    // Act
    Future<void> start() => startLogForTest(options: options, database: sqlite3.openInMemory());

    // Assert
    await expectLater(start, throwsLogException(LogErrorCode.invalidKeepFor));
  });
}
