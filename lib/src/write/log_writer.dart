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
import 'package:fiber_log/src/model/log_severity.dart';
import 'package:fiber_log/src/model/log_tag.dart';
import 'package:meta/meta.dart';

/// The log of a part of the app that writes only the messages of its
/// `@LogMessages` groups, such as the `log` of a provider.
///
/// It has no member of its own: the builder adds the getter of each group,
/// so `log.` offers `log.tasks`, `log.settings`, and nothing that writes a
/// free text. Each message is declared once, with its severity, its text and
/// its values, instead of being written inline:
///
/// ```dart
/// @LogMessages(tag: 'cart')
/// abstract final class CartLogs {
///   @InfoLog('Cart paid.')
///   void paid({required int items});
/// }
///
/// log.cart.paid(items: 3);
/// ```
///
/// A [LogWriter] is one too, so a service reaches the same groups with its
/// writer.
sealed class LogGroups {}

/// A logger held as a value, for code that receives its logger rather than
/// calling [Log] directly, such as a service, or code that imports only
/// `package:fiber_log/write.dart`.
///
/// Each entry gets [tag] unless it gives its own, so a part of the app can
/// keep one writer for all its entries:
///
/// ```dart
/// const LogWriter payments = LogWriter(AppTags.payment);
///
/// payments.info(message: 'Cart paid.');
/// payments.error(message: 'Payment refused.', error: error, stackTrace: stackTrace);
/// ```
///
/// A writer is also a [LogGroups], so the getters of the `@LogMessages`
/// groups work on it as on the log of a provider: `log.tasks.loaded(count: 3)`.
@immutable
final class LogWriter implements LogGroups {
  /// The tag of the entries that give none, `null` for no tag.
  final LogTag? tag;

  /// A writer whose entries get [tag] when they give none.
  const LogWriter([this.tag]);

  /// Writes a [LogSeverity.trace] entry.
  void trace({required String message, LogTag? tag, Map<String, Object?>? data}) =>
      Log.trace(message: message, tag: tag ?? this.tag, data: data);

  /// Writes a [LogSeverity.debug] entry.
  void debug({required String message, LogTag? tag, Map<String, Object?>? data}) =>
      Log.debug(message: message, tag: tag ?? this.tag, data: data);

  /// Writes a [LogSeverity.info] entry.
  void info({required String message, LogTag? tag, Map<String, Object?>? data}) =>
      Log.info(message: message, tag: tag ?? this.tag, data: data);

  /// Writes a [LogSeverity.warning] entry.
  void warning({
    required String message,
    Object? error,
    StackTrace? stackTrace,
    LogTag? tag,
    Map<String, Object?>? data,
  }) => Log.warning(message: message, error: error, stackTrace: stackTrace, tag: tag ?? this.tag, data: data);

  /// Writes a [LogSeverity.error] entry.
  void error({
    required String message,
    Object? error,
    StackTrace? stackTrace,
    LogTag? tag,
    Map<String, Object?>? data,
  }) => Log.error(message: message, error: error, stackTrace: stackTrace, tag: tag ?? this.tag, data: data);

  /// Writes a [LogSeverity.fatal] entry: the run then counts as crashed if
  /// it is its last one.
  void fatal({
    required String message,
    Object? error,
    StackTrace? stackTrace,
    LogTag? tag,
    Map<String, Object?>? data,
  }) => Log.fatal(message: message, error: error, stackTrace: stackTrace, tag: tag ?? this.tag, data: data);
}
