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

import 'package:fiber_log/write.dart';

part '../../gen/log/support/messages/task_logs.g.dart';

/// Why a task form was refused, as a message keeps it.
enum TaskTitleError {
  /// No title.
  empty,

  /// A title over the limit.
  tooLong,
}

/// The id of a task, as an app wraps it.
extension type const TaskId(int value) implements Object {}

/// The messages of the tasks, as an app declares them.
@LogMessages(tag: 'tasks')
abstract final class TaskLogs {
  /// The group without a writer, as `log.tasks` is.
  const factory TaskLogs() = _$TaskLogs;

  /// A trace with no data.
  @TraceLog('Tasks read.')
  void read();

  /// A debug of a nullable duration.
  @DebugLog('Read in {elapsed}.')
  void timed({Duration? elapsed});

  /// An info whose text shows one of its two values.
  @InfoLog('{count} tasks loaded.')
  void loaded({required int count, required String source});

  /// An info of a date, kept in the data but not in the text.
  @InfoLog('Task removed.')
  void removed({required String id, required DateTime at});

  /// An info of an extension type.
  @InfoLog('Task {id} opened.')
  void opened({required TaskId id});

  /// A warning of an enum.
  @WarningLog('Task form refused: {reason}.')
  void formRefused({required TaskTitleError reason});

  /// A warning of lists, one of them of enums.
  @WarningLog('Tags {tags} refused for {errors}.')
  void tagsRefused({required List<String> tags, required List<TaskTitleError> errors});

  /// An error with its error and stack trace, and a default value.
  @ErrorLog('Sync of {count} tasks failed.')
  void syncFailed({int count = 1, Object? error, StackTrace? stackTrace});

  /// A fatal with an error only, and characters to escape.
  @FatalLog(r"Can't open the store at $HOME: {isEncrypted}.")
  void storeLost({required bool isEncrypted, Object? error});
}

/// A group with a name of its own and a tag that is not one of Dart.
@LogMessages(tag: 'task-sync', name: 'taskSyncing')
abstract final class TaskSyncLogs {
  /// A debug of nullable values.
  @DebugLog('Sync {ratio} of {total}.')
  void progress({required double? ratio, num? total, bool? isMetered});

  /// An info with no data.
  @InfoLog('Sync done.')
  void done();
}
