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

import 'package:fiber_log/gen/database/tables.g.dart';
import 'package:fiber_log/src/storage/value/run_id.dart';
import 'package:meta/meta.dart';

/// The entries written before a cutoff, given by `EntryDao.before`: nothing
/// is deleted until [delete] is called.
///
/// ```dart
/// final deleted = storage.entries.before(cutoff).delete(keep: current, limit: 1000);
/// ```
@internal
final class EntriesBefore {
  final LoganTables _tables;
  final DateTime _cutoff;

  /// The entries of `tables` written before `cutoff`.
  const EntriesBefore({required this._tables, required this._cutoff});

  /// Deletes up to [limit] of the entries, every one when [limit] is
  /// `null`, other than the ones of the run [keep], and returns how many it
  /// deleted.
  ///
  /// A pruning deletes a batch at a time so the app never waits long:
  /// fewer than [limit] deleted means none is left.
  int delete({required RunId keep, int? limit}) {
    final old = _tables.entries.where((entries) => entries.time.lt(_cutoff)..runId.neq(keep));
    return (limit == null ? old : old.limit(limit)).delete().orThrow();
  }
}
