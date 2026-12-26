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
import 'dart:io';
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:fiber_log/fiber_log.dart';
import 'package:fiber_log/src/session/current_session.dart';
import 'package:fiber_log/src/share/write_log_file_web.dart' as web;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/scenario_log.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(Logan.dispose);

  test('a search out of ASCII matching more entries than SQLite takes '
      'parameters counts, reads and tallies them all', () async {
    // Arrange
    await startLog();
    for (var index = 0; index < 33000; index++) {
      Logan.info(message: 'Café $index');
    }

    // Act
    final selection = Logan.logs.search('é');

    // Assert
    expect(selection.count.value, 33000);
    expect(selection.value, hasLength(33000));
    expect(selection.statistics.value.total, 33000);
  });

  group('pagination', () {
    test('pages read while another task writes between them give every '
        'entry of the start once', () async {
      // Arrange
      await startLog();
      for (var index = 0; index < 500; index++) {
        Logan.info(message: 'Before $index.');
      }
      final before = Logan.logs.all.value.map((entry) => entry.id).toSet();
      var isWriting = true;
      final writer = () async {
        var index = 0;
        while (isWriting) {
          Logan.info(message: 'While paging ${index++}.');
          await Future<void>.delayed(Duration.zero);
        }
      }();

      // Act
      final seen = <LogId>[];
      LogPageRequest? request = const LogPageRequest(size: 7);
      var isFirst = true;
      while (request != null) {
        final page = Logan.logs.page(request).value;
        seen.addAll(page.entries.map((entry) => entry.id).where((id) => !isFirst || before.contains(id)));
        isFirst = false;
        request = page.next;
        await Future<void>.delayed(Duration.zero);
      }
      isWriting = false;
      await writer;

      // Assert
      expect(seen.toSet(), before);
      expect(seen, hasLength(before.length));
    });

    test('a cursor past every entry gives the first page in newestFirst and '
        'nothing in oldestFirst', () async {
      // Arrange
      await startLog();
      for (var index = 0; index < 5; index++) {
        Logan.info(message: 'Entry $index.');
      }
      const far = LogCursor(LogId(1 << 40));

      // Act
      final newest = Logan.logs.page(const LogPageRequest(after: far)).value;
      final oldest = Logan.logs
          .page(
            const LogPageRequest(
              query: LogQuery(order: LogOrder.oldestFirst),
              after: far,
            ),
          )
          .value;

      // Assert
      expect(newest.entries, hasLength(5));
      expect(oldest.entries, isEmpty);
      expect(oldest.isMoreAvailable, isFalse);
    });

    test('a cursor of a negative or deleted id reads from where that id '
        'would be', () async {
      // Arrange
      await startLog();
      for (var index = 0; index < 5; index++) {
        Logan.info(message: 'Entry $index.');
      }

      // Act
      final negative = Logan.logs.page(const LogPageRequest(after: LogCursor(LogId(-5)))).value;
      final fromStart = Logan.logs
          .page(
            const LogPageRequest(
              query: LogQuery(order: LogOrder.oldestFirst),
              after: LogCursor(LogId(-5)),
            ),
          )
          .value;

      // Assert
      expect(negative.entries, isEmpty);
      expect(fromStart.entries, hasLength(5));
    });

    test('a page of the largest size reads every entry in one page', () async {
      // Arrange
      await startLog();
      for (var index = 0; index < 20; index++) {
        Logan.info(message: 'Entry $index.');
      }

      // Act
      final page = Logan.logs.page(const LogPageRequest(size: 1 << 30)).value;

      // Assert
      expect(page.entries, hasLength(20));
      expect(page.isMoreAvailable, isFalse);
    });

    test('the entries of a page cannot be changed by the app', () async {
      // Arrange
      await startLog();
      Logan.info(message: 'Kept.');
      final page = Logan.logs.page(const LogPageRequest()).value;

      // Act
      void change() => page.entries.clear();

      // Assert
      expect(change, throwsUnsupportedError);
    });
  });

  group('between', () {
    for (final change in [
      DateTime.utc(2026, 3, 29, 1),
      DateTime.utc(2026, 10, 25, 1),
      DateTime.utc(2026, 3, 8, 7),
      DateTime.utc(2026, 11, 1, 6),
    ]) {
      test('around the change of time of $change, local and UTC bounds give '
          'the same entries', () async {
        // Arrange
        await startLog();
        for (var minutes = -90; minutes <= 90; minutes += 15) {
          writeAt(
            time: change.add(Duration(minutes: minutes)),
            message: 'At $minutes.',
          );
        }
        final start = change.subtract(const Duration(hours: 1));
        final end = change.add(const Duration(hours: 1));

        // Act
        final local = Logan.logs.between(start: start.toLocal(), end: end.toLocal()).value;

        // Assert
        final utc = Logan.logs.between(start: start, end: end).value;
        expect(messagesOf(local), messagesOf(utc));
        expect(local, hasLength(8));
      });
    }

    test('a range of one microsecond holds the entry at its start', () async {
      // Arrange
      await startLog();
      final time = DateTime.utc(2026, 11, 29, 10, 0, 0, 0, 1);
      writeAt(time: time, message: 'At the microsecond.');

      // Act
      final entries = Logan.logs.between(start: time, end: time.add(const Duration(microseconds: 1))).value;

      // Assert
      expect(messagesOf(entries), ['At the microsecond.']);
    });

    test('dates before 1970 and far in the future are read', () async {
      // Arrange
      await startLog();
      writeAt(time: DateTime.utc(1960), message: 'Before the epoch.');
      writeAt(time: DateTime.utc(2200), message: 'Far ahead.');

      // Act
      final entries = Logan.logs.between(start: DateTime.utc(1900), end: DateTime.utc(2300)).value;

      // Assert
      expect(messagesOf(entries), ['Far ahead.', 'Before the epoch.']);
      expect(entries.last.time, DateTime.utc(1960));
    });
  });

  group('streams', () {
    test('a watch gives one list per turn of the event loop that wrote', () async {
      // Arrange
      await startLog();
      final lists = <List<LogEntry>>[];
      final subscription = Logan.logs.all.stream.listen(lists.add);
      await settle();

      // Act
      for (var turn = 0; turn < 5; turn++) {
        for (var index = 0; index < 10; index++) {
          Logan.info(message: 'Turn $turn entry $index.');
        }
        await settle();
      }

      // Assert
      expect(lists.map((list) => list.length), [0, 10, 20, 30, 40, 50]);
      await subscription.cancel();
    });

    test('a subscription cancelled by another listener during an emission '
        'gets nothing more', () async {
      // Arrange
      await startLog();
      final second = <LogEntry>[];
      late StreamSubscription<LogEntry> secondSubscription;
      final firstSubscription = Logan.logs.tail().listen((_) => unawaited(secondSubscription.cancel()));
      secondSubscription = Logan.logs.tail().listen(second.add);
      await settle();

      // Act
      Logan.info(message: 'First.');
      await settle();
      Logan.info(message: 'Second.');
      await settle();

      // Assert
      expect(messagesOf(second), anyOf(isEmpty, ['First.']));
      await firstSubscription.cancel();
    });

    test('a subscription cancelled in its own listener gets nothing more', () async {
      // Arrange
      await startLog();
      final entries = <LogEntry>[];
      late StreamSubscription<LogEntry> subscription;
      subscription = Logan.logs.tail().listen((entry) {
        entries.add(entry);
        unawaited(subscription.cancel());
      });
      await settle();

      // Act
      Logan.info(message: 'First.');
      Logan.info(message: 'Second.');
      await settle();
      Logan.info(message: 'Third.');
      await settle();

      // Assert
      expect(messagesOf(entries), ['First.']);
    });

    test('two hundred watches each get the new list and leave nothing '
        'behind once cancelled', () async {
      // Arrange
      await startLog();
      final counts = List.filled(200, 0);
      final subscriptions = [
        for (var index = 0; index < 200; index++)
          Logan.logs.where(const LogQuery(limit: 1)).stream.listen((_) => counts[index]++),
      ];
      await settle();

      // Act
      Logan.info(message: 'Shared.');
      await settle();
      for (final subscription in subscriptions) {
        await subscription.cancel();
      }
      Logan.info(message: 'After the cancels.');
      await settle();

      // Assert
      expect(counts, everyElement(2));
      expect(Logan.logs.count.value, 2);
      expect(requireCurrentSession().store.feed.listenerCount, 0);
    });

    test('a paused watch keeps its lists and gives them on resume', () async {
      // Arrange
      await startLog();
      final lists = <List<LogEntry>>[];
      final subscription = Logan.logs.all.stream.listen(lists.add);
      await settle();
      subscription.pause();

      // Act
      Logan.info(message: 'While paused.');
      await settle();
      final whilePaused = lists.length;
      subscription.resume();
      await settle();

      // Assert
      expect(whilePaused, 1);
      expect(lists, hasLength(2));
      await subscription.cancel();
    });

    test('a watch of a filter written to a thousand times elsewhere stays '
        'quiet', () async {
      // Arrange
      await startLog();
      final lists = <List<LogEntry>>[];
      final subscription = Logan.logs.where(const LogQuery(tags: {LogTag('rare')})).stream.listen(lists.add);
      await settle();

      // Act
      for (var turn = 0; turn < 100; turn++) {
        for (var index = 0; index < 10; index++) {
          Logan.info(message: 'Elsewhere.');
        }
        await settle();
      }

      // Assert
      expect(lists, [isEmpty]);
      await subscription.cancel();
    });

    test('a tail of a run started later gets nothing of it, and a new tail '
        'does', () async {
      // Arrange
      await startLog();
      final old = <LogEntry>[];
      Logan.logs.tail().listen(old.add);
      await Logan.dispose();
      await startLog();
      final fresh = <LogEntry>[];
      final subscription = Logan.logs.tail().listen(fresh.add);
      await settle();

      // Act
      Logan.info(message: 'New run.');
      await settle();

      // Assert
      expect(old, isEmpty);
      expect(messagesOf(fresh), ['New run.']);
      await subscription.cancel();
    });

    test('a tail follows the entries written after a run(run).delete() of the current '
        'run', () async {
      // Arrange
      await startLog();
      Logan.info(message: 'Before.');
      final entries = <LogEntry>[];
      final subscription = Logan.logs.tail().listen(entries.add);
      await settle();

      // Act
      Logan.logs.run(Logan.run!.id).delete();
      Logan.info(message: 'After.');
      await settle();

      // Assert
      expect(messagesOf(entries), ['After.']);
      await subscription.cancel();
    });
  });

  test('the last result of every stream equals a fresh get after each of two '
      'hundred random turns of writes and deletions', () async {
    // Arrange
    final random = Random(3);
    final file = DatabaseFile();
    await startLog(database: file.open());
    final pastRunId = Logan.run!.id;
    Logan.error(message: 'Past.');
    await Logan.dispose();
    await startLog(database: file.open());
    final reads = <LogObservable<Object?>>[
      Logan.logs.all,
      Logan.logs.latest(5),
      Logan.logs.atLeast(LogSeverity.error),
      Logan.logs.atLeast(LogSeverity.error).count,
      Logan.logs.tag(const LogTag('a')).isExisting,
      Logan.logs.statistics,
      Logan.logs.runSummaries,
      Logan.logs.runSummary(pastRunId),
      Logan.logs.key(const LogId(3)),
      Logan.logs.page(const LogPageRequest(size: 3)),
    ];
    final last = List<Object?>.filled(reads.length, null);
    final subscriptions = [
      for (var index = 0; index < reads.length; index++) reads[index].stream.listen((value) => last[index] = value),
    ];

    // Act
    final mismatches = <String>[];
    for (var turn = 0; turn < 200; turn++) {
      switch (random.nextInt(10)) {
        case 0:
          Logan.logs.all.delete();
        case 1:
          Logan.logs.run(Logan.run!.id).delete();
        case 2:
          Logan.logs.run(pastRunId).delete();
        default:
          for (var index = random.nextInt(5); index >= 0; index--) {
            Logan.log(
              severity: LogSeverity.values[random.nextInt(LogSeverity.values.length)],
              message: 'Turn $turn.',
              tag: random.nextBool() ? const LogTag('a') : null,
            );
          }
      }
      await settle();
      for (var index = 0; index < reads.length; index++) {
        if (_fingerprint(last[index]) != _fingerprint(reads[index].value)) {
          mismatches.add('turn $turn read $index');
        }
      }
    }

    // Assert
    expect(mismatches, isEmpty);
    for (final subscription in subscriptions) {
      await subscription.cancel();
    }
  });

  group('search', () {
    setUp(() async {
      await startLog();
      for (final message in const [
        'İstanbul',
        'istanbul',
        'Straße',
        'café',
        'café',
        'ΣΊΣΥΦΟΣ',
        '日本語のログ',
        'tab\there',
      ]) {
        Logan.info(message: message);
      }
    });

    final cases = <String, List<String>>{
      'ΣΊΣΥΦΟΣ': ['ΣΊΣΥΦΟΣ'],
      'σίσυφοσ': ['ΣΊΣΥΦΟΣ'],
      '日本': ['日本語のログ'],
      'café': ['café'],
      'cafe': ['café'],
      'STRASSE': [],
      'straße': ['Straße'],
      '\t': ['tab\there'],
      'stanbul': ['istanbul', 'İstanbul'],
    };
    for (final MapEntry(key: text, value: expected) in cases.entries) {
      test('the text "$text" finds $expected', () {
        // Arrange
        final logs = Logan.logs;

        // Act
        final found = logs.search(text).value;

        // Assert
        expect(messagesOf(found), expected);
      });
    }
  });

  group('deletion', () {
    test('before(cutoff).delete() of a date far ahead keeps the current run and all its '
        'entries', () async {
      // Arrange
      await startLog();
      Logan.info(message: 'Current.');

      // Act
      final deleted = Logan.logs.before(DateTime.utc(3000)).delete();

      // Assert
      expect(deleted, 0);
      expect(messagesOf(Logan.logs.currentRun.value), ['Current.']);
    });

    test('after a clear, the next entry is written in the same context and '
        'keeps its screen', () async {
      // Arrange
      await startLog();
      Logan.setRoute('/kept');
      Logan.info(message: 'Before the clear.');

      // Act
      Logan.logs.all.delete();
      Logan.info(message: 'After the clear.');

      // Assert
      final entry = Logan.logs.latest(1).value.single;
      expect(entry.message, 'After the clear.');
      expect(entry.context.route, '/kept');
    });

    test('two clears in a row delete nothing the second time', () async {
      // Arrange
      await startLog();
      Logan.info(message: 'Once.');
      Logan.logs.all.delete();

      // Act
      final deleted = Logan.logs.all.delete();

      // Assert
      expect(deleted, 0);
    });

    test('a clear inside a transaction of another module is part of it', () async {
      // Arrange
      final file = DatabaseFile();
      final connection = file.open();
      await startLog(database: connection);
      Logan.info(message: 'Rolled back.');
      connection.execute('BEGIN');

      // Act
      Logan.logs.all.delete();
      connection.execute('ROLLBACK');

      // Assert
      expect(messagesOf(Logan.logs.all.value), ['Rolled back.']);
    });
  });

  group('sharing', () {
    late Directory folder;

    setUp(() {
      folder = Directory.systemTemp.createTempSync('log_share');
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(_pathProvider, null);
      if (folder.existsSync()) {
        folder.deleteSync(recursive: true);
      }
    });

    test('a temporary folder that is a file throws an unavailable '
        'LogException', () async {
      // Arrange
      final notAFolder = File('${folder.path}/file')..writeAsStringSync('');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        _pathProvider,
        (_) async => notAFolder.path,
      );
      await startLog();

      // Act
      Future<String> write() => Logan.logs.writeFile();

      // Assert
      await expectLater(write, throwsLogException(LogErrorCode.unavailable));
    });

    test('a platform without a temporary folder throws an unavailable '
        'LogException', () async {
      // Arrange
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        _pathProvider,
        (_) async => throw PlatformException(code: 'none'),
      );
      await startLog();

      // Act
      Future<String> write() => Logan.logs.writeFile();

      // Assert
      await expectLater(write, throwsLogException(LogErrorCode.unavailable));
    });

    test('a browser throws a noFileSystem LogException', () {
      // Arrange
      const name = 'log-run.json';

      // Act
      Future<String> write() => web.writeLogFile(name: name, json: '{}');

      // Assert
      expect(write, throwsLogException(LogErrorCode.noFileSystem));
    });

    test('the JSON of two runs keeps each entry under its own run, in the '
        'order written, with the time read from the clock', () async {
      // Arrange
      final file = DatabaseFile();
      await startLog(database: file.open());
      final first = Logan.run!.id;
      Logan.info(message: 'First run.');
      await Logan.dispose();
      await startLog(database: file.open());
      Logan.info(message: 'Second run, one.');
      Logan.info(message: 'Second run, two.');

      // Act
      final json = withClock(Clock.fixed(DateTime.utc(2026, 11, 29, 12)), Logan.logs.toJson);

      // Assert
      expect(json, contains('"exportedAt": "2026-11-29T12:00:00.000Z"'));
      final secondIndex = json.indexOf('Second run, one.');
      expect(secondIndex, lessThan(json.indexOf('Second run, two.')));
      expect(json.indexOf('"id": "${first.value}"'), greaterThan(secondIndex));
    });
  });
}

const MethodChannel _pathProvider = MethodChannel('plugins.flutter.io/path_provider');

String _fingerprint(Object? value) => switch (value) {
  final LogEntry entry => '${entry.id.value}@${entry.time.microsecondsSinceEpoch}',
  final List<LogEntry> entries => entries.map(_fingerprint).join(','),
  final LogPage page => '${_fingerprint(page.entries)}|${page.nextCursor?.last.value}',
  final LogRunSummary summary => '${summary.run.id.value}:${summary.entryCount}:${summary.errorCount}',
  final List<LogRunSummary> runs => runs.map(_fingerprint).join(','),
  final LogStatistics statistics =>
    '${statistics.total}:${statistics.withError}:${statistics.bySeverity}:'
        '${statistics.byTag}:${statistics.byRun}',
  _ => '$value',
};
