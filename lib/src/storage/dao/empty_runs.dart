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

/// The runs that hold no entry, given by `RunDao.empty`: nothing is read
/// until [delete] is called.
///
/// ```dart
/// storage.runs.empty(keep: current, endedBefore: cutoff).delete();
/// ```
@internal
final class EmptyRuns {
  final LoganTables _tables;
  final RunId _keep;
  final DateTime? _endedBefore;

  /// The runs of `tables` other than `keep` that hold no entry, only those
  /// that ended before `endedBefore` when it is given.
  const EmptyRuns({required this._tables, required this._keep, required this._endedBefore});

  /// Deletes the runs with their contexts, and returns how many it deleted.
  int delete() {
    final endedBefore = _endedBefore;
    final candidates = _tables.runs
        .where((runs) {
          runs.id.neq(_keep);
          if (endedBefore != null) {
            runs.endedAt.lt(endedBefore);
          }
          return runs;
        })
        .select((runs) => runs.id)
        .get();
    final empty = candidates
        .where((run) => !_tables.entries.where((entries) => entries.runId.eq(run)).exists())
        .toList();
    if (empty.isEmpty) return 0;
    return _tables.runs.where((runs) => runs.id.isIn(empty)).delete().orThrow();
  }
}
