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

import 'package:clock/clock.dart';
import 'package:fiber_log/fiber_log.dart';
import 'package:fiber_log/src/session/current_session.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/scenario_log.dart';

final DateTime _inWindow = DateTime.utc(2026, 11, 29, 10);

final DateTime _windowStart = DateTime.utc(2026, 11, 29, 9);

final DateTime _windowEnd = DateTime.utc(2026, 11, 29, 11);

const LogTag _match = LogTag('match');

const LogQuery _matchQuery = LogQuery(tags: {_match});

/// Writes an entry every read of the table matches.
void _writeMatch() {
  Log.setRoute('/match');
  withClock(
    Clock.fixed(_inWindow),
    () => Log.error(message: 'Match été.', tag: _match, error: const FormatException('bad')),
  );
}

/// Writes an entry the reads of a filter do not match.
void _writeOther() {
  Log.setRoute('/other');
  withClock(
    Clock.fixed(_windowStart.subtract(const Duration(days: 1))),
    () => Log.info(message: 'Other.', tag: const LogTag('other')),
  );
}

/// Tells the streams of a change that changes no result.
void _changeNothing() => Log.logs.clearRun(const RunId('missing'));

final class _Read {
  final String name;
  final Stream<Object?> Function() open;
  final bool isFiltered;

  const _Read({required this.name, required this.open, required this.isFiltered});
}

final List<_Read> _reads = [
  _Read(name: 'all', open: () => Log.logs.all.stream, isFiltered: false),
  _Read(name: 'latest', open: () => Log.logs.latest(3).stream, isFiltered: false),
  _Read(
    name: 'between',
    open: () => Log.logs.between(start: _windowStart, end: _windowEnd).stream,
    isFiltered: true,
  ),
  _Read(name: 'ofRun', open: () => Log.logs.ofRun(Log.run!.id).stream, isFiltered: false),
  _Read(name: 'ofCurrentRun', open: () => Log.logs.ofCurrentRun.stream, isFiltered: false),
  _Read(name: 'ofSeverity', open: () => Log.logs.ofSeverity(LogSeverity.error).stream, isFiltered: true),
  _Read(name: 'atLeast', open: () => Log.logs.atLeast(LogSeverity.error).stream, isFiltered: true),
  _Read(name: 'tagged', open: () => Log.logs.tagged(_match).stream, isFiltered: true),
  _Read(name: 'onRoute', open: () => Log.logs.onRoute('/match').stream, isFiltered: true),
  _Read(name: 'search', open: () => Log.logs.search('ÉTÉ').stream, isFiltered: true),
  _Read(name: 'errors', open: () => Log.logs.errors.stream, isFiltered: true),
  _Read(
    name: 'where',
    open: () => Log.logs
        .where(const LogQuery(tags: {_match}, minSeverity: LogSeverity.warning, route: '/match', limit: 100))
        .stream,
    isFiltered: true,
  ),
  _Read(name: 'count', open: () => Log.logs.where(_matchQuery).count.stream, isFiltered: true),
  _Read(
    name: 'page',
    open: () => Log.logs.page(const LogPageRequest(query: _matchQuery, size: 2)).stream,
    isFiltered: true,
  ),
  _Read(name: 'runs', open: () => Log.logs.runs.stream, isFiltered: false),
  _Read(name: 'run', open: () => Log.logs.run(Log.run!.id).stream, isFiltered: false),
  _Read(name: 'statistics', open: () => Log.logs.where(_matchQuery).statistics.stream, isFiltered: true),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(Log.dispose);

  for (final read in _reads) {
    group('${read.name}.stream()', () {
      test('gives its result on listen, then once per change, and nothing '
          'when the result stays the same', () async {
        // Arrange
        await startLog();
        Log.info(message: 'Base.');
        final events = <Object?>[];
        final subscription = read.open().listen(events.add);
        await settle();
        final onListen = events.length;

        // Act
        _writeMatch();
        await settle();
        final afterChange = events.length;
        _changeNothing();
        if (read.isFiltered) {
          _writeOther();
        }
        await settle();
        final afterNothing = events.length;
        for (var index = 0; index < 20; index++) {
          _writeMatch();
        }
        await settle();

        // Assert
        expect(onListen, 1);
        expect(afterChange, 2);
        expect(afterNothing, 2);
        expect(events, hasLength(3));
        await subscription.cancel();
      });

      test('reads nothing more once cancelled', () async {
        // Arrange
        await startLog();
        final events = <Object?>[];
        final subscription = read.open().listen(events.add);
        await settle();

        // Act
        await subscription.cancel();
        _writeMatch();
        await settle();

        // Assert
        expect(events, hasLength(1));
        expect(requireCurrentSession().store.feed.listenerCount, 0);
      });

      test('is closed by dispose', () async {
        // Arrange
        await startLog();
        final done = Completer<void>();
        read.open().listen(null, onDone: done.complete);
        await settle();

        // Act
        await Log.dispose();

        // Assert
        await expectLater(done.future, completes);
      });

      test('read again on listen when the logs changed since it was asked '
          'for', () async {
        // Arrange
        await startLog();
        final stream = read.open();
        _writeMatch();

        // Act
        final first = await stream.first;

        // Assert
        final fresh = await read.open().first;
        expect('$first', '$fresh');
      });
    });
  }

  test('stream before initialize adds a notInitialized LogException, '
      'then ends', () async {
    // Arrange
    final opens = [
      for (final read in _reads)
        if (read.name != 'ofRun' && read.name != 'run') read.open,
    ];

    // Act
    final streams = [
      for (final open in opens) open(),
      Log.logs.byId(const LogId(1)).stream,
      Log.logs.ofRun(const RunId('any')).stream,
      Log.logs.run(const RunId('any')).stream,
    ];

    // Assert
    for (final stream in streams) {
      await expectLater(stream, failsThenEnds(LogErrorCode.notInitialized));
    }
  });

  test('stream of a query it cannot run adds an invalidQuery '
      'LogException', () async {
    // Arrange
    await startLog();

    // Act
    final streams = <Stream<Object?>>[
      Log.logs.latest(-1).stream,
      Log.logs.where(const LogQuery(offset: -1)).stream,
      Log.logs.where(const LogQuery(limit: -1)).count.stream,
      Log.logs.page(const LogPageRequest(size: 0)).stream,
      Log.logs.between(start: _windowEnd, end: _windowStart).stream,
    ];

    // Assert
    for (final stream in streams) {
      await expectLater(stream, emitsError(isLogException(LogErrorCode.invalidQuery)));
    }
  });

  test('byId(id).stream() gives the entry when it is written, nothing for other '
      'entries, and null once it is deleted', () async {
    // Arrange
    await startLog();
    Log.info(message: 'First.');
    final events = <LogEntry?>[];
    final subscription = Log.logs.byId(const LogId(2)).stream.listen(events.add);
    await settle();

    // Act
    Log.info(message: 'Second.');
    await settle();
    Log.info(message: 'Third.');
    await settle();
    Log.logs.clear();
    await settle();

    // Assert
    expect(events.map((entry) => entry?.message), [null, 'Second.', null]);
    await subscription.cancel();
  });

  test('where(query).exists.stream() changes only when the answer changes', () async {
    // Arrange
    await startLog();
    final events = <bool>[];
    final subscription = Log.logs.where(_matchQuery).isExisting.stream.listen(events.add);
    await settle();

    // Act
    _writeMatch();
    await settle();
    _writeMatch();
    _writeOther();
    await settle();
    Log.logs.clear();
    await settle();

    // Assert
    expect(events, [false, true, false]);
    await subscription.cancel();
  });

  test('runs.stream() gives a run deleted by clearRun even without an entry', () async {
    // Arrange
    final file = DatabaseFile();
    await startLog(database: file.open());
    final pastRunId = Log.run!.id;
    await Log.dispose();
    await startLog(database: file.open());
    final events = <List<LogRunSummary>>[];
    final subscription = Log.logs.runs.stream.listen(events.add);
    await settle();

    // Act
    Log.logs.clearRun(pastRunId);
    await settle();

    // Assert
    expect(events.map((runs) => runs.length), [2, 1]);
    await subscription.cancel();
  });

  test('statistics.stream() gives equal statistics only once', () async {
    // Arrange
    await startLog();
    final events = <LogStatistics>[];
    final subscription = Log.logs.statistics.stream.listen(events.add);
    await settle();

    // Act
    _changeNothing();
    await settle();
    Log.info(message: 'Counted.');
    await settle();

    // Assert
    expect(events.map((statistics) => statistics.total), [0, 1]);
    expect(events.first, isNot(events.last));
    await subscription.cancel();
  });

  test('asking for a read reads nothing: value reads, and throws', () async {
    // Arrange
    final invalid = Log.logs.latest(-1);
    final early = Log.logs.all;

    // Act
    await startLog();
    Log.info(message: 'Written after the read was asked for.');

    // Assert
    expect(messagesOf(early.value), ['Written after the read was asked for.']);
    expect(() => invalid.value, throwsLogException(LogErrorCode.invalidQuery));
  });

  test('a read kept and read again gives the logs of the moment', () async {
    // Arrange
    await startLog();
    final count = Log.logs.count;
    final before = count.value;

    // Act
    Log.info(message: 'One more.');

    // Assert
    expect(before, 0);
    expect(count.value, 1);
  });

  test('two streams of one read are independent', () async {
    // Arrange
    await startLog();
    final read = Log.logs.all;
    final first = <List<LogEntry>>[];
    final second = <List<LogEntry>>[];
    final firstSubscription = read.stream.listen(first.add);
    final secondSubscription = read.stream.listen(second.add);
    await settle();

    // Act
    await firstSubscription.cancel();
    Log.info(message: 'Only the second sees it.');
    await settle();

    // Assert
    expect(first, hasLength(1));
    expect(second, hasLength(2));
    await secondSubscription.cancel();
  });

  test('a selection reads its entries, their count, whether one exists and '
      'their statistics, from its filters only', () async {
    // Arrange
    await startLog();
    for (var index = 0; index < 5; index++) {
      Log.error(message: 'Error $index.');
    }
    Log.info(message: 'Info.');

    // Act
    final selection = Log.logs.where(const LogQuery(minSeverity: LogSeverity.error, limit: 2));

    // Assert
    expect(messagesOf(selection.value), ['Error 4.', 'Error 3.']);
    expect(selection.count.value, 5);
    expect(selection.isExisting.value, isTrue);
    expect(selection.statistics.value.total, 5);
    expect(Log.logs.tagged(const LogTag('none')).isExisting.value, isFalse);
  });

  test('ofCurrentRun reads the run current when it is read', () async {
    // Arrange
    final file = DatabaseFile();
    final read = Log.logs.ofCurrentRun;
    await startLog(database: file.open());
    Log.info(message: 'First run.');
    await Log.dispose();

    // Act
    await startLog(database: file.open());
    Log.info(message: 'Second run.');

    // Assert
    expect(messagesOf(read.value), ['Second run.']);
  });
}
