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

/// A group of log messages, each written once with its severity and its
/// text, then called by name: the builder of fiber_log gives the group a
/// getter on the `log` writer and writes each of its methods.
///
/// Every entry of the group is written with [tag]. The getter is [name], or
/// [tag] when [name] is null, in lowerCamelCase, so `tag: 'task_sync'`
/// gives `log.taskSync`. Both are written in snake_case: lowercase letters,
/// digits and underscores, starting with a letter. The build refuses any
/// other form.
///
/// ```dart
/// part '../../gen/log/src/tasks/task_logs.g.dart';
///
/// @Log(tag: 'tasks')
/// abstract final class TaskLogs {
///   @InfoLog('{count} tasks loaded.')
///   void loaded({required int count});
///
///   @WarningLog('Task form refused.')
///   void formRefused({required TaskTitleError reason});
/// }
///
/// log.tasks.loaded(count: tasks.length);
/// ```
///
/// A message keeps all its parameters in the data of its entry, under
/// their names, and `{count}` in its text shows the value of `count`. A
/// parameter is a `String`, an `int`, a `double`, a `num`, a `bool`, an
/// enum, a `DateTime`, a `Duration`, an extension type of one of them, such
/// as `TaskId`, a `List` of one of them, or one of them nullable, and it is
/// named. A warning, an error or a fatal message
/// may also take `Object? error` and `StackTrace? stackTrace`, which the
/// entry keeps as its error rather than in its data.
final class Log {
  /// The tag of every entry of the group, in snake_case, such as `tasks` or
  /// `task_sync`.
  final String tag;

  /// The name of the group in snake_case, whose lowerCamelCase form is its
  /// getter on `log`, or null to take [tag]: `name: 'syncing'` gives
  /// `log.syncing`.
  final String? name;

  /// A group whose entries are written with [tag].
  const Log({required this.tag, this.name});
}

/// The severity and the text of a method of a [Log] group.
///
/// The text names the parameters it shows between braces, such as
/// `'{count} tasks loaded.'`.
sealed class LogMessage {
  /// The text of the entry, where `{name}` shows the value of the
  /// parameter `name`.
  final String template;

  const LogMessage(this.template);
}

/// A message written as a trace entry: the path the code took, step by
/// step.
///
/// ```dart
/// @TraceLog('Page {index} read.')
/// void pageRead({required int index});
/// ```
final class TraceLog extends LogMessage {
  /// A trace message of [template].
  const TraceLog(super.template);
}

/// A message written as a debug entry: what a developer needs while
/// writing the code.
///
/// ```dart
/// @DebugLog('Cache of {count} tasks built.')
/// void cacheBuilt({required int count});
/// ```
final class DebugLog extends LogMessage {
  /// A debug message of [template].
  const DebugLog(super.template);
}

/// A message written as an info entry: what the app did.
///
/// ```dart
/// @InfoLog('{count} tasks loaded.')
/// void loaded({required int count});
/// ```
final class InfoLog extends LogMessage {
  /// An info message of [template].
  const InfoLog(super.template);
}

/// A message written as a warning entry: something unexpected the app
/// recovered from. It may take `Object? error` and `StackTrace? stackTrace`.
///
/// ```dart
/// @WarningLog('Task form refused.')
/// void formRefused({required TaskTitleError reason});
/// ```
final class WarningLog extends LogMessage {
  /// A warning message of [template].
  const WarningLog(super.template);
}

/// A message written as an error entry: something that failed. It may take
/// `Object? error` and `StackTrace? stackTrace`.
///
/// ```dart
/// @ErrorLog('Sync of {count} tasks failed.')
/// void syncFailed({required int count, Object? error, StackTrace? stackTrace});
/// ```
final class ErrorLog extends LogMessage {
  /// An error message of [template].
  const ErrorLog(super.template);
}

/// A message written as a fatal entry: something the app cannot go on
/// after. It may take `Object? error` and `StackTrace? stackTrace`.
///
/// ```dart
/// @FatalLog('Database lost.')
/// void databaseLost({Object? error, StackTrace? stackTrace});
/// ```
final class FatalLog extends LogMessage {
  /// A fatal message of [template].
  const FatalLog(super.template);
}
