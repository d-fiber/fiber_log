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

import 'package:fiber_log/src/error/log_exception.dart';
import 'package:fiber_log/src/error/log_exception_of.dart';
import 'package:fiber_log/src/error/log_operation.dart';
import 'package:fiber_log/src/feed/listeners/read_changes.dart';
import 'package:fiber_log/src/read/query/log_query.dart';
import 'package:fiber_observable/fiber_observable.dart';
import 'package:meta/meta.dart';

/// One read of the logs, such as `Logan.logs.latest(20)`: its result now
/// with [value], or as it changes with [stream].
///
/// ```dart
/// final latest = Logan.logs.latest(20).value;
/// Logan.logs.count.stream.listen((count) => print('$count entries'));
/// ```
///
/// Keep a read and use it as often as needed: each [value] reads the logs
/// again, and [stream] can have any number of listeners. A screen builds its
/// first state from [value] and follows [stream].
///
/// [value] throws a [LogException] of code
/// `LogErrorCode.notInitialized` when Logan is not started,
/// `invalidQuery` for a query it cannot run, and `unavailable` when the logs
/// cannot be read.
///
/// [stream] gives the result when listened to, then again each time a
/// write or a deletion changes it. A failed read comes as a
/// [LogException] error and the stream goes on. When Logan is not
/// started, it emits the `notInitialized` error and ends; `Logan.dispose()`
/// ends it too.
base class LogObservable<T> extends ComputedObservable<T> {
  /// A read of [read], whose results [same] compares (`==` when left out),
  /// refreshed only by changes to the entries [relevantTo] matches when
  /// given.
  @internal
  LogObservable.internal({required T Function() read, ObservableEquality<T>? same, LogQuery Function()? relevantTo})
    : super(read: () => _readAsLog(read), changes: () => readChanges(relevantTo), same: same);

  /// What [read] gives, its failures thrown as a [LogException].
  static T _readAsLog<T>(T Function() read) {
    try {
      return read();
    } on Object catch (failure, failureStack) {
      throwAsLogException(error: failure, stackTrace: failureStack, during: LogOperation.read);
    }
  }
}
