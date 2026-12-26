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

  group('before initialize', () {
    final reads = <String, Object? Function()>{
      'key': () => Logan.logs.key(const LogId(1)).value,
      'all': () => Logan.logs.all.value,
      'latest': () => Logan.logs.latest(1).value,
      'between': () => Logan.logs.between(start: DateTime.utc(2026), end: DateTime.utc(2027)).value,
      'before': () => Logan.logs.before(DateTime.utc(2026)).value,
      'run': () => Logan.logs.run(const RunId('any')).value,
      'currentRun': () => Logan.logs.currentRun.value,
      'severity': () => Logan.logs.severity(LogSeverity.info).value,
      'atLeast': () => Logan.logs.atLeast(LogSeverity.info).value,
      'tag': () => Logan.logs.tag(LogTag.route).value,
      'route': () => Logan.logs.route('/').value,
      'search': () => Logan.logs.search('a').value,
      'errors': () => Logan.logs.errors.value,
      'where': () => Logan.logs.where(const LogQuery()).value,
      'count': () => Logan.logs.count.value,
      'exists': () => Logan.logs.isExisting.value,
      'page': () => Logan.logs.page(const LogPageRequest()).value,
      'tail': () => Logan.logs.tail(),
      'runSummaries': () => Logan.logs.runSummaries.value,
      'runSummary': () => Logan.logs.runSummary(const RunId('any')).value,
      'statistics': () => Logan.logs.statistics.value,
      'toJson': () => Logan.logs.toJson(),
      'writeFile': () => Logan.logs.writeFile(),
      'all.delete': () => Logan.logs.all.delete(),
      'before.delete': () => Logan.logs.before(DateTime.utc(2026)).delete(),
      'run.delete': () => Logan.logs.run(const RunId('any')).delete(),
    };
    for (final MapEntry(key: name, value: read) in reads.entries) {
      test('$name throws a notInitialized LogException', () {
        // Arrange
        final logs = Logan.logs;

        // Act
        Object? call() => read();

        // Assert
        expect(logs, isA<LogBook>());
        expect(call, throwsLogException(LogErrorCode.notInitialized));
      });
    }

    test('watch adds a notInitialized LogException, then ends', () async {
      // Arrange
      final read = Logan.logs.all;

      // Act
      final stream = read.stream;

      // Assert
      await expectLater(stream, failsThenEnds(LogErrorCode.notInitialized));
    });
  });

  group('on an empty database', () {
    test('every read gives nothing', () async {
      // Arrange
      await startLog();

      // Act
      final all = Logan.logs.all.value;

      // Assert
      expect(all, isEmpty);
      expect(Logan.logs.latest(10).value, isEmpty);
      expect(Logan.logs.currentRun.value, isEmpty);
      expect(Logan.logs.search('anything').value, isEmpty);
      expect(Logan.logs.errors.value, isEmpty);
      expect(Logan.logs.key(const LogId(1)).value, isNull);
      expect(Logan.logs.count.value, 0);
      expect(Logan.logs.isExisting.value, isFalse);
      expect(Logan.logs.page(const LogPageRequest()).value.entries, isEmpty);
      expect(Logan.logs.page(const LogPageRequest()).value.isMoreAvailable, isFalse);
      expect(Logan.logs.statistics.value.total, 0);
      expect(Logan.logs.runSummaries.value.single.entryCount, 0);
    });
  });

  test('byId gives the entry of an id, and null for an id no entry has', () async {
    // Arrange
    await startLog();
    Logan.info(message: 'First.');
    Logan.warning(message: 'Second.');
    final second = Logan.logs.latest(1).value.single;

    // Act
    final read = Logan.logs.key(second.id).value;

    // Assert
    expect(read!.message, 'Second.');
    expect(read.severity, LogSeverity.warning);
    expect(read.runId, Logan.run!.id);
    expect(Logan.logs.key(LogId(second.id.value + 1)).value, isNull);
  });

  test('all gives every entry, the newest first', () async {
    // Arrange
    await startLog();
    for (var index = 0; index < 5; index++) {
      Logan.info(message: 'Entry $index.');
    }

    // Act
    final all = Logan.logs.all.value;

    // Assert
    expect(messagesOf(all), ['Entry 4.', 'Entry 3.', 'Entry 2.', 'Entry 1.', 'Entry 0.']);
  });

  test('all keeps the order of writing when the clock went back', () async {
    // Arrange
    await startLog();
    writeAt(time: DateTime.utc(2026, 11, 29, 10), message: 'Written first.');
    writeAt(time: DateTime.utc(2026, 11, 29, 9), message: 'Written after the clock went back.');

    // Act
    final all = Logan.logs.all.value;

    // Assert
    expect(messagesOf(all), ['Written after the clock went back.', 'Written first.']);
  });

  test('latest gives the count written last, and every entry when fewer are '
      'kept', () async {
    // Arrange
    await startLog();
    for (var index = 0; index < 5; index++) {
      Logan.info(message: 'Entry $index.');
    }

    // Act
    final latest = Logan.logs.latest(2).value;

    // Assert
    expect(messagesOf(latest), ['Entry 4.', 'Entry 3.']);
    expect(Logan.logs.latest(0).value, isEmpty);
    expect(Logan.logs.latest(50).value, hasLength(5));
  });

  test('latest refuses a negative count with an invalidQuery '
      'LogException', () async {
    // Arrange
    await startLog();

    // Act
    List<LogEntry> read() => Logan.logs.latest(-1).value;

    // Assert
    expect(read, throwsLogException(LogErrorCode.invalidQuery));
  });

  group('between', () {
    final start = DateTime.utc(2026, 11, 29, 10);
    final end = DateTime.utc(2026, 11, 29, 11);

    setUp(() async {
      await startLog();
      writeAt(time: start.subtract(const Duration(microseconds: 1)), message: 'Just before.');
      writeAt(time: start, message: 'At the start.');
      writeAt(time: start.add(const Duration(minutes: 30)), message: 'In the middle.');
      writeAt(time: end.subtract(const Duration(microseconds: 1)), message: 'Just before end.');
      writeAt(time: end, message: 'At the end.');
    });

    test('keeps the start and leaves the end out', () {
      // Arrange
      final logs = Logan.logs;

      // Act
      final entries = logs.between(start: start, end: end).value;

      // Assert
      expect(messagesOf(entries), ['Just before end.', 'In the middle.', 'At the start.']);
    });

    test('two ranges that meet never give an entry twice', () {
      // Arrange
      final middle = start.add(const Duration(minutes: 30));

      // Act
      final first = Logan.logs.between(start: start, end: middle).value;
      final second = Logan.logs.between(start: middle, end: end).value;

      // Assert
      expect(messagesOf(first), ['At the start.']);
      expect(messagesOf(second), ['Just before end.', 'In the middle.']);
    });

    test('a local time names the same instant as its UTC time', () {
      // Arrange
      final localStart = start.toLocal();
      final localEnd = end.toLocal();

      // Act
      final local = Logan.logs.between(start: localStart, end: localEnd).value;

      // Assert
      expect(messagesOf(local), messagesOf(Logan.logs.between(start: start, end: end).value));
      expect(local.first.time.isUtc, isTrue);
    });

    test('an end equal to the start gives nothing', () {
      // Arrange
      final logs = Logan.logs;

      // Act
      final entries = logs.between(start: start, end: start).value;

      // Assert
      expect(entries, isEmpty);
    });

    test('an end before the start is refused with an invalidQuery '
        'LogException', () {
      // Arrange
      final logs = Logan.logs;

      // Act
      List<LogEntry> read() => logs.between(start: end, end: start).value;

      // Assert
      expect(read, throwsLogException(LogErrorCode.invalidQuery));
    });
  });

  test('ofRun gives the entries of one run, and nothing for an unknown '
      'run', () async {
    // Arrange
    final file = DatabaseFile();
    await startLog(database: file.open());
    final firstRunId = Logan.run!.id;
    Logan.info(message: 'In the first run.');
    await Logan.dispose();
    await startLog(database: file.open());
    Logan.info(message: 'In the second run.');

    // Act
    final first = Logan.logs.run(firstRunId).value;

    // Assert
    expect(messagesOf(first), ['In the first run.']);
    expect(messagesOf(Logan.logs.currentRun.value), ['In the second run.']);
    expect(Logan.logs.run(const RunId('missing')).value, isEmpty);
    expect(Logan.logs.all.value, hasLength(2));
  });

  test('ofSeverity gives one severity and atLeast gives it and the more '
      'serious ones', () async {
    // Arrange
    await startLog();
    for (final severity in LogSeverity.values) {
      Logan.log(severity: severity, message: severity.name);
    }

    // Act
    final warnings = Logan.logs.severity(LogSeverity.warning).value;
    final atLeastWarning = Logan.logs.atLeast(LogSeverity.warning).value;

    // Assert
    expect(messagesOf(warnings), ['warning']);
    expect(messagesOf(atLeastWarning), ['fatal', 'error', 'warning']);
  });

  test('tagged gives the entries of a tag, never the untagged ones', () async {
    // Arrange
    await startLog();
    Logan.info(message: 'Paid.', tag: const LogTag('payment'));
    Logan.info(message: 'Synced.', tag: const LogTag('sync'));
    Logan.info(message: 'Untagged.');

    // Act
    final payments = Logan.logs.tag(const LogTag('payment')).value;

    // Assert
    expect(messagesOf(payments), ['Paid.']);
    expect(Logan.logs.tag(const LogTag('unknown')).value, isEmpty);
  });

  test('onRoute gives the entries written on a screen', () async {
    // Arrange
    await startLog();
    Logan.info(message: 'Before any screen.');
    Logan.setRoute('/cart');
    Logan.info(message: 'On the cart.');
    Logan.setRoute('/settings');
    Logan.info(message: 'On the settings.');
    Logan.setRoute('/cart');
    Logan.info(message: 'Back on the cart.');

    // Act
    final cart = Logan.logs.route('/cart').value;

    // Assert
    expect(messagesOf(cart), ['Back on the cart.', 'On the cart.']);
    expect(Logan.logs.route("/cart' OR '1'='1").value, isEmpty);
  });

  group('search', () {
    setUp(() async {
      await startLog();
      for (final message in const [
        '100% done',
        '100 done',
        'a_b',
        'axb',
        r'back\slash',
        'Payment REFUSED',
        'Été à Paris',
        'été à Lyon',
        '💳 card read',
        "It's O'Brien",
      ]) {
        Logan.info(message: message);
      }
    });

    test('ignores the case of ASCII letters', () {
      // Arrange
      const text = 'refused';

      // Act
      final found = Logan.logs.search(text).value;

      // Assert
      expect(messagesOf(found), ['Payment REFUSED']);
    });

    test('ignores the case of letters outside ASCII', () {
      // Arrange
      const text = 'ÉTÉ';

      // Act
      final found = Logan.logs.search(text).value;

      // Assert
      expect(messagesOf(found), ['été à Lyon', 'Été à Paris']);
    });

    test('reads % as a percent sign, not a wildcard', () {
      // Arrange
      const text = '%';

      // Act
      final found = Logan.logs.search(text).value;

      // Assert
      expect(messagesOf(found), ['100% done']);
    });

    test('reads _ as an underscore, not a wildcard', () {
      // Arrange
      const text = 'a_b';

      // Act
      final found = Logan.logs.search(text).value;

      // Assert
      expect(messagesOf(found), ['a_b']);
    });

    test('reads a backslash and a quote as written', () {
      // Arrange
      const texts = [r'\', "O'B"];

      // Act
      final found = texts.map((text) => messagesOf(Logan.logs.search(text).value)).toList();

      // Assert
      expect(found, [
        [r'back\slash'],
        ["It's O'Brien"],
      ]);
    });

    test('finds an emoji', () {
      // Arrange
      const text = '💳';

      // Act
      final found = Logan.logs.search(text).value;

      // Assert
      expect(messagesOf(found), ['💳 card read']);
    });

    test('an empty text finds every entry', () {
      // Arrange
      const text = '';

      // Act
      final found = Logan.logs.search(text).value;

      // Assert
      expect(found, hasLength(10));
    });
  });

  test('errors gives the entries that carry an error', () async {
    // Arrange
    await startLog();
    Logan.error(message: 'Without an error.');
    Logan.warning(message: 'With an error.', error: const FormatException('bad'));

    // Act
    final errors = Logan.logs.errors.value;

    // Assert
    expect(messagesOf(errors), ['With an error.']);
    expect(messagesOf(Logan.logs.where(const LogQuery(isFailed: false)).value), ['Without an error.']);
  });

  test('where combines every filter of its query', () async {
    // Arrange
    await startLog();
    const payment = LogTag('payment');
    Logan.setRoute('/cart');
    withClock(Clock.fixed(DateTime.utc(2000)), () => Logan.error(message: 'Payment refused long ago.', tag: payment));
    Logan.error(message: 'Payment refused.', tag: payment, error: const FormatException('card'));
    Logan.warning(message: 'Payment refused, retried.', tag: payment);
    Logan.error(message: 'Sync refused.', tag: const LogTag('sync'));
    Logan.setRoute('/home');
    Logan.error(message: 'Payment refused at home.', tag: payment);

    // Act
    final found = Logan.logs
        .where(
          LogQuery(
            runs: {Logan.run!.id},
            from: DateTime.utc(2001),
            minSeverity: LogSeverity.warning,
            severities: const {LogSeverity.error, LogSeverity.warning},
            tags: const {payment},
            route: '/cart',
            text: 'REFUSED',
            order: LogOrder.oldestFirst,
          ),
        )
        .value;

    // Assert
    expect(messagesOf(found), ['Payment refused.', 'Payment refused, retried.']);
  });

  test('where gives no entry for an empty set of runs, severities or '
      'tags', () async {
    // Arrange
    await startLog();
    Logan.info(message: 'Any.', tag: const LogTag('any'));

    // Act
    final found = [
      Logan.logs.where(const LogQuery(runs: {})).value,
      Logan.logs.where(const LogQuery(severities: {})).value,
      Logan.logs.where(const LogQuery(tags: {})).value,
    ];

    // Assert
    expect(found, everyElement(isEmpty));
  });

  test('where skips its offset and stops at its limit', () async {
    // Arrange
    await startLog();
    for (var index = 0; index < 10; index++) {
      Logan.info(message: 'Entry $index.');
    }

    // Act
    final found = Logan.logs.where(const LogQuery(order: LogOrder.oldestFirst, offset: 3, limit: 2)).value;

    // Assert
    expect(messagesOf(found), ['Entry 3.', 'Entry 4.']);
  });

  test('where refuses a negative limit or offset with an invalidQuery '
      'LogException', () async {
    // Arrange
    await startLog();

    // Act
    List<LogEntry> negativeLimit() => Logan.logs.where(const LogQuery(limit: -1)).value;
    List<LogEntry> negativeOffset() => Logan.logs.where(const LogQuery(offset: -1)).value;

    // Assert
    expect(negativeLimit, throwsLogException(LogErrorCode.invalidQuery));
    expect(negativeOffset, throwsLogException(LogErrorCode.invalidQuery));
  });

  test('count and exists read the filters and not the limit', () async {
    // Arrange
    await startLog();
    for (var index = 0; index < 4; index++) {
      Logan.info(message: 'Entry $index.');
    }
    Logan.error(message: 'Failed.');

    // Act
    final count = Logan.logs.where(const LogQuery(limit: 1)).count.value;

    // Assert
    expect(count, 5);
    expect(Logan.logs.where(const LogQuery(minSeverity: LogSeverity.error)).count.value, 1);
    expect(Logan.logs.where(const LogQuery(text: 'failed')).isExisting.value, isTrue);
    expect(Logan.logs.where(const LogQuery(text: 'missing')).isExisting.value, isFalse);
    expect(Logan.logs.where(const LogQuery(route: '/none')).count.value, 0);
  });

  test('a read of the entries written before initialize finds them once the '
      'run started', () async {
    // Arrange
    Logan.info(message: 'Before initialize.');

    // Act
    await startLog();

    // Assert
    expect(messagesOf(Logan.logs.currentRun.value), ['Before initialize.']);
  });

  test('a search finds a word written after a NUL character', () async {
    // Arrange
    await startLog();
    Logan.info(message: 'header\u0000password=hunter2');

    // Act
    final found = Logan.logs.search('hunter2').value;

    // Assert
    expect(messagesOf(found), ['header\u0000password=hunter2']);
  });
}
