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

import 'package:fiber_log/src/uncaught/uncaught_error_source.dart';
import 'package:meta/meta.dart';

/// An error nothing caught, as Logan received it, handed to each
/// `UncaughtErrorListener` of `Logan.uncaughtListeners`.
///
/// ```dart
/// void keepCrash(UncaughtError error) => crashes.add(error.error.runtimeType);
///
/// Logan.uncaughtListeners.add(keepCrash);
/// ```
@immutable
final class UncaughtError {
  /// What was thrown.
  final Object error;

  /// Where it was thrown, `null` when the handler was given none.
  final StackTrace? stackTrace;

  /// Which handler caught it.
  final UncaughtErrorSource source;

  /// The message of the log entry Logan writes for it, such as `Uncaught
  /// Flutter error while painting the cart.`
  final String message;

  /// The uncaught [error], thrown at [stackTrace], caught by the handler of
  /// [source] and written with [message].
  const UncaughtError({required this.error, required this.stackTrace, required this.source, required this.message});
}
