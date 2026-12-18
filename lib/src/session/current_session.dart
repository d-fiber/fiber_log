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
import 'package:fiber_log/src/session/log_session.dart';
import 'package:fiber_observable/fiber_observable.dart';
import 'package:meta/meta.dart';

LogSession? _currentSession;
bool _isConsoleOnly = false;
final ObservableBoolean _isSessionCurrent = ObservableBoolean();

/// The session of the current run, `null` before `Logan.initialize()` and
/// after `Logan.dispose()`.
///
/// `Logan` starts and ends it, and `Logan.logs` reads through it, so that
/// the reads never import `Logan` back.
@internal
LogSession? get currentSession => _currentSession;

@internal
set currentSession(LogSession? session) {
  _currentSession = session;
  _isSessionCurrent.value = session != null || _isConsoleOnly;
}

/// Whether Logan is started with `Logan.initializeConsole()`: it prints the
/// entries and keeps the last ones in memory, without a session.
@internal
bool get isConsoleOnly => _isConsoleOnly;

@internal
set isConsoleOnly(bool isConsoleOnly) {
  _isConsoleOnly = isConsoleOnly;
  _isSessionCurrent.value = _currentSession != null || isConsoleOnly;
}

/// Whether a session is current or Logan prints to the console only, now and
/// as it changes, set with [currentSession] and [isConsoleOnly] so that it
/// never tells otherwise: `Logan.isInitialized`.
@internal
final Observable<bool> isSessionCurrent = _isSessionCurrent.observable();

/// The session of the current run.
///
/// Throws a [LogException] of code `LogErrorCode.notInitialized` before
/// `Logan.initialize()` and after `Logan.dispose()`.
@internal
LogSession requireCurrentSession() => currentSession ?? (throw const LogException.notInitialized());
