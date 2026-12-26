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
import 'package:fiber_log/src/storage/dao/ended_run_entries.dart';
import 'package:fiber_log/src/storage/dao/entries_before.dart';
import 'package:fiber_log/src/storage/dao/entry_at_key.dart';
import 'package:fiber_log/src/storage/dao/entry_selection.dart';
import 'package:fiber_log/src/storage/dao/run_entries.dart';
import 'package:fiber_log/src/storage/search/entry_filter.dart';
import 'package:fiber_log/src/storage/search/folded_text_search.dart';
import 'package:fiber_log/src/storage/value/log_id.dart';
import 'package:fiber_log/src/storage/value/run_id.dart';
import 'package:meta/meta.dart';

/// The entries of the table `logan_entries`: written one at a time as the
/// app logs, then chosen by a selector and read, counted, searched or
/// deleted.
///
/// Each insert reuses the statement the table prepared once, so writing
/// many entries costs no parsing of SQL. A read joins each entry with its
/// context in the same query.
///
/// ```dart
/// final id = storage.entries.insert(draft);
/// final entry = storage.entries.key(id).get();
/// final page = storage.entries.all.get(limit: 100);
/// final errors = storage.entries.where(const EntryFilter(minSeverity: SeverityRank(4))).count();
/// storage.entries.run(run).delete();
/// ```
final class EntryDao {
  final LoganTables _tables;
  final FoldedTextSearch _search;

  /// The entries of [_tables], given by `LogStorage.entries`.
  @internal
  EntryDao(this._tables) : _search = FoldedTextSearch(_tables);

  /// Every entry, the newest first.
  EntrySelection get all => where(const EntryFilter());

  /// The entry [id].
  EntryAtKey key(LogId id) => EntryAtKey(tables: _tables, id: id);

  /// The entries [filter] keeps, in its order.
  EntrySelection where(EntryFilter filter) => EntrySelection(tables: _tables, search: _search, filter: filter);

  /// The entries of the run [run].
  RunEntries run(RunId run) => RunEntries(tables: _tables, run: run);

  /// The entries written before [cutoff].
  EntriesBefore before(DateTime cutoff) => EntriesBefore(tables: _tables, cutoff: cutoff);

  /// The entries of the runs that ended before [cutoff], whatever their
  /// own time.
  EndedRunEntries runsEndedBefore(DateTime cutoff) => EndedRunEntries(tables: _tables, cutoff: cutoff);

  /// Adds [draft], and returns the id of the entry, larger than every id
  /// still in the table.
  LogId insert(EntryRowDraft draft) => _tables.entries.insert(draft).orThrow().id;

  /// The id of the entry written last, `null` when there is none.
  LogId? lastId() => _tables.entries.all
      .order(column: (entries) => entries.id, isDescending: true)
      .select((entries) => entries.id)
      .first();
}
