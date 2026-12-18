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
import 'package:fiber_log/src/session/current_session.dart';
import 'package:fiber_log/src/session/log_session.dart';
import 'package:meta/meta.dart';

/// What [use] gives from the session of the current run, its failures
/// thrown as a [LogException] that names the operation it was [during],
/// a read unless told otherwise.
///
/// Throws a [LogException] of code `LogErrorCode.notInitialized` before
/// `Logan.initialize()`.
@internal
T withCurrentSession<T>({required T Function(LogSession session) use, LogOperation during = LogOperation.read}) {
  final session = requireCurrentSession();
  try {
    return use(session);
  } on Object catch (failure, failureStack) {
    throwAsLogException(error: failure, stackTrace: failureStack, during: during);
  }
}
