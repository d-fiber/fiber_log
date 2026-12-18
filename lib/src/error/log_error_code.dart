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

/// What went wrong in a `LogException`, for an app that reacts to each
/// case:
///
/// ```dart
/// switch (failure.code) {
///   case LogErrorCode.keyUnavailable || LogErrorCode.unavailable:
///     showLogsUnavailable();
///   case _:
///     throw failure;
/// }
/// ```
enum LogErrorCode {
  /// The logs were read before `Logan.initialize()` completed, after
  /// `Logan.dispose()`, or while `Logan.initializeConsole()` only prints them.
  notInitialized,

  /// `keepFor` was zero or negative, which would delete every entry as soon
  /// as it is written.
  invalidKeepFor,

  /// A read of `Logan.logs` was given a query it cannot run: a negative
  /// count, limit, offset or page size, or an end before its start.
  invalidQuery,

  /// A file of logs was asked for where there is no file system, as in a
  /// browser.
  noFileSystem,

  /// The app is built without the encryption of its logs: its pubspec
  /// misses the `hooks` block given in the message.
  notEncrypted,

  /// The key store of the system refused the key that protects the logs,
  /// so they cannot be opened on this launch.
  keyUnavailable,

  /// The logs on the device were written by a newer version of the app,
  /// which this version cannot read, as after a downgrade.
  newerVersion,

  /// The logs could not be opened, read or written for another reason: a
  /// damaged, locked or read-only file, a full disk, a file of logs that
  /// cannot be written.
  unavailable,
}
