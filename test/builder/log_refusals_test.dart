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

/// The analyzer resolves each group, which takes long on a busy machine.
@Timeout(Duration(minutes: 2))
library;

import 'package:fiber_log/src/builder/read/log_group_names.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/builder/log_fixture.dart';

void main() {
  late LogFixture fixture;

  setUpAll(() => fixture = LogFixture.create());
  tearDownAll(() => fixture.dispose());

  final refusals = <String, String>{
    '''
@Log(tag: 'tasks')
enum TaskLogs { loaded }
''':
        '@Log annotates a class, and TaskLogs is not one: declare '
        'abstract final class TaskLogs.',
    '''
@Log(tag: 'tasks')
abstract interface class TaskLogs {
  @InfoLog('Loaded.')
  void loaded();
}
''':
        'TaskLogs is not abstract final: declare abstract final class '
        'TaskLogs, so that only its generated part writes its messages.',
    '''
@Log(tag: 'tasks')
abstract final class TaskLogs<T> {
  @InfoLog('Loaded.')
  void loaded();
}
''':
        'TaskLogs is generic: a group of log messages takes no type '
        'parameter.',
    '''
@Log(tag: ' ')
abstract final class TaskLogs {
  @InfoLog('Loaded.')
  void loaded();
}
''':
        'TaskLogs has an empty tag: give @Log the tag of its '
        "entries, such as tag: 'tasks'.",
    '''
@Log(tag: '2fa')
abstract final class TwoFactorLogs {
  @InfoLog('Code sent.')
  void sent();
}
''':
        "The tag '2fa' of TwoFactorLogs is not in snake_case: write it in lowercase letters, digits and underscores, "
        "starting with a letter, such as tag: 'tasks'. Its getter on log is written in lowerCamelCase.",
    '''
@Log(tag: 'taskSync')
abstract final class TaskSyncLogs {
  @InfoLog('Synced.')
  void synced();
}
''':
        "The tag 'taskSync' of TaskSyncLogs is not in snake_case: write it in lowercase letters, digits and "
        "underscores, starting with a letter, such as tag: 'task_sync'. Its getter on log is written in "
        'lowerCamelCase.',
    '''
@Log(tag: 'tasks', name: 'myTasks')
abstract final class TaskLogs {
  @InfoLog('Loaded.')
  void loaded();
}
''':
        "The name 'myTasks' of TaskLogs is not in snake_case: write it in lowercase letters, digits and underscores, "
        "starting with a letter, such as name: 'my_tasks'. Its getter on log is written in lowerCamelCase.",
    '''
@Log(tag: 'class')
abstract final class ClassLogs {
  @InfoLog('Loaded.')
  void loaded();
}
''':
        'ClassLogs would be log.class, which is a reserved word of Dart: give '
        "@Log a name, such as name: 'class_logs'.",
    '''
@Log(tag: 'error')
abstract final class ErrorLogs {
  @ErrorLog('Shown.')
  void shown();
}
''':
        'ErrorLogs would be log.error, which LogWriter already has: give '
        "@Log another name, such as name: 'error_logs'.",
    '''
@Log(tag: 'tasks', name: 'tag')
abstract final class TaskLogs {
  @InfoLog('Loaded.')
  void loaded();
}
''':
        'TaskLogs would be log.tag, which LogWriter already has',
    '''
@Log(tag: 'tasks')
abstract final class TaskLogs {
  @InfoLog('Loaded.')
  void writeInfo();
}
''':
        'TaskLogs.writeInfo has the name of a method of LogGroupWriter, which '
        'writes the messages of the group: give it another name.',
    '''
@Log(tag: 'tasks')
abstract final class TaskLogs {
  @InfoLog('Loaded.')
  void loaded();
}

@Log(tag: 'tasks', name: 'task_list')
abstract final class TaskListLogs {
  @InfoLog('Shown.')
  void shown();
}
''':
        'TaskListLogs and TaskLogs (lib/src/logs11.dart) both write the tag '
        "'tasks': keep the messages of one tag in one group.",
    '''
@Log(tag: 'tasks')
abstract final class TaskLogs {
  @InfoLog('Loaded.')
  void loaded();
}

@Log(tag: 'task_list', name: 'tasks')
abstract final class TaskListLogs {
  @InfoLog('Shown.')
  void shown();
}
''':
        'TaskListLogs and TaskLogs (lib/src/logs12.dart) are both log.tasks: '
        'give one of them another name in its @Log.',
    '''
@Log(tag: 'tasks')
abstract final class TaskLogs {
  int get count;
}
''':
        'TaskLogs declares count, which is not a log message: a group holds '
        'only abstract methods with a severity, such as '
        "@InfoLog('Task removed.') void removed({required String id});.",
    '''
@Log(tag: 'tasks')
abstract final class TaskLogs {
  void loaded() {}
}
''':
        'TaskLogs declares loaded, which is not a log message',
    '''
@Log(tag: 'tasks')
abstract final class TaskLogs {
  void loaded();
}
''':
        'TaskLogs.loaded has no severity: annotate it with one of '
        '@TraceLog, @DebugLog, @InfoLog, @WarningLog, @ErrorLog or '
        '@FatalLog, and its text.',
    '''
@Log(tag: 'tasks')
abstract final class TaskLogs {
  @InfoLog('Loaded.')
  @WarningLog('Loaded.')
  void loaded();
}
''':
        'TaskLogs.loaded has 2 severities, @InfoLog and @WarningLog: keep '
        'one.',
    '''
@Log(tag: 'tasks')
abstract final class TaskLogs {
  @InfoLog('Loaded.')
  int loaded();
}
''':
        'TaskLogs.loaded returns int: a log message returns void.',
    '''
@Log(tag: 'tasks')
abstract final class TaskLogs {
  @InfoLog('Loaded.')
  void loaded<T>();
}
''':
        'TaskLogs.loaded is generic: a log message takes no type parameter.',
    '''
@Log(tag: 'tasks')
abstract final class TaskLogs {
  @InfoLog('')
  void loaded();
}
''':
        'TaskLogs.loaded has an empty text: write what happened, such as '
        "@InfoLog('{count} tasks loaded.').",
    '''
@Log(tag: 'tasks')
abstract final class TaskLogs {
  @InfoLog('{count} tasks loaded.')
  void loaded(int count);
}
''':
        'TaskLogs.loaded takes count by position: make it named, as in '
        '{required int count}.',
    '''
final class Task {
  const Task();
}

@Log(tag: 'tasks')
abstract final class TaskLogs {
  @InfoLog('Task added.')
  void added({required Task task});
}
''':
        'TaskLogs.added takes task, a Task, which an entry cannot keep in its '
        'data: use a String, an int, a double, a num, a bool, an enum, a '
        'DateTime, a Duration, an extension type of one of them, a List of '
        'one of them, or one of them nullable.',
    '''
final class Task {
  const Task();
}

extension type const TaskRef(Task task) {}

@Log(tag: 'tasks')
abstract final class TaskLogs {
  @InfoLog('Task opened.')
  void opened({required TaskRef task});
}
''':
        'TaskLogs.opened takes task, a TaskRef, which an entry cannot keep',
    '''
@Log(tag: 'tasks')
abstract final class TaskLogs {
  @InfoLog('Counted.')
  void counted({required Map<String, int> counts});
}
''':
        'TaskLogs.counted takes counts, a Map<String, int>, which an entry '
        'cannot keep',
    '''
@Log(tag: 'tasks')
abstract final class TaskLogs {
  @InfoLog('Grouped.')
  void grouped({required List<List<int>> ids});
}
''':
        'TaskLogs.grouped takes ids, a List<List<int>>, which an entry '
        'cannot keep',
    '''
@Log(tag: 'tasks')
abstract final class TaskLogs {
  @InfoLog('Failed.')
  void failed({Object? error});
}
''':
        'TaskLogs.failed is @InfoLog and takes error: only a @WarningLog, an '
        '@ErrorLog or a @FatalLog message takes an error and its stackTrace. '
        'Raise its severity, or rename the parameter to keep it in the data.',
    '''
@Log(tag: 'tasks')
abstract final class TaskLogs {
  @DebugLog('Failed.')
  void failed({StackTrace? stackTrace});
}
''':
        'TaskLogs.failed is @DebugLog and takes stackTrace',
    '''
enum TaskTitleError { empty }

@Log(tag: 'tasks')
abstract final class TaskLogs {
  @WarningLog('Task form refused.')
  void formRefused({required TaskTitleError error});
}
''':
        'TaskLogs.formRefused takes error as a TaskTitleError: error is the '
        'one the entry keeps apart, an Object?. Declare it Object? error, '
        'or rename the parameter to keep it in the data, such as reason.',
    '''
@Log(tag: 'tasks')
abstract final class TaskLogs {
  @ErrorLog('Failed.')
  void failed({required Object error});
}
''':
        'TaskLogs.failed takes error as an Object, which may not be null: '
        'error is the one the entry keeps apart, an Object?, null when there '
        'is none. Declare it Object? error.',
    '''
@Log(tag: 'tasks')
abstract final class TaskLogs {
  @ErrorLog('Failed.')
  void failed({String? stackTrace});
}
''':
        'TaskLogs.failed takes stackTrace as a String?: stackTrace is the '
        'one the entry keeps apart, a StackTrace?. Declare it StackTrace? '
        'stackTrace',
    '''
@Log(tag: 'tasks')
abstract final class TaskLogs {
  @InfoLog('{count} tasks loaded.')
  void loaded({required int total});
}
''':
        'The text of TaskLogs.loaded shows {count}, which is not one of its '
        'parameters: add the named parameter count, or change the text.',
    '''
@Log(tag: 'tasks')
abstract final class TaskLogs {
  @ErrorLog('Failed: {error}.')
  void failed({Object? error});
}
''':
        'The text of TaskLogs.failed shows {error}, which the entry keeps '
        'apart as its error: show a parameter of its data instead.',
  };

  var index = 0;
  for (final MapEntry(key: body, value: message) in refusals.entries) {
    final name = 'logs${index++}';
    test('the builder refuses $name with: $message', () async {
      // Act
      final outcome = await fixture.compile(body: body, name: name);

      // Assert
      expect(outcome.refusal, contains(message));
    });
  }

  test('a file without its part is told the line to add', () async {
    // Act
    final outcome = await fixture.compile(
      body: '''
@Log(tag: 'tasks')
abstract final class TaskLogs {
  @InfoLog('Loaded.')
  void loaded();
}
''',
      name: 'task_logs',
      isPartWritten: false,
    );

    // Assert
    expect(
      outcome.refusal,
      'task_logs.dart holds the @Log group TaskLogs: add part '
      "'../gen/log/task_logs.g.dart'; below its imports.",
    );
  });

  test('a part in another folder of gen/log is told the right one', () async {
    // Act
    final outcome = await fixture.compile(
      body: '''
@Log(tag: 'tasks')
abstract final class TaskLogs {
  @InfoLog('Loaded.')
  void loaded();
}
''',
      name: 'moved_logs',
      part: '../gen/log/src/moved_logs.g.dart',
    );

    // Assert
    expect(
      outcome.refusal,
      "moved_logs.dart declares part '../gen/log/src/moved_logs.g.dart', where "
      'the builder does not write the code of its log messages: replace it '
      "with part '../gen/log/moved_logs.g.dart';.",
    );
  });

  test('a file that hides the writer is told how to import it', () async {
    // Act
    final outcome = await fixture.compile(
      body: '''
@Log(tag: 'tasks')
abstract final class TaskLogs {
  @InfoLog('Loaded.')
  void loaded();
}
''',
      name: 'hidden_logs',
      logImport: "import 'package:fiber_log/write.dart' show Log, InfoLog;",
    );

    // Assert
    expect(
      outcome.refusal,
      'hidden_logs.dart does not see LogGroups and LogGroupWriter, which its '
      'part needs: import package:fiber_log/write.dart, or the library that '
      'exports them, without show or hide.',
    );
  });

  test('a group with the tag of a group of another file is refused', () async {
    // Arrange
    const other = LogGroupDeclaration(
      className: 'SyncLogs',
      tag: 'tasks',
      getter: 'taskSync',
      path: 'lib/src/sync/sync_logs.dart',
    );

    // Act
    final outcome = await fixture.compile(
      body: '''
@Log(tag: 'tasks')
abstract final class TaskLogs {
  @InfoLog('Loaded.')
  void loaded();
}
''',
      others: [other],
    );

    // Assert
    expect(
      outcome.refusal,
      'TaskLogs and SyncLogs (lib/src/sync/sync_logs.dart) both write the '
      "tag 'tasks': keep the messages of one tag in one group.",
    );
  });

  test('a group with the getter of a group of another file is refused', () async {
    // Arrange
    const other = LogGroupDeclaration(
      className: 'TaskListLogs',
      tag: 'task_list',
      getter: 'tasks',
      path: 'lib/src/list/task_list_logs.dart',
    );

    // Act
    final outcome = await fixture.compile(
      body: '''
@Log(tag: 'tasks')
abstract final class TaskLogs {
  @InfoLog('Loaded.')
  void loaded();
}
''',
      others: [other],
    );

    // Assert
    expect(
      outcome.refusal,
      'TaskLogs and TaskListLogs (lib/src/list/task_list_logs.dart) are both '
      'log.tasks: give one of them another name in its @Log.',
    );
  });
}
