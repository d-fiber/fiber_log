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

import '../support/scenario_log.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(Log.dispose);

  Future<RunId> pastRun({required DatabaseFile file, required List<String> messages}) async {
    await startLog(database: file.open());
    final runId = Log.run!.id;
    for (final message in messages) {
      Log.error(message: message);
    }
    await Log.dispose();
    return runId;
  }

  group('runs', () {
    test('gives every run, the latest launched first, with its counts', () async {
      // Arrange
      final file = DatabaseFile();
      final firstRunId = await pastRun(file: file, messages: ['Failed.', 'Failed again.']);
      await startLog(database: file.open());
      Log.info(message: 'Fine.');
      Log.fatal(message: 'Broken.');

      // Act
      final runs = Log.logs.runs.value;

      // Assert
      expect(runs.map((summary) => summary.run.id), [Log.run!.id, firstRunId]);
      expect(runs.first.entryCount, 2);
      expect(runs.first.errorCount, 1);
      expect(runs.first.run.ending, RunEnding.running);
      expect(runs.last.entryCount, 2);
      expect(runs.last.errorCount, 2);
      expect(runs.last.run.ending, RunEnding.closed);
      expect(runs.last.run.endedAt, isNotNull);
    });

    test('run gives one run with its counts, and null for an unknown id', () async {
      // Arrange
      await startLog();
      Log.info(message: 'One.');

      // Act
      final summary = Log.logs.run(Log.run!.id).value;

      // Assert
      expect(summary!.run.id, Log.run!.id);
      expect(summary.entryCount, 1);
      expect(summary.errorCount, 0);
      expect(Log.logs.run(const RunId('missing')).value, isNull);
    });
  });

  group('statistics', () {
    test('counts the entries by severity, by tag and by run', () async {
      // Arrange
      final file = DatabaseFile();
      final firstRunId = await pastRun(file: file, messages: ['Past.']);
      await startLog(database: file.open());
      Log.info(message: 'Paid.', tag: const LogTag('payment'));
      Log.info(message: 'Paid again.', tag: const LogTag('payment'));
      Log.warning(message: 'Synced late.', tag: const LogTag('sync'));
      Log.error(message: 'Untagged.', error: const FormatException('bad'));

      // Act
      final statistics = Log.logs.statistics.value;

      // Assert
      expect(statistics.total, 5);
      expect(statistics.withError, 1);
      expect(statistics.untagged, 2);
      expect(statistics.bySeverity, {
        LogSeverity.trace: 0,
        LogSeverity.debug: 0,
        LogSeverity.info: 2,
        LogSeverity.warning: 1,
        LogSeverity.error: 2,
        LogSeverity.fatal: 0,
      });
      expect(statistics.byTag.keys, [const LogTag('payment'), const LogTag('sync')]);
      expect(statistics.byTag.values, [2, 1]);
      expect(statistics.byRun.keys, [Log.run!.id, firstRunId]);
      expect(statistics.byRun.values, [4, 1]);
    });

    test('counts only the entries of its query, whatever its limit', () async {
      // Arrange
      await startLog();
      Log.setRoute('/cart');
      Log.info(message: 'On the cart.', tag: const LogTag('cart'));
      Log.setRoute('/home');
      Log.info(message: 'At home.', tag: const LogTag('home'));

      // Act
      final statistics = Log.logs.where(const LogQuery(route: '/cart', limit: 0)).statistics.value;

      // Assert
      expect(statistics.total, 1);
      expect(statistics.byTag, {const LogTag('cart'): 1});
    });
  });

  group('clear', () {
    test('deletes every entry and every past run, and the current run goes '
        'on', () async {
      // Arrange
      final file = DatabaseFile();
      await pastRun(file: file, messages: ['Past.']);
      await startLog(database: file.open());
      Log.info(message: 'Current.');

      // Act
      final deleted = Log.logs.clear();

      // Assert
      expect(deleted, 2);
      expect(Log.logs.all.value, isEmpty);
      expect(Log.logs.runs.value.single.run.id, Log.run!.id);
      Log.info(message: 'Written after the clear.');
      expect(messagesOf(Log.logs.all.value), ['Written after the clear.']);
    });

    test('clearBefore deletes the older entries, never the current run', () async {
      // Arrange
      final file = DatabaseFile();
      await startLog(database: file.open());
      final pastRunId = Log.run!.id;
      writeAt(time: DateTime.utc(2026, 11, 2), message: 'Old.');
      writeAt(time: DateTime.utc(2026, 11, 10), message: 'At the cutoff.');
      await Log.dispose();
      await startLog(database: file.open());
      writeAt(time: DateTime.utc(2026, 10, 2), message: 'Current, dated earlier.');

      // Act
      final deleted = Log.logs.clearBefore(DateTime.utc(2026, 11, 10));

      // Assert
      expect(deleted, 1);
      expect(messagesOf(Log.logs.all.value), ['Current, dated earlier.', 'At the cutoff.']);
      expect(Log.logs.run(pastRunId).value, isNotNull);
    });

    test('clearRun deletes a past run with its entries', () async {
      // Arrange
      final file = DatabaseFile();
      final pastRunId = await pastRun(file: file, messages: ['Past 1.', 'Past 2.']);
      await startLog(database: file.open());
      Log.info(message: 'Current.');

      // Act
      final deleted = Log.logs.clearRun(pastRunId);

      // Assert
      expect(deleted, 2);
      expect(Log.logs.run(pastRunId).value, isNull);
      expect(messagesOf(Log.logs.all.value), ['Current.']);
    });

    test('clearRun of the current run empties it and keeps it', () async {
      // Arrange
      await startLog();
      Log.info(message: 'Current.');

      // Act
      final deleted = Log.logs.clearRun(Log.run!.id);

      // Assert
      expect(deleted, 1);
      expect(Log.logs.run(Log.run!.id).value!.entryCount, 0);
      Log.info(message: 'Written after.');
      expect(messagesOf(Log.logs.ofCurrentRun.value), ['Written after.']);
    });

    test('clearRun of an unknown run deletes nothing', () async {
      // Arrange
      await startLog();
      Log.info(message: 'Kept.');

      // Act
      final deleted = Log.logs.clearRun(const RunId('missing'));

      // Assert
      expect(deleted, 0);
      expect(Log.logs.count.value, 1);
    });
  });
}
