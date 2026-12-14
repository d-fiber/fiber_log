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

  tearDown(Log.dispose);

  group('before initialize', () {
    final reads = <String, Object? Function()>{
      'byId': () => Log.logs.byId(const LogId(1)).value,
      'all': () => Log.logs.all.value,
      'latest': () => Log.logs.latest(1).value,
      'between': () => Log.logs.between(start: DateTime.utc(2026), end: DateTime.utc(2027)).value,
      'ofRun': () => Log.logs.ofRun(const RunId('any')).value,
      'ofCurrentRun': () => Log.logs.ofCurrentRun.value,
      'ofSeverity': () => Log.logs.ofSeverity(LogSeverity.info).value,
      'atLeast': () => Log.logs.atLeast(LogSeverity.info).value,
      'tagged': () => Log.logs.tagged(LogTag.route).value,
      'onRoute': () => Log.logs.onRoute('/').value,
      'search': () => Log.logs.search('a').value,
      'errors': () => Log.logs.errors.value,
      'where': () => Log.logs.where(const LogQuery()).value,
      'count': () => Log.logs.count.value,
      'exists': () => Log.logs.isExisting.value,
      'page': () => Log.logs.page(const LogPageRequest()).value,
      'tail': () => Log.logs.tail(),
      'runs': () => Log.logs.runs.value,
      'run': () => Log.logs.run(const RunId('any')).value,
      'statistics': () => Log.logs.statistics.value,
      'toJson': () => Log.logs.toJson(),
      'writeFile': () => Log.logs.writeFile(),
      'clear': () => Log.logs.clear(),
      'clearBefore': () => Log.logs.clearBefore(DateTime.utc(2026)),
      'clearRun': () => Log.logs.clearRun(const RunId('any')),
    };
    for (final MapEntry(key: name, value: read) in reads.entries) {
      test('$name throws a notInitialized LogException', () {
        // Arrange
        final logs = Log.logs;

        // Act
        Object? call() => read();

        // Assert
        expect(logs, isA<LogBook>());
        expect(call, throwsLogException(LogErrorCode.notInitialized));
      });
    }

    test('watch adds a notInitialized LogException, then ends', () async {
      // Arrange
      final read = Log.logs.all;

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
      final all = Log.logs.all.value;

      // Assert
      expect(all, isEmpty);
      expect(Log.logs.latest(10).value, isEmpty);
      expect(Log.logs.ofCurrentRun.value, isEmpty);
      expect(Log.logs.search('anything').value, isEmpty);
      expect(Log.logs.errors.value, isEmpty);
      expect(Log.logs.byId(const LogId(1)).value, isNull);
      expect(Log.logs.count.value, 0);
      expect(Log.logs.isExisting.value, isFalse);
      expect(Log.logs.page(const LogPageRequest()).value.entries, isEmpty);
      expect(Log.logs.page(const LogPageRequest()).value.isMoreAvailable, isFalse);
      expect(Log.logs.statistics.value.total, 0);
      expect(Log.logs.runs.value.single.entryCount, 0);
    });
  });

  test('byId gives the entry of an id, and null for an id no entry has', () async {
    // Arrange
    await startLog();
    Log.info(message: 'First.');
    Log.warning(message: 'Second.');
    final second = Log.logs.latest(1).value.single;

    // Act
    final read = Log.logs.byId(second.id).value;

    // Assert
    expect(read!.message, 'Second.');
    expect(read.severity, LogSeverity.warning);
    expect(read.runId, Log.run!.id);
    expect(Log.logs.byId(LogId(second.id.value + 1)).value, isNull);
  });

  test('all gives every entry, the newest first', () async {
    // Arrange
    await startLog();
    for (var index = 0; index < 5; index++) {
      Log.info(message: 'Entry $index.');
    }

    // Act
    final all = Log.logs.all.value;

    // Assert
    expect(messagesOf(all), ['Entry 4.', 'Entry 3.', 'Entry 2.', 'Entry 1.', 'Entry 0.']);
  });

  test('all keeps the order of writing when the clock went back', () async {
    // Arrange
    await startLog();
    writeAt(time: DateTime.utc(2026, 11, 29, 10), message: 'Written first.');
    writeAt(time: DateTime.utc(2026, 11, 29, 9), message: 'Written after the clock went back.');

    // Act
    final all = Log.logs.all.value;

    // Assert
    expect(messagesOf(all), ['Written after the clock went back.', 'Written first.']);
  });

  test('latest gives the count written last, and every entry when fewer are '
      'kept', () async {
    // Arrange
    await startLog();
    for (var index = 0; index < 5; index++) {
      Log.info(message: 'Entry $index.');
    }

    // Act
    final latest = Log.logs.latest(2).value;

    // Assert
    expect(messagesOf(latest), ['Entry 4.', 'Entry 3.']);
    expect(Log.logs.latest(0).value, isEmpty);
    expect(Log.logs.latest(50).value, hasLength(5));
  });

  test('latest refuses a negative count with an invalidQuery '
      'LogException', () async {
    // Arrange
    await startLog();

    // Act
    List<LogEntry> read() => Log.logs.latest(-1).value;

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
      final logs = Log.logs;

      // Act
      final entries = logs.between(start: start, end: end).value;

      // Assert
      expect(messagesOf(entries), ['Just before end.', 'In the middle.', 'At the start.']);
    });

    test('two ranges that meet never give an entry twice', () {
      // Arrange
      final middle = start.add(const Duration(minutes: 30));

      // Act
      final first = Log.logs.between(start: start, end: middle).value;
      final second = Log.logs.between(start: middle, end: end).value;

      // Assert
      expect(messagesOf(first), ['At the start.']);
      expect(messagesOf(second), ['Just before end.', 'In the middle.']);
    });

    test('a local time names the same instant as its UTC time', () {
      // Arrange
      final localStart = start.toLocal();
      final localEnd = end.toLocal();

      // Act
      final local = Log.logs.between(start: localStart, end: localEnd).value;

      // Assert
      expect(messagesOf(local), messagesOf(Log.logs.between(start: start, end: end).value));
      expect(local.first.time.isUtc, isTrue);
    });

    test('an end equal to the start gives nothing', () {
      // Arrange
      final logs = Log.logs;

      // Act
      final entries = logs.between(start: start, end: start).value;

      // Assert
      expect(entries, isEmpty);
    });

    test('an end before the start is refused with an invalidQuery '
        'LogException', () {
      // Arrange
      final logs = Log.logs;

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
    final firstRunId = Log.run!.id;
    Log.info(message: 'In the first run.');
    await Log.dispose();
    await startLog(database: file.open());
    Log.info(message: 'In the second run.');

    // Act
    final first = Log.logs.ofRun(firstRunId).value;

    // Assert
    expect(messagesOf(first), ['In the first run.']);
    expect(messagesOf(Log.logs.ofCurrentRun.value), ['In the second run.']);
    expect(Log.logs.ofRun(const RunId('missing')).value, isEmpty);
    expect(Log.logs.all.value, hasLength(2));
  });

  test('ofSeverity gives one severity and atLeast gives it and the more '
      'serious ones', () async {
    // Arrange
    await startLog();
    for (final severity in LogSeverity.values) {
      Log.log(severity: severity, message: severity.name);
    }

    // Act
    final warnings = Log.logs.ofSeverity(LogSeverity.warning).value;
    final atLeastWarning = Log.logs.atLeast(LogSeverity.warning).value;

    // Assert
    expect(messagesOf(warnings), ['warning']);
    expect(messagesOf(atLeastWarning), ['fatal', 'error', 'warning']);
  });

  test('tagged gives the entries of a tag, never the untagged ones', () async {
    // Arrange
    await startLog();
    Log.info(message: 'Paid.', tag: const LogTag('payment'));
    Log.info(message: 'Synced.', tag: const LogTag('sync'));
    Log.info(message: 'Untagged.');

    // Act
    final payments = Log.logs.tagged(const LogTag('payment')).value;

    // Assert
    expect(messagesOf(payments), ['Paid.']);
    expect(Log.logs.tagged(const LogTag('unknown')).value, isEmpty);
  });

  test('onRoute gives the entries written on a screen', () async {
    // Arrange
    await startLog();
    Log.info(message: 'Before any screen.');
    Log.setRoute('/cart');
    Log.info(message: 'On the cart.');
    Log.setRoute('/settings');
    Log.info(message: 'On the settings.');
    Log.setRoute('/cart');
    Log.info(message: 'Back on the cart.');

    // Act
    final cart = Log.logs.onRoute('/cart').value;

    // Assert
    expect(messagesOf(cart), ['Back on the cart.', 'On the cart.']);
    expect(Log.logs.onRoute("/cart' OR '1'='1").value, isEmpty);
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
        Log.info(message: message);
      }
    });

    test('ignores the case of ASCII letters', () {
      // Arrange
      const text = 'refused';

      // Act
      final found = Log.logs.search(text).value;

      // Assert
      expect(messagesOf(found), ['Payment REFUSED']);
    });

    test('ignores the case of letters outside ASCII', () {
      // Arrange
      const text = 'ÉTÉ';

      // Act
      final found = Log.logs.search(text).value;

      // Assert
      expect(messagesOf(found), ['été à Lyon', 'Été à Paris']);
    });

    test('reads % as a percent sign, not a wildcard', () {
      // Arrange
      const text = '%';

      // Act
      final found = Log.logs.search(text).value;

      // Assert
      expect(messagesOf(found), ['100% done']);
    });

    test('reads _ as an underscore, not a wildcard', () {
      // Arrange
      const text = 'a_b';

      // Act
      final found = Log.logs.search(text).value;

      // Assert
      expect(messagesOf(found), ['a_b']);
    });

    test('reads a backslash and a quote as written', () {
      // Arrange
      const texts = [r'\', "O'B"];

      // Act
      final found = [for (final text in texts) messagesOf(Log.logs.search(text).value)];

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
      final found = Log.logs.search(text).value;

      // Assert
      expect(messagesOf(found), ['💳 card read']);
    });

    test('an empty text finds every entry', () {
      // Arrange
      const text = '';

      // Act
      final found = Log.logs.search(text).value;

      // Assert
      expect(found, hasLength(10));
    });
  });

  test('errors gives the entries that carry an error', () async {
    // Arrange
    await startLog();
    Log.error(message: 'Without an error.');
    Log.warning(message: 'With an error.', error: const FormatException('bad'));

    // Act
    final errors = Log.logs.errors.value;

    // Assert
    expect(messagesOf(errors), ['With an error.']);
    expect(messagesOf(Log.logs.where(const LogQuery(isFailed: false)).value), ['Without an error.']);
  });

  test('where combines every filter of its query', () async {
    // Arrange
    await startLog();
    const payment = LogTag('payment');
    Log.setRoute('/cart');
    withClock(Clock.fixed(DateTime.utc(2000)), () => Log.error(message: 'Payment refused long ago.', tag: payment));
    Log.error(message: 'Payment refused.', tag: payment, error: const FormatException('card'));
    Log.warning(message: 'Payment refused, retried.', tag: payment);
    Log.error(message: 'Sync refused.', tag: const LogTag('sync'));
    Log.setRoute('/home');
    Log.error(message: 'Payment refused at home.', tag: payment);

    // Act
    final found = Log.logs
        .where(
          LogQuery(
            runs: {Log.run!.id},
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
    Log.info(message: 'Any.', tag: const LogTag('any'));

    // Act
    final found = [
      Log.logs.where(const LogQuery(runs: {})).value,
      Log.logs.where(const LogQuery(severities: {})).value,
      Log.logs.where(const LogQuery(tags: {})).value,
    ];

    // Assert
    expect(found, everyElement(isEmpty));
  });

  test('where skips its offset and stops at its limit', () async {
    // Arrange
    await startLog();
    for (var index = 0; index < 10; index++) {
      Log.info(message: 'Entry $index.');
    }

    // Act
    final found = Log.logs.where(const LogQuery(order: LogOrder.oldestFirst, offset: 3, limit: 2)).value;

    // Assert
    expect(messagesOf(found), ['Entry 3.', 'Entry 4.']);
  });

  test('where refuses a negative limit or offset with an invalidQuery '
      'LogException', () async {
    // Arrange
    await startLog();

    // Act
    List<LogEntry> negativeLimit() => Log.logs.where(const LogQuery(limit: -1)).value;
    List<LogEntry> negativeOffset() => Log.logs.where(const LogQuery(offset: -1)).value;

    // Assert
    expect(negativeLimit, throwsLogException(LogErrorCode.invalidQuery));
    expect(negativeOffset, throwsLogException(LogErrorCode.invalidQuery));
  });

  test('count and exists read the filters and not the limit', () async {
    // Arrange
    await startLog();
    for (var index = 0; index < 4; index++) {
      Log.info(message: 'Entry $index.');
    }
    Log.error(message: 'Failed.');

    // Act
    final count = Log.logs.where(const LogQuery(limit: 1)).count.value;

    // Assert
    expect(count, 5);
    expect(Log.logs.where(const LogQuery(minSeverity: LogSeverity.error)).count.value, 1);
    expect(Log.logs.where(const LogQuery(text: 'failed')).isExisting.value, isTrue);
    expect(Log.logs.where(const LogQuery(text: 'missing')).isExisting.value, isFalse);
    expect(Log.logs.where(const LogQuery(route: '/none')).count.value, 0);
  });

  test('a read of the entries written before initialize finds them once the '
      'run started', () async {
    // Arrange
    Log.info(message: 'Before initialize.');

    // Act
    await startLog();

    // Assert
    expect(messagesOf(Log.logs.ofCurrentRun.value), ['Before initialize.']);
  });
}
