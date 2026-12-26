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
import 'package:fiber_log/gen/database/tables.g.dart';
import 'package:fiber_log/src/storage/dao/entry_in_context.dart';
import 'package:fiber_log/src/storage/search/entries_where.dart';
import 'package:fiber_log/src/storage/table/context_row.dart';
import 'package:fiber_log/src/storage/table/entry_row.dart';
import 'package:fiber_log/src/storage/value/run_id.dart';
import 'package:fiber_log/src/storage/value/severity_rank.dart';
import 'package:meta/meta.dart';

/// The entries of one run, given by `EntryDao.run`: nothing is read until
/// one of its operations is called.
///
/// ```dart
/// final entries = storage.entries.run(run);
/// final errors = entries.count(atLeast: const SeverityRank(4));
/// final last = entries.last();
/// entries.delete();
/// ```
@internal
final class RunEntries {
  final LoganTables _tables;
  final RunId _run;

  /// The entries of the run `run` in `tables`.
  const RunEntries({required this._tables, required this._run});

  /// The entry written last with its context, `null` when the run has
  /// none.
  EntryInContext? last() => switch (_tables.entriesWithContexts
      .where((first, _) => first.runId.eq(_run))
      .order(column: (first, _) => first.id, isDescending: true)
      .first()) {
    final Joined2<EntryRow, ContextRow> row => EntryInContext(row),
    null => null,
  };

  /// How many entries the run holds, only those of [atLeast] and more
  /// serious when it is given.
  int count({SeverityRank? atLeast}) => _tables.entries.where((entries) {
    entries.runId.eq(_run);
    if (atLeast != null) {
      entries.severity.gte(atLeast);
    }
    return entries;
  }).count();

  /// Deletes every entry of the run, and returns how many it deleted.
  int delete() => _tables.entries.where((entries) => entries.runId.eq(_run)).delete().orThrow();
}
