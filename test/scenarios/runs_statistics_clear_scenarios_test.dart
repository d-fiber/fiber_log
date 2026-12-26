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

  tearDown(Logan.dispose);

  Future<RunId> pastRun({required DatabaseFile file, required List<String> messages}) async {
    await startLog(database: file.open());
    final runId = Logan.run!.id;
    for (final message in messages) {
      Logan.error(message: message);
    }
    await Logan.dispose();
    return runId;
  }

  group('runs', () {
    test('gives every run, the latest launched first, with its counts', () async {
      // Arrange
      final file = DatabaseFile();
      final firstRunId = await pastRun(file: file, messages: ['Failed.', 'Failed again.']);
      await startLog(database: file.open());
      Logan.info(message: 'Fine.');
      Logan.fatal(message: 'Broken.');

      // Act
      final runs = Logan.logs.runSummaries.value;

      // Assert
      expect(runs.map((summary) => summary.run.id), [Logan.run!.id, firstRunId]);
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
      Logan.info(message: 'One.');

      // Act
      final summary = Logan.logs.runSummary(Logan.run!.id).value;

      // Assert
      expect(summary!.run.id, Logan.run!.id);
      expect(summary.entryCount, 1);
      expect(summary.errorCount, 0);
      expect(Logan.logs.runSummary(const RunId('missing')).value, isNull);
    });
  });

  group('statistics', () {
    test('counts the entries by severity, by tag and by run', () async {
      // Arrange
      final file = DatabaseFile();
      final firstRunId = await pastRun(file: file, messages: ['Past.']);
      await startLog(database: file.open());
      Logan.info(message: 'Paid.', tag: const LogTag('payment'));
      Logan.info(message: 'Paid again.', tag: const LogTag('payment'));
      Logan.warning(message: 'Synced late.', tag: const LogTag('sync'));
      Logan.error(message: 'Untagged.', error: const FormatException('bad'));

      // Act
      final statistics = Logan.logs.statistics.value;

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
      expect(statistics.byRun.keys, [Logan.run!.id, firstRunId]);
      expect(statistics.byRun.values, [4, 1]);
    });

    test('counts only the entries of its query, whatever its limit', () async {
      // Arrange
      await startLog();
      Logan.setRoute('/cart');
      Logan.info(message: 'On the cart.', tag: const LogTag('cart'));
      Logan.setRoute('/home');
      Logan.info(message: 'At home.', tag: const LogTag('home'));

      // Act
      final statistics = Logan.logs.where(const LogQuery(route: '/cart', limit: 0)).statistics.value;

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
      Logan.info(message: 'Current.');

      // Act
      final deleted = Logan.logs.all.delete();

      // Assert
      expect(deleted, 2);
      expect(Logan.logs.all.value, isEmpty);
      expect(Logan.logs.runSummaries.value.single.run.id, Logan.run!.id);
      Logan.info(message: 'Written after the clear.');
      expect(messagesOf(Logan.logs.all.value), ['Written after the clear.']);
    });

    test('before(cutoff).delete() deletes the older entries, never the current run', () async {
      // Arrange
      final file = DatabaseFile();
      await startLog(database: file.open());
      final pastRunId = Logan.run!.id;
      writeAt(time: DateTime.utc(2026, 11, 2), message: 'Old.');
      writeAt(time: DateTime.utc(2026, 11, 10), message: 'At the cutoff.');
      await Logan.dispose();
      await startLog(database: file.open());
      writeAt(time: DateTime.utc(2026, 10, 2), message: 'Current, dated earlier.');

      // Act
      final deleted = Logan.logs.before(DateTime.utc(2026, 11, 10)).delete();

      // Assert
      expect(deleted, 1);
      expect(messagesOf(Logan.logs.all.value), ['Current, dated earlier.', 'At the cutoff.']);
      expect(Logan.logs.runSummary(pastRunId).value, isNotNull);
    });

    test('before(cutoff) reads the entries its delete() deletes, never those of the current run', () async {
      // Arrange
      final file = DatabaseFile();
      await startLog(database: file.open());
      writeAt(time: DateTime.utc(2026, 11, 2), message: 'Old.');
      writeAt(time: DateTime.utc(2026, 11, 3), message: 'Old too.');
      writeAt(time: DateTime.utc(2026, 11, 12), message: 'Recent.');
      await Logan.dispose();
      await startLog(database: file.open());
      writeAt(time: DateTime.utc(2026, 10, 2), message: 'Current, dated earlier.');
      final before = Logan.logs.before(DateTime.utc(2026, 11, 10));
      final read = messagesOf(before.value);
      final counted = before.count.value;

      // Act
      final deleted = before.delete();

      // Assert
      expect(read, ['Old too.', 'Old.']);
      expect(counted, 2);
      expect(deleted, counted);
      expect(before.value, isEmpty);
      expect(messagesOf(Logan.logs.all.value), ['Current, dated earlier.', 'Recent.']);
    });

    test('run(run).delete() deletes a past run with its entries', () async {
      // Arrange
      final file = DatabaseFile();
      final pastRunId = await pastRun(file: file, messages: ['Past 1.', 'Past 2.']);
      await startLog(database: file.open());
      Logan.info(message: 'Current.');

      // Act
      final deleted = Logan.logs.run(pastRunId).delete();

      // Assert
      expect(deleted, 2);
      expect(Logan.logs.runSummary(pastRunId).value, isNull);
      expect(messagesOf(Logan.logs.all.value), ['Current.']);
    });

    test('run(run).delete() of the current run empties it and keeps it', () async {
      // Arrange
      await startLog();
      Logan.info(message: 'Current.');

      // Act
      final deleted = Logan.logs.run(Logan.run!.id).delete();

      // Assert
      expect(deleted, 1);
      expect(Logan.logs.runSummary(Logan.run!.id).value!.entryCount, 0);
      Logan.info(message: 'Written after.');
      expect(messagesOf(Logan.logs.currentRun.value), ['Written after.']);
    });

    test('run(run).delete() of an unknown run deletes nothing', () async {
      // Arrange
      await startLog();
      Logan.info(message: 'Kept.');

      // Act
      final deleted = Logan.logs.run(const RunId('missing')).delete();

      // Assert
      expect(deleted, 0);
      expect(Logan.logs.count.value, 1);
    });
  });
}
