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
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(Log.dispose);

  test('initializeConsole starts Log without a run', () async {
    // Act
    await Log.initializeConsole(isPrintingToConsole: false);

    // Assert
    expect(Log.isInitialized.value, isTrue);
    expect(Log.run, isNull);
    expect(Log.recentEntries.value, isEmpty);
  });

  test('an entry is kept with its severity, message, tag, data and error', () async {
    // Arrange
    await Log.initializeConsole(isPrintingToConsole: false);

    // Act
    Log.error(
      message: 'Payment refused.',
      error: const FormatException('bad amount'),
      tag: const LogTag('payment'),
      data: {'items': 3, 'at': DateTime.utc(2026)},
    );

    // Assert
    final entry = Log.recentEntries.value.single;
    expect(entry.severity, LogSeverity.error);
    expect(entry.message, 'Payment refused.');
    expect(entry.tag, const LogTag('payment'));
    expect(entry.data, {'items': 3, 'at': '2026-01-01T00:00:00.000Z'});
    expect(entry.error!.type, 'FormatException');
    expect(entry.context, const LogContext());
  });

  test('the entries share the id of the run and number from 1', () async {
    // Arrange
    final runId = RegExp(r'^\d{8}T\d{6}Z-[0-9a-f]{4}$');
    await Log.initializeConsole(isPrintingToConsole: false);

    // Act
    Log.info(message: 'First.');
    Log.info(message: 'Second.');

    // Assert
    final entries = Log.recentEntries.value;
    expect(entries.map((entry) => entry.id.value), [1, 2]);
    expect(entries.map((entry) => entry.runId).toSet(), hasLength(1));
    expect(entries.first.runId.value, matches(runId));
    expect(entries.first.data, isNull);
  });

  test('the entries written before initializeConsole are kept first', () async {
    // Arrange
    Log.info(message: 'Before.');

    // Act
    await Log.initializeConsole(isPrintingToConsole: false);
    Log.info(message: 'After.');

    // Assert
    expect(Log.recentEntries.value.map((entry) => entry.message), ['Before.', 'After.']);
  });

  test('only the last recentLimit entries are kept, the oldest first', () async {
    // Arrange
    await Log.initializeConsole(isPrintingToConsole: false);

    // Act
    for (var index = 0; index < Log.recentLimit + 2; index++) {
      Log.debug(message: 'Entry $index.');
    }

    // Assert
    final entries = Log.recentEntries.value;
    expect(entries, hasLength(Log.recentLimit));
    expect(entries.first.message, 'Entry 2.');
    expect(entries.last.message, 'Entry ${Log.recentLimit + 1}.');
  });

  test('recentEntries tells each new entry', () async {
    // Arrange
    await Log.initializeConsole(isPrintingToConsole: false);
    final counts = <int>[];
    final subscription = Log.recentEntries.stream.listen((entries) => counts.add(entries.length));
    addTearDown(subscription.cancel);

    // Act
    Log.info(message: 'One.');
    Log.info(message: 'Two.');
    await pumpEventQueue();

    // Assert
    expect(counts, containsAllInOrder([1, 2]));
  });

  test('dispose empties recentEntries and stops keeping the entries', () async {
    // Arrange
    await Log.initializeConsole(isPrintingToConsole: false);
    Log.info(message: 'Kept.');

    // Act
    await Log.dispose();
    Log.info(message: 'Not kept.');

    // Assert
    expect(Log.isInitialized.value, isFalse);
    expect(Log.recentEntries.value, isEmpty);
  });

  test('the logs cannot be read: there is no database', () async {
    // Arrange
    await Log.initializeConsole(isPrintingToConsole: false);

    // Act
    List<LogRunSummary> read() => Log.logs.runs.value;

    // Assert
    expect(read, throwsA(isA<LogException>().having((failure) => failure.code, 'code', LogErrorCode.notInitialized)));
  });

  test('initialize after initializeConsole does nothing', () async {
    // Arrange
    await Log.initializeConsole(isPrintingToConsole: false);

    // Act
    await Log.initialize(device: const LogDeviceSource.none());

    // Assert
    expect(Log.run, isNull);
    expect(Log.isInitialized.value, isTrue);
  });

  test('initializeConsole during a dispose starts once the dispose ends', () async {
    // Arrange
    await Log.initializeConsole(isPrintingToConsole: false);
    Log.info(message: 'Before the dispose.');
    final disposing = Log.dispose();

    // Act
    final initializing = Log.initializeConsole(isPrintingToConsole: false);
    await disposing;
    await initializing;

    // Assert
    expect(Log.isInitialized.value, isTrue);
    expect(Log.recentEntries.value, isEmpty);
  });

  test('isPrintingToConsole: false prints nothing, true prints each entry', () async {
    // Arrange
    final printed = <String>[];
    final previous = debugPrint;
    debugPrint = (message, {wrapWidth}) => printed.add(message ?? '');
    addTearDown(() => debugPrint = previous);

    // Act
    await Log.initializeConsole(isPrintingToConsole: false);
    Log.info(message: 'Silent.');
    await Log.dispose();
    await Log.initializeConsole(isPrintingToConsole: true);
    Log.info(message: 'Printed.');

    // Assert
    expect(printed.where((line) => line.contains('Silent.')), isEmpty);
    expect(printed.where((line) => line.contains('Printed.')), hasLength(1));
  });
}
