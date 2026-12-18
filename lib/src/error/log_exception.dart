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

import 'package:fiber_log/src/error/log_error_code.dart';
import 'package:fiber_log/src/error/log_operation.dart';
import 'package:meta/meta.dart';

/// Why a call of Logan failed: the only exception Logan throws.
///
/// [code] tells the case, [message] says what happened and what to do, and
/// [cause] keeps what failed below Logan, to diagnose it. When
/// `Logan.initialize()` throws one, the entries wait in memory and a later
/// call tries again.
///
/// ```dart
/// try {
///   await Logan.initialize(
///     device: const LogDeviceSource.none(),
///     keepFor: const Duration(days: 3),
///   );
/// } on LogException catch (failure) {
///   runApp(MaterialApp(home: Scaffold(body: SelectableText(failure.message))));
///   return;
/// }
/// ```
final class LogException implements Exception {
  /// What went wrong.
  final LogErrorCode code;

  /// What happened, and what to do about it.
  final String message;

  /// What failed below Logan, `null` for a mistake in the use of Logan.
  final Object? cause;

  /// Where [cause] was thrown, `null` without a [cause].
  final StackTrace? causeStackTrace;

  const LogException._({required this.code, required this.message, this.cause, this.causeStackTrace});

  /// The exception of a read before `Logan.initialize()`, after
  /// `Logan.dispose()`, or while `Logan.initializeConsole()` only prints the
  /// entries.
  @internal
  const LogException.notInitialized()
    : this._(
        code: LogErrorCode.notInitialized,
        message:
            'Logan keeps no logs: await Logan.initialize() in main before '
            'runApp. Logan.initializeConsole() only prints them.',
      );

  /// The exception of the options that keep the entries for [keepFor].
  @internal
  LogException.invalidKeepFor(Duration keepFor)
    : this._(
        code: LogErrorCode.invalidKeepFor,
        message:
            'keepFor is $keepFor, but the entries have to be kept for some '
            'time: give it a positive duration, such as Duration(days: 7).',
      );

  /// The exception of a read whose query cannot be read, because of
  /// [problem].
  @internal
  LogException.invalidQuery(String problem)
    : this._(code: LogErrorCode.invalidQuery, message: 'This read of Logan.logs cannot run: $problem');

  /// The exception of a file of logs written where there is no file
  /// system, as in a browser.
  @internal
  const LogException.noFileSystem()
    : this._(
        code: LogErrorCode.noFileSystem,
        message:
            'This platform has no file system to write the logs to: share the '
            'JSON of Logan.logs.toJson() instead, as a download in a browser.',
      );

  /// The exception of an app built without the encryption of its logs,
  /// for [cause] thrown at [causeStackTrace].
  @internal
  const LogException.notEncrypted({required Object cause, required StackTrace causeStackTrace})
    : this._(
        code: LogErrorCode.notEncrypted,
        message:
            'This app cannot encrypt its logs. Add this to the pubspec.yaml of '
            'the app, then rebuild it:\n'
            '\n'
            'hooks:\n'
            '  user_defines:\n'
            '    sqlite3:\n'
            '      source: sqlite3mc\n',
        cause: cause,
        causeStackTrace: causeStackTrace,
      );

  /// The exception of a key store that refused the key, for [cause] thrown
  /// at [causeStackTrace].
  @internal
  const LogException.keyUnavailable({required Object cause, required StackTrace causeStackTrace})
    : this._(
        code: LogErrorCode.keyUnavailable,
        message:
            'The system refused the key that protects the logs, so they cannot '
            'be opened on this launch. On Linux, install libsecret and run a '
            'keyring. The entries wait in memory for the next try.',
        cause: cause,
        causeStackTrace: causeStackTrace,
      );

  /// The exception of logs written by a newer version of the app, for
  /// [cause] thrown at [causeStackTrace].
  @internal
  const LogException.newerVersion({required Object cause, required StackTrace causeStackTrace})
    : this._(
        code: LogErrorCode.newerVersion,
        message:
            'The logs on this device were written by a newer version of the '
            'app, which this version cannot read. Install the newer version '
            'again, or clear the data of the app.',
        cause: cause,
        causeStackTrace: causeStackTrace,
      );

  /// The exception of logs that failed [during] an operation, for [cause]
  /// thrown at [causeStackTrace].
  @internal
  LogException.unavailable({required Object cause, required StackTrace causeStackTrace, required LogOperation during})
    : this._(
        code: LogErrorCode.unavailable,
        message:
            'The logs could not ${during.failurePhrase} on this device. A later '
            'call tries again.',
        cause: cause,
        causeStackTrace: causeStackTrace,
      );

  @override
  String toString() => 'LogException(${code.name}): $message';
}
