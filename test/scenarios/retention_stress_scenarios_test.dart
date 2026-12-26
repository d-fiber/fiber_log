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

import 'package:clock/clock.dart';
import 'package:fiber_log/fiber_log.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/scenario_log.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(Logan.dispose);

  Future<DatabaseFile> oldEntries(int count) async {
    final file = DatabaseFile();
    await startLog(database: file.open()..execute('PRAGMA journal_mode = WAL'));
    for (var index = 0; index < count; index++) {
      if (index % 100 == 0) {
        Logan.setRoute('/screen/$index');
      }
      Logan.info(message: 'Old $index.');
    }
    await Logan.dispose();
    final old = DateTime.now().toUtc().subtract(const Duration(days: 30)).microsecondsSinceEpoch;
    file
      ..execute('UPDATE logan_entries SET time = $old')
      ..execute('UPDATE logan_runs SET started_at = $old, ended_at = $old');
    return file;
  }

  test('two hundred thousand old entries are pruned in the background while '
      'the app writes, reads and watches', () async {
    // Arrange
    final file = await oldEntries(200000);
    final stopwatch = Stopwatch()..start();
    await startLog(database: file.open());
    final launch = stopwatch.elapsed;
    final lists = <List<LogEntry>>[];
    final subscription = Logan.logs.where(LogQuery(runs: [Logan.run!.id])).stream.listen(lists.add);

    // Act
    final counts = <int>[];
    for (var turn = 0; turn < 20; turn++) {
      Logan.info(message: 'Written while pruning $turn.');
      counts.add(Logan.logs.count.value);
      await Future<void>.delayed(Duration.zero);
    }
    await Logan.pruned;
    stopwatch.stop();
    await settle();

    // Assert
    printOnFailure(
      'Launch: ${launch.inMilliseconds} ms, '
      'pruned: ${stopwatch.elapsedMilliseconds} ms',
    );
    expect(launch, lessThan(const Duration(seconds: 2)));
    expect(stopwatch.elapsed, lessThan(const Duration(seconds: 30)));
    expect(counts.first, greaterThan(counts.last));
    expect(Logan.logs.count.value, 20);
    expect(Logan.logs.runSummaries.value, hasLength(1));
    expect(lists.last, hasLength(20));
    await subscription.cancel();
  }, timeout: const Timeout(Duration(minutes: 2)));

  test('a keepFor of one microsecond deletes every past entry and keeps the '
      'current run', () async {
    // Arrange
    final file = DatabaseFile();
    await startLog(database: file.open());
    Logan.info(message: 'Past.');
    await Logan.dispose();

    // Act
    await startLog(database: file.open(), keepFor: const Duration(microseconds: 1));
    Logan.info(message: 'Current.');
    await Logan.pruned;

    // Assert
    expect(messagesOf(Logan.logs.all.value), ['Current.']);
    expect(Logan.logs.runSummaries.value.single.run.id, Logan.run!.id);
  });

  test('a clock gone back a year before the launch deletes nothing of the '
      'entries it sees as future', () async {
    // Arrange
    final file = DatabaseFile();
    await startLog(database: file.open());
    Logan.info(message: 'Written now.');
    await Logan.dispose();

    // Act
    await withClock(Clock.fixed(DateTime.now().toUtc().subtract(const Duration(days: 365))), () async {
      await startLog(database: file.open());
      await Logan.pruned;
    });

    // Assert
    expect(messagesOf(Logan.logs.all.value), ['Written now.']);
  });

  test('before(cutoff).delete() while the background pruning runs leaves a consistent '
      'database', () async {
    // Arrange
    final file = await oldEntries(5000);
    await startLog(database: file.open());

    // Act
    final cleared = Logan.logs.before(DateTime.now().toUtc()).delete();
    await Logan.pruned;

    // Assert
    expect(cleared, greaterThanOrEqualTo(0));
    expect(Logan.logs.count.value, 0);
    expect(Logan.logs.runSummaries.value, hasLength(1));
  });
}
