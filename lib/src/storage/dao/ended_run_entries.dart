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

/// The entries of the runs that ended before a cutoff, whatever their own
/// time, given by `EntryDao.runsEndedBefore`: nothing is deleted until
/// [delete] is called.
///
/// An entry a wrong clock dated in the future goes with its run.
///
/// ```dart
/// storage.entries.runsEndedBefore(cutoff).delete(keep: current);
/// ```
@internal
final class EndedRunEntries {
  final LoganTables _tables;
  final DateTime _cutoff;

  /// The entries of the runs of `tables` that ended before `cutoff`.
  const EndedRunEntries({required this._tables, required this._cutoff});

  /// Deletes the entries of those runs other than [keep], and returns how
  /// many it deleted.
  int delete({required RunId keep}) {
    final ended = _tables.runs.where((runs) => runs.endedAt.lt(_cutoff)..id.neq(keep)).select((runs) => runs.id).get();
    if (ended.isEmpty) return 0;
    return _tables.entries.where((entries) => entries.runId.isIn(ended)).delete().orThrow();
  }
}
