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

import 'dart:math';

import 'package:clock/clock.dart';
import 'package:fiber_log/fiber_log.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/scenario_log.dart';

const List<String> _words = ['Paid', 'paid', 'REFUSED', 'été', 'ÉTÉ', '100%', 'a_b', r'back\slash', '💳', "O'Brien"];

const List<LogTag?> _tags = [null, LogTag('payment'), LogTag('sync'), LogTag('')];

const List<String?> _routes = [null, '/cart', '/home', "/q'uote"];

final DateTime _base = DateTime.utc(2026, 11, 20);

bool _matches({required LogEntry entry, required LogQuery query}) {
  bool inSet<T>({required List<T>? values, required T value}) => values == null || values.contains(value);
  final text = query.text;
  final from = query.from;
  final to = query.to;
  final minSeverity = query.minSeverity;
  final tags = query.tags;
  return inSet(values: query.runs, value: entry.runId) &&
      (from == null || !entry.time.isBefore(from)) &&
      (to == null || entry.time.isBefore(to)) &&
      (minSeverity == null || entry.severity.isAtLeast(minSeverity)) &&
      inSet(values: query.severities, value: entry.severity) &&
      (tags == null || (entry.tag != null && tags.contains(entry.tag))) &&
      (query.route == null || entry.context.route == query.route) &&
      (text == null || entry.message.toLowerCase().contains(text.toLowerCase())) &&
      (query.isFailed == null || query.isFailed == (entry.error != null));
}

LogQuery _randomQuery({required Random random, required List<RunId> runs}) {
  T? maybe<T>(T Function() value) => random.nextInt(3) == 0 ? value() : null;
  List<T> someOf<T>(List<T> values) => [
    for (final value in values)
      if (random.nextBool()) value,
  ];
  final from = maybe(() => _base.add(Duration(minutes: random.nextInt(600))));
  return LogQuery(
    runs: maybe(() => someOf(runs)),
    from: from,
    to: maybe(() => (from ?? _base).add(Duration(minutes: random.nextInt(600)))),
    minSeverity: maybe(() => LogSeverity.values[random.nextInt(LogSeverity.values.length)]),
    severities: maybe(() => someOf(LogSeverity.values)),
    tags: maybe(() => someOf(_tags.whereType<LogTag>().toList())),
    route: maybe(() => _routes[1 + random.nextInt(_routes.length - 1)]!),
    text: maybe(() => _words[random.nextInt(_words.length)]),
    isFailed: maybe(random.nextBool),
    order: random.nextBool() ? LogOrder.newestFirst : LogOrder.oldestFirst,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(Logan.dispose);

  test('three hundred random queries give what a filter in Dart gives, in '
      'their order, with the same counts', () async {
    // Arrange
    final random = Random(7);
    final file = DatabaseFile();
    final runs = <RunId>[];
    for (var run = 0; run < 3; run++) {
      await startLog(database: file.open());
      runs.add(Logan.run!.id);
      for (var index = 0; index < 200; index++) {
        Logan.setRoute(_routes[random.nextInt(_routes.length)]);
        final words = [for (var word = 0; word < 2; word++) _words[random.nextInt(_words.length)]];
        withClock(
          Clock.fixed(_base.add(Duration(minutes: random.nextInt(600)))),
          () => Logan.log(
            severity: LogSeverity.values[random.nextInt(LogSeverity.values.length)],
            message: 'Entry $index ${words.join(' ')}',
            tag: _tags[random.nextInt(_tags.length)],
            error: random.nextInt(4) == 0 ? const FormatException('x') : null,
          ),
        );
      }
      if (run < 2) {
        await Logan.dispose();
      }
    }
    final everything = Logan.logs.where(const LogQuery(order: LogOrder.oldestFirst)).value;
    final queries = [for (var index = 0; index < 300; index++) _randomQuery(random: random, runs: runs)];

    // Act
    final results = queries.map((query) => Logan.logs.where(query).value).toList();

    // Assert
    expect(everything, hasLength(600));
    for (var index = 0; index < queries.length; index++) {
      final query = queries[index];
      final expected = [
        for (final entry in everything)
          if (_matches(entry: entry, query: query)) entry.id,
      ];
      final ordered = query.order == LogOrder.oldestFirst ? expected : expected.reversed.toList();
      final reason = 'query $index';
      expect(results[index].map((entry) => entry.id).toList(), ordered, reason: reason);
      expect(Logan.logs.where(query).count.value, expected.length, reason: reason);
      expect(Logan.logs.where(query).isExisting.value, expected.isNotEmpty, reason: reason);
      expect(Logan.logs.where(query).statistics.value.total, expected.length, reason: reason);
    }
  });

  test('the pages of random queries put together give the whole list', () async {
    // Arrange
    final random = Random(11);
    await startLog();
    for (var index = 0; index < 300; index++) {
      Logan.log(
        severity: LogSeverity.values[random.nextInt(LogSeverity.values.length)],
        message: 'Entry $index ${_words[random.nextInt(_words.length)]}',
        tag: _tags[random.nextInt(_tags.length)],
      );
    }
    final queries = [
      for (var index = 0; index < 50; index++) _randomQuery(random: random, runs: [Logan.run!.id]),
    ];

    // Act
    final paged = queries
        .map(
          (query) => [
            for (final page in _pages(query: query, size: 1 + random.nextInt(20)))
              ...page.entries.map((entry) => entry.id),
          ],
        )
        .toList();

    // Assert
    for (var index = 0; index < queries.length; index++) {
      expect(
        paged[index],
        Logan.logs.where(queries[index]).value.map((entry) => entry.id).toList(),
        reason: 'query $index',
      );
    }
  });
}

List<LogPage> _pages({required LogQuery query, required int size}) {
  final pages = <LogPage>[];
  LogPageRequest? request = LogPageRequest(query: query, size: size);
  while (request != null) {
    final page = Logan.logs.page(request).value;
    pages.add(page);
    request = page.next;
  }
  return pages;
}
