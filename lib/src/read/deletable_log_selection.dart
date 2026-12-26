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
import 'package:fiber_log/src/error/log_operation.dart';
import 'package:fiber_log/src/read/log_selection.dart';
import 'package:fiber_log/src/read/query/log_query.dart';
import 'package:fiber_log/src/session/with_current_session.dart';
import 'package:fiber_log/src/store/erasing/log_eraser.dart';
import 'package:meta/meta.dart';

/// The entries of `Logan.logs.all`, `Logan.logs.run(run)` or
/// `Logan.logs.before(cutoff)`: a [LogSelection] that can also be deleted.
///
/// ```dart
/// Logan.logs.all.delete();                // the "clear logs" of a log screen
/// Logan.logs.run(run).delete();           // one past run and its entries
/// Logan.logs.before(cutoff).delete();     // the entries older than cutoff
/// ```
///
/// The current run always stays, so the next entry is written to it. What
/// [delete] deletes is said by the selector that gave the selection.
final class DeletableLogSelection extends LogSelection {
  final int Function(LogEraser eraser) _delete;

  /// The entries of the query [query] gives, deleted through the eraser of
  /// the session by [delete].
  @internal
  DeletableLogSelection.internal({required LogQuery Function() query, required this._delete}) : super.internal(query);

  /// Deletes the entries, and returns how many entries it deleted.
  ///
  /// Throws a [LogException] of code `notInitialized` when Logan is not
  /// started, and `unavailable` when the logs cannot be deleted.
  int delete() => withCurrentSession(use: (session) => _delete(session.eraser), during: LogOperation.clear);
}
