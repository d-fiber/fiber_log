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

  Future<void> writeEntries(int count) async {
    await startLog();
    for (var index = 0; index < count; index++) {
      Logan.info(message: 'Entry $index.');
    }
  }

  List<LogEntry> readAll(LogPageRequest first) {
    final entries = <LogEntry>[];
    LogPageRequest? request = first;
    while (request != null) {
      final page = Logan.logs.page(request).value;
      entries.addAll(page.entries);
      request = page.next;
    }
    return entries;
  }

  test('the first page gives the newest entries and the request of the '
      'next page', () async {
    // Arrange
    await writeEntries(25);

    // Act
    final page = Logan.logs.page(const LogPageRequest(size: 10)).value;

    // Assert
    expect(page.entries, hasLength(10));
    expect(page.entries.first.message, 'Entry 24.');
    expect(page.isMoreAvailable, isTrue);
    expect(page.nextCursor, LogCursor(page.entries.last.id));
    expect(page.next!.size, 10);
  });

  test('the pages go through every entry once, in order', () async {
    // Arrange
    await writeEntries(25);

    // Act
    final entries = readAll(const LogPageRequest(size: 10));

    // Assert
    expect(messagesOf(entries), [for (var index = 24; index >= 0; index--) 'Entry $index.']);
  });

  test('the last page has no next request, even when it is full', () async {
    // Arrange
    await writeEntries(20);
    final first = Logan.logs.page(const LogPageRequest(size: 10)).value;

    // Act
    final last = Logan.logs.page(first.next!).value;

    // Assert
    expect(last.entries, hasLength(10));
    expect(last.isMoreAvailable, isFalse);
    expect(last.next, isNull);
    expect(last.nextCursor, isNull);
  });

  test('a single page that holds everything has no next request', () async {
    // Arrange
    await writeEntries(3);

    // Act
    final page = Logan.logs.page(const LogPageRequest(size: 3)).value;

    // Assert
    expect(page.entries, hasLength(3));
    expect(page.isMoreAvailable, isFalse);
  });

  test('entries written between two pages are neither repeated nor skipped '
      'in newestFirst', () async {
    // Arrange
    await writeEntries(25);
    final first = Logan.logs.page(const LogPageRequest(size: 10)).value;
    for (var index = 0; index < 5; index++) {
      Logan.info(message: 'Written while paging $index.');
    }

    // Act
    final rest = readAll(first.next!);

    // Assert
    final seen = messagesOf([...first.entries, ...rest]);
    expect(seen, [for (var index = 24; index >= 0; index--) 'Entry $index.']);
    expect(Logan.logs.page(const LogPageRequest(size: 5)).value.entries.first.message, 'Written while paging 4.');
  });

  test('entries written between two pages come at the end in '
      'oldestFirst', () async {
    // Arrange
    await writeEntries(15);
    const request = LogPageRequest(query: LogQuery(order: LogOrder.oldestFirst), size: 10);
    final first = Logan.logs.page(request).value;
    Logan.info(message: 'Written while paging.');

    // Act
    final rest = readAll(first.next!);

    // Assert
    final seen = messagesOf([...first.entries, ...rest]);
    expect(seen, [for (var index = 0; index < 15; index++) 'Entry $index.', 'Written while paging.']);
  });

  test('entries deleted between two pages leave the next page in '
      'place', () async {
    // Arrange
    final file = DatabaseFile();
    await startLog(database: file.open());
    final base = DateTime.utc(2026, 11, 20);
    for (var index = 0; index < 30; index++) {
      writeAt(
        time: base.add(Duration(seconds: index)),
        message: 'Entry $index.',
      );
    }
    await Logan.dispose();
    await startLog(database: file.open());
    final first = Logan.logs.page(const LogPageRequest(size: 10)).value;
    Logan.logs.before(base.add(const Duration(seconds: 5))).delete();

    // Act
    final second = Logan.logs.page(first.next!).value;

    // Assert
    expect(messagesOf(second.entries), [for (var index = 19; index >= 10; index--) 'Entry $index.']);
  });

  test('the pages follow the filters of their query', () async {
    // Arrange
    await startLog();
    for (var index = 0; index < 30; index++) {
      Logan.log(severity: index.isEven ? LogSeverity.error : LogSeverity.info, message: 'Entry $index.');
    }

    // Act
    final errors = readAll(
      const LogPageRequest(query: LogQuery(minSeverity: LogSeverity.error, limit: 1, offset: 5), size: 4),
    );

    // Assert
    expect(errors, hasLength(15));
    expect(errors.map((entry) => entry.severity), everyElement(LogSeverity.error));
  });

  test('a cursor kept as an entry id reads the same next page', () async {
    // Arrange
    await writeEntries(12);
    final first = Logan.logs.page(const LogPageRequest(size: 5)).value;
    final kept = first.nextCursor!.last.value;

    // Act
    final second = Logan.logs.page(LogPageRequest(size: 5, after: LogCursor(LogId(kept)))).value;

    // Assert
    expect(messagesOf(second.entries), messagesOf(Logan.logs.page(first.next!).value.entries));
  });

  test('a page size below 1 is refused with an invalidQuery '
      'LogException', () async {
    // Arrange
    await startLog();

    // Act
    LogPage read() => Logan.logs.page(const LogPageRequest(size: 0)).value;

    // Assert
    expect(read, throwsLogException(LogErrorCode.invalidQuery));
  });

  test('a page request compares by value', () {
    // Arrange
    const first = LogPageRequest(
      query: LogQuery(tags: {LogTag('a')}),
      size: 10,
      after: LogCursor(LogId(3)),
    );

    // Act
    const second = LogPageRequest(
      query: LogQuery(tags: {LogTag('a')}),
      size: 10,
      after: LogCursor(LogId(3)),
    );

    // Assert
    expect(second, first);
    expect(second.hashCode, first.hashCode);
    expect(second, isNot(const LogPageRequest(size: 10)));
  });
}
