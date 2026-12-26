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

import 'package:fiber_log/fiber_log.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/scenario_log.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(Logan.dispose);

  group('whereStream', () {
    test('gives the entries of its query when it is listened to', () async {
      // Arrange
      await startLog();
      Logan.info(message: 'Already there.');
      final lists = <List<LogEntry>>[];

      // Act
      final subscription = Logan.logs.all.stream.listen(lists.add);
      await settle();

      // Assert
      expect(lists.map(messagesOf), [
        ['Already there.'],
      ]);
      await subscription.cancel();
    });

    test('gives the list again once per burst of matching entries', () async {
      // Arrange
      await startLog();
      final lists = <List<LogEntry>>[];
      final subscription = Logan.logs.all.stream.listen(lists.add);
      await settle();

      // Act
      for (var index = 0; index < 100; index++) {
        Logan.info(message: 'Entry $index.');
      }
      await settle();

      // Assert
      expect(lists, hasLength(2));
      expect(lists.first, isEmpty);
      expect(lists.last, hasLength(100));
      expect(lists.last.first.message, 'Entry 99.');
      await subscription.cancel();
    });

    test('gives nothing for entries that do not match its query', () async {
      // Arrange
      await startLog();
      final lists = <List<LogEntry>>[];
      final subscription = Logan.logs.where(const LogQuery(minSeverity: LogSeverity.error)).stream.listen(lists.add);
      await settle();

      // Act
      Logan.info(message: 'Not an error.');
      await settle();
      Logan.error(message: 'An error.');
      await settle();

      // Assert
      expect(lists.map(messagesOf), [
        <String>[],
        ['An error.'],
      ]);
      await subscription.cancel();
    });

    test('gives nothing when a full list of its limit stays the same', () async {
      // Arrange
      await startLog();
      Logan.info(message: 'First.');
      Logan.info(message: 'Second.');
      final lists = <List<LogEntry>>[];
      final subscription = Logan.logs
          .where(const LogQuery(order: LogOrder.oldestFirst, limit: 2))
          .stream
          .listen(lists.add);
      await settle();

      // Act
      Logan.info(message: 'Third.');
      await settle();

      // Assert
      expect(lists.map(messagesOf), [
        ['First.', 'Second.'],
      ]);
      await subscription.cancel();
    });

    test('gives the list again after a clear', () async {
      // Arrange
      await startLog();
      Logan.info(message: 'Cleared.');
      final lists = <List<LogEntry>>[];
      final subscription = Logan.logs.all.stream.listen(lists.add);
      await settle();

      // Act
      Logan.logs.all.delete();
      Logan.info(message: 'After the clear.');
      await settle();

      // Assert
      expect(lists.map(messagesOf), [
        ['Cleared.'],
        ['After the clear.'],
      ]);
      await subscription.cancel();
    });

    test('stops reading once cancelled', () async {
      // Arrange
      await startLog();
      final lists = <List<LogEntry>>[];
      final subscription = Logan.logs.all.stream.listen(lists.add);
      await settle();

      // Act
      await subscription.cancel();
      Logan.info(message: 'After the cancel.');
      await settle();

      // Assert
      expect(lists, [isEmpty]);
    });

    test('is closed by dispose', () async {
      // Arrange
      await startLog();
      final done = Completer<void>();
      Logan.logs.all.stream.listen(null, onDone: done.complete);
      await settle();

      // Act
      await Logan.dispose();

      // Assert
      await expectLater(done.future, completes);
    });

    test('listened to after dispose adds a notInitialized LogException, '
        'then ends', () async {
      // Arrange
      await startLog();
      final stream = Logan.logs.all.stream;

      // Act
      await Logan.dispose();

      // Assert
      await expectLater(stream, failsThenEnds(LogErrorCode.notInitialized));
    });

    test('adds a failed read as a LogException and goes on', () async {
      // Arrange
      final file = DatabaseFile();
      await startLog(database: file.open());
      Logan.setRoute('/x');
      Logan.info(message: 'First.');
      final errors = <Object>[];
      final lists = <List<LogEntry>>[];
      final subscription = Logan.logs.where(const LogQuery(route: '/x')).stream.listen(lists.add, onError: errors.add);
      await settle();
      file.execute("UPDATE logan_contexts SET json = 'not json'");

      // Act
      Logan.info(message: 'Read while the context is broken.');
      await settle();
      file.execute('''UPDATE logan_contexts SET json = '{"route":"/x"}' ''');
      Logan.info(message: 'Read once the context is mended.');
      await settle();

      // Assert
      expect(errors, [isA<LogException>()]);
      expect(lists, hasLength(2));
      expect(lists.last, hasLength(3));
      await subscription.cancel();
    });

    test('adds an invalidQuery LogException for a query it cannot '
        'run', () async {
      // Arrange
      await startLog();

      // Act
      final stream = Logan.logs.where(const LogQuery(limit: -1)).stream;

      // Assert
      await expectLater(stream, emitsError(isLogException(LogErrorCode.invalidQuery)));
    });
  });

  group('tail', () {
    test('gives each new matching entry, the oldest first, and none written '
        'before', () async {
      // Arrange
      await startLog();
      Logan.info(message: 'Before the tail.');
      final entries = <LogEntry>[];
      final subscription = Logan.logs.tail(const LogQuery(tags: [LogTag('live')])).listen(entries.add);
      await settle();

      // Act
      Logan.info(message: 'Live 1.', tag: const LogTag('live'));
      Logan.info(message: 'Not live.');
      Logan.info(message: 'Live 2.', tag: const LogTag('live'));
      await settle();
      Logan.info(message: 'Live 3.', tag: const LogTag('live'));
      await settle();

      // Assert
      expect(messagesOf(entries), ['Live 1.', 'Live 2.', 'Live 3.']);
      await subscription.cancel();
    });

    test('gives the entries written after a clear, whose ids start '
        'again', () async {
      // Arrange
      await startLog();
      for (var index = 0; index < 5; index++) {
        Logan.info(message: 'Before $index.');
      }
      final entries = <LogEntry>[];
      final subscription = Logan.logs.tail().listen(entries.add);
      await settle();

      // Act
      Logan.logs.all.delete();
      Logan.info(message: 'After the clear.');
      await settle();

      // Assert
      expect(messagesOf(entries), ['After the clear.']);
      await subscription.cancel();
    });

    test('stops once cancelled', () async {
      // Arrange
      await startLog();
      final entries = <LogEntry>[];
      final subscription = Logan.logs.tail().listen(entries.add);
      await settle();

      // Act
      await subscription.cancel();
      Logan.info(message: 'After the cancel.');
      await settle();

      // Assert
      expect(entries, isEmpty);
    });

    test('is closed by dispose, and a new run needs a new tail', () async {
      // Arrange
      await startLog();
      final entries = <LogEntry>[];
      final done = Completer<void>();
      Logan.logs.tail().listen(entries.add, onDone: done.complete);
      await settle();

      // Act
      await Logan.dispose();
      await startLog();
      Logan.info(message: 'In the next run.');
      await settle();

      // Assert
      await expectLater(done.future, completes);
      expect(entries, isEmpty);
    });

    test('two tails each get every entry', () async {
      // Arrange
      await startLog();
      final first = <LogEntry>[];
      final second = <LogEntry>[];
      final subscriptions = [Logan.logs.tail().listen(first.add), Logan.logs.tail().listen(second.add)];
      await settle();

      // Act
      Logan.info(message: 'Shared.');
      await settle();

      // Assert
      expect(messagesOf(first), ['Shared.']);
      expect(messagesOf(second), ['Shared.']);
      for (final subscription in subscriptions) {
        await subscription.cancel();
      }
    });
  });
}
