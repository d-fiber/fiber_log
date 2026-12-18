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

import 'package:fiber_log/fiber_log.dart' show Logan, LogSeverity;
import 'package:fiber_log/write.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/messages/task_logs.dart';
import '../support/scenario_log.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(Logan.dispose);

  test('a message writes its text with its values, tag and data', () async {
    // Arrange
    await startLog();

    // Act
    log.tasks.loaded(count: 3, source: 'cache');

    // Assert
    final entry = currentEntries().single;
    expect(entry.severity, LogSeverity.info);
    expect(entry.message, '3 tasks loaded.');
    expect(entry.tag, const LogTag('tasks'));
    expect(entry.data, {'count': 3, 'source': 'cache'});
    expect(entry.error, isNull);
  });

  test('each annotation writes its severity', () async {
    // Arrange
    await startLog();

    // Act
    log.tasks
      ..read()
      ..timed(elapsed: const Duration(seconds: 1))
      ..removed(id: '7', at: DateTime.utc(2026))
      ..formRefused(reason: TaskTitleError.empty)
      ..syncFailed()
      ..storeLost(isEncrypted: true);

    // Assert
    expect(currentEntries().map((entry) => entry.severity), LogSeverity.values);
  });

  test('a message with no parameter keeps no data', () async {
    // Arrange
    await startLog();

    // Act
    log.tasks.read();

    // Assert
    final entry = currentEntries().single;
    expect(entry.message, 'Tasks read.');
    expect(entry.data, isNull);
  });

  test('a value out of the text is kept in the data as log keeps it', () async {
    // Arrange
    await startLog();

    // Act
    log.tasks.removed(id: '7', at: DateTime.utc(2026, 12, 8));

    // Assert
    final entry = currentEntries().single;
    expect(entry.message, 'Task removed.');
    expect(entry.data, {'id': '7', 'at': '2026-12-08T00:00:00.000Z'});
  });

  test('an enum shows and is kept by its name', () async {
    // Arrange
    await startLog();

    // Act
    log.tasks.formRefused(reason: TaskTitleError.tooLong);

    // Assert
    final entry = currentEntries().single;
    expect(entry.message, 'Task form refused: tooLong.');
    expect(entry.data, {'reason': 'tooLong'});
  });

  test('an extension type shows and is kept as its value', () async {
    // Arrange
    await startLog();

    // Act
    log.tasks.opened(id: const TaskId(7));

    // Assert
    final entry = currentEntries().single;
    expect(entry.message, 'Task 7 opened.');
    expect(entry.data, {'id': 7});
  });

  test('a list shows its values joined by commas', () async {
    // Arrange
    await startLog();

    // Act
    log.tasks.tagsRefused(tags: ['home', 'work'], errors: [TaskTitleError.empty, TaskTitleError.tooLong]);

    // Assert
    final entry = currentEntries().single;
    expect(entry.message, 'Tags home, work refused for empty, tooLong.');
    expect(entry.data, {
      'tags': ['home', 'work'],
      'errors': ['empty', 'tooLong'],
    });
  });

  test('the error and its stack trace are kept apart from the data', () async {
    // Arrange
    await startLog();
    final error = StateError('offline');

    // Act
    log.tasks.syncFailed(count: 2, error: error, stackTrace: StackTrace.current);

    // Assert
    final entry = currentEntries().single;
    expect(entry.severity, LogSeverity.error);
    expect(entry.message, 'Sync of 2 tasks failed.');
    expect(entry.error?.description, contains('offline'));
    expect(entry.error?.stackTrace, isNotNull);
    expect(entry.data, {'count': 2});
  });

  test('a default value is written when the call leaves it out', () async {
    // Arrange
    await startLog();

    // Act
    log.tasks.syncFailed();

    // Assert
    final entry = currentEntries().single;
    expect(entry.message, 'Sync of 1 tasks failed.');
    expect(entry.data, {'count': 1});
  });

  test('quotes and dollars of the text are written as they are', () async {
    // Arrange
    await startLog();

    // Act
    log.tasks.storeLost(isEncrypted: false);

    // Assert
    expect(currentEntries().single.message, r"Can't open the store at $HOME: false.");
  });

  test('a null value shows as null and is kept as null', () async {
    // Arrange
    await startLog();

    // Act
    log.taskSyncing.progress(ratio: null);

    // Assert
    final entry = currentEntries().single;
    expect(entry.message, 'Sync null of null.');
    expect(entry.tag, const LogTag('task-sync'));
    expect(entry.data, {'ratio': null, 'total': null, 'isMetered': null});
  });

  test('the tag of the group wins over the tag of the writer', () async {
    // Arrange
    await startLog();
    const writer = LogWriter(LogTag('other'));

    // Act
    writer.tasks.read();

    // Assert
    expect(currentEntries().single.tag, const LogTag('tasks'));
  });

  test('the groups alone of a log write like the groups of a writer', () async {
    // Arrange
    await startLog();
    const LogGroups groups = LogWriter();

    // Act
    groups.tasks.loaded(count: 2, source: 'cache');

    // Assert
    final entry = currentEntries().single;
    expect(entry.message, '2 tasks loaded.');
    expect(entry.tag, const LogTag('tasks'));
  });

  test('the group written as a constant writes like log.tasks', () async {
    // Arrange
    await startLog();
    const tasks = TaskLogs();

    // Act
    tasks.loaded(count: 1, source: 'server');

    // Assert
    final entry = currentEntries().single;
    expect(entry.message, '1 tasks loaded.');
    expect(entry.tag, const LogTag('tasks'));
  });
}
