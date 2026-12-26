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

import 'dart:convert';

import 'package:fiber_log/fiber_log.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/scenario_log.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(Logan.dispose);

  test('a hundred thousand entries are written in under 20 seconds', () async {
    // Arrange
    await startLog();
    final stopwatch = Stopwatch()..start();

    // Act
    for (var index = 0; index < 100000; index++) {
      Logan.info(message: 'Entry $index.', data: {'index': index});
    }
    stopwatch.stop();

    // Assert
    printOnFailure('100k writes: ${stopwatch.elapsedMilliseconds} ms');
    expect(stopwatch.elapsed, lessThan(const Duration(seconds: 20)));
    expect(currentEntries(), hasLength(100000));
  });

  test('a hundred thousand entries are read and turned into JSON in under '
      '20 seconds', () async {
    // Arrange
    await startLog();
    for (var index = 0; index < 100000; index++) {
      Logan.log(
        severity: LogSeverity.values[index % LogSeverity.values.length],
        message: 'Entry "$index",\nwith a quote and a newline.',
      );
    }
    final stopwatch = Stopwatch()..start();

    // Act
    final json = Logan.logs.toJson(LogQuery(runs: {Logan.run!.id}));
    stopwatch.stop();

    // Assert
    printOnFailure('100k toJson: ${stopwatch.elapsedMilliseconds} ms');
    expect(stopwatch.elapsed, lessThan(const Duration(seconds: 20)));
    final runs = (jsonDecode(json) as Map<String, Object?>)['runs']! as List<Object?>;
    final entries = (runs.single! as Map<String, Object?>)['entries']! as List<Object?>;
    expect(entries, hasLength(100000));
  }, timeout: const Timeout(Duration(minutes: 2)));

  test('a hundred thousand entries older than keepFor in many contexts do '
      'not slow the launch and are deleted in under 10 seconds', () async {
    // Arrange
    final file = DatabaseFile();
    await startLog(database: file.open()..execute('PRAGMA journal_mode = WAL'));
    for (var index = 0; index < 100000; index++) {
      if (index % 10 == 0) {
        Logan.setRoute('/screen/$index');
      }
      Logan.info(message: 'Entry $index.');
    }
    await Logan.dispose();
    final old = DateTime.now().toUtc().subtract(const Duration(days: 30)).microsecondsSinceEpoch;
    file
      ..execute('UPDATE logan_entries SET time = $old')
      ..execute('UPDATE logan_runs SET started_at = $old, ended_at = $old');
    final stopwatch = Stopwatch()..start();

    // Act
    await startLog(database: file.open());
    final launch = stopwatch.elapsed;
    await Logan.pruned;
    stopwatch.stop();

    // Assert
    printOnFailure(
      'Launch: ${launch.inMilliseconds} ms, '
      'pruning: ${stopwatch.elapsedMilliseconds} ms',
    );
    expect(launch, lessThan(const Duration(seconds: 1)));
    expect(stopwatch.elapsed, lessThan(const Duration(seconds: 10)));
    expect(Logan.logs.runSummaries.value, hasLength(1));
  }, timeout: const Timeout(Duration(minutes: 2)));

  group('on a hundred thousand entries', () {
    late Duration writing;

    setUp(() async {
      await startLog();
      final stopwatch = Stopwatch()..start();
      for (var index = 0; index < 100000; index++) {
        if (index % 100 == 0) {
          Logan.setRoute('/screen/${index % 1000}');
        }
        Logan.log(
          severity: LogSeverity.values[index % LogSeverity.values.length],
          message: 'Entry $index of the été.',
          tag: LogTag('tag${index % 10}'),
          error: index % 50 == 0 ? const FormatException('bad') : null,
        );
      }
      writing = stopwatch.elapsed;
    });

    test('the filtered reads, the counts and the search take under 5 seconds '
        'each', () {
      // Arrange
      final reads = <String, Object Function()>{
        'latest': () => Logan.logs.latest(100).value,
        'key': () => Logan.logs.key(const LogId(50000)).value!,
        'severity': () => Logan.logs.severity(LogSeverity.fatal).value,
        'tag': () => Logan.logs.where(const LogQuery(tags: {LogTag('tag3')}, limit: 100)).value,
        'route': () => Logan.logs.where(const LogQuery(route: '/screen/500', limit: 100)).value,
        'between': () => Logan.logs
            .where(
              LogQuery(
                from: DateTime.now().subtract(const Duration(hours: 1)),
                to: DateTime.now().add(const Duration(hours: 1)),
                limit: 100,
              ),
            )
            .value,
        'search ASCII': () => Logan.logs.where(const LogQuery(text: '9999')).count.value,
        'search outside ASCII': () => Logan.logs.where(const LogQuery(text: 'ÉTÉ')).count.value,
        'count': () => Logan.logs.count.value,
        'errors': () => Logan.logs.where(const LogQuery(isFailed: true)).count.value,
        'statistics': () => Logan.logs.statistics.value,
        'runSummaries': () => Logan.logs.runSummaries.value,
      };
      final timings = <String, Duration>{};

      // Act
      for (final MapEntry(key: name, value: read) in reads.entries) {
        final stopwatch = Stopwatch()..start();
        read();
        timings[name] = stopwatch.elapsed;
      }

      // Assert
      printOnFailure('100k writes: ${writing.inMilliseconds} ms');
      for (final MapEntry(key: name, value: time) in timings.entries) {
        printOnFailure('$name: ${time.inMilliseconds} ms');
        expect(time, lessThan(const Duration(seconds: 5)), reason: name);
      }
      expect(Logan.logs.where(const LogQuery(text: 'ÉTÉ')).count.value, 100000);
      expect(Logan.logs.statistics.value.total, 100000);
    });

    test('every page of a thousand entries is read in under 20 seconds', () {
      // Arrange
      final stopwatch = Stopwatch()..start();
      var read = 0;
      var pages = 0;
      LogPageRequest? request = const LogPageRequest(size: 1000);

      // Act
      while (request != null) {
        final page = Logan.logs.page(request).value;
        read += page.entries.length;
        pages++;
        request = page.next;
      }
      stopwatch.stop();

      // Assert
      printOnFailure('$pages pages: ${stopwatch.elapsedMilliseconds} ms');
      expect(read, 100000);
      expect(pages, 100);
      expect(stopwatch.elapsed, lessThan(const Duration(seconds: 20)));
    });

    test('a watch with a limit follows a burst of writes in under 5 seconds', () async {
      // Arrange
      final lists = <List<LogEntry>>[];
      final subscription = Logan.logs
          .where(const LogQuery(minSeverity: LogSeverity.error, limit: 50))
          .stream
          .listen(lists.add);
      await settle();
      final stopwatch = Stopwatch()..start();

      // Act
      for (var index = 0; index < 1000; index++) {
        Logan.error(message: 'Burst $index.');
      }
      await settle();
      stopwatch.stop();

      // Assert
      printOnFailure('watch burst: ${stopwatch.elapsedMilliseconds} ms');
      expect(lists, hasLength(2));
      expect(lists.last.first.message, 'Burst 999.');
      expect(stopwatch.elapsed, lessThan(const Duration(seconds: 5)));
      await subscription.cancel();
    });
  });
}
