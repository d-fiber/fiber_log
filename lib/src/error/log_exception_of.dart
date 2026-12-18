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

import 'package:fiber_database/fiber_database.dart';
import 'package:fiber_log/src/error/log_exception.dart';
import 'package:fiber_log/src/error/log_operation.dart';
import 'package:meta/meta.dart';

/// Throws [error], thrown at [stackTrace] [during] an operation of Logan,
/// as the [LogException] that tells the app what happened, so that no
/// error from below Logan reaches the app.
///
/// A [LogException] is thrown as it is.
@internal
Never throwAsLogException({required Object error, required StackTrace stackTrace, required LogOperation during}) =>
    Error.throwWithStackTrace(logExceptionOf(error: error, stackTrace: stackTrace, during: during), stackTrace);

/// The [LogException] that tells the app what happened when [error] was
/// thrown at [stackTrace] [during] an operation of Logan: [error] itself
/// when it is one.
@internal
LogException logExceptionOf({required Object error, required StackTrace stackTrace, required LogOperation during}) =>
    switch (error) {
      LogException() => error,
      DatabaseNotEncryptedError() => LogException.notEncrypted(cause: error, causeStackTrace: stackTrace),
      DatabaseKeyUnavailableError() => LogException.keyUnavailable(cause: error, causeStackTrace: stackTrace),
      DatabaseDowngradeError() => LogException.newerVersion(cause: error, causeStackTrace: stackTrace),
      _ => LogException.unavailable(cause: error, causeStackTrace: stackTrace, during: during),
    };
