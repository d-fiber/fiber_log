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

import 'package:fiber_log/src/log.dart';
import 'package:fiber_log/src/model/log_tag.dart';
import 'package:meta/meta.dart';

/// The base of the class the builder writes for each `@LogMessages` group,
/// which writes the entries of its messages with the tag of the group.
///
/// It is never extended by hand: declare the group, and its generated part
/// extends it. Its methods are protected, so only that class writes:
///
/// ```dart
/// @LogMessages(tag: 'cart')
/// abstract final class CartLogs {
///   @InfoLog('Cart paid.')
///   void paid({required int items});
/// }
/// ```
@immutable
abstract base class LogGroupWriter {
  final String _tag;

  /// The writer of a group, whose entries get the tag of its
  /// `@LogMessages`, given here as its name.
  const LogGroupWriter(this._tag);

  /// Writes a trace entry of the group.
  @protected
  void writeTrace({required String message, Map<String, Object?>? data}) =>
      Log.trace(message: message, tag: LogTag(_tag), data: data);

  /// Writes a debug entry of the group.
  @protected
  void writeDebug({required String message, Map<String, Object?>? data}) =>
      Log.debug(message: message, tag: LogTag(_tag), data: data);

  /// Writes an info entry of the group.
  @protected
  void writeInfo({required String message, Map<String, Object?>? data}) =>
      Log.info(message: message, tag: LogTag(_tag), data: data);

  /// Writes a warning entry of the group.
  @protected
  void writeWarning({required String message, Object? error, StackTrace? stackTrace, Map<String, Object?>? data}) =>
      Log.warning(message: message, error: error, stackTrace: stackTrace, tag: LogTag(_tag), data: data);

  /// Writes an error entry of the group.
  @protected
  void writeError({required String message, Object? error, StackTrace? stackTrace, Map<String, Object?>? data}) =>
      Log.error(message: message, error: error, stackTrace: stackTrace, tag: LogTag(_tag), data: data);

  /// Writes a fatal entry of the group: the run then counts as crashed if
  /// it is its last one.
  @protected
  void writeFatal({required String message, Object? error, StackTrace? stackTrace, Map<String, Object?>? data}) =>
      Log.fatal(message: message, error: error, stackTrace: stackTrace, tag: LogTag(_tag), data: data);
}
