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
import 'package:fiber_log/src/storage/dao/entries_where.dart';
import 'package:fiber_log/src/storage/dao/entry_in_context.dart';
import 'package:fiber_log/src/storage/dao/entry_tally.dart';
import 'package:fiber_log/src/storage/search/entry_filter.dart';
import 'package:fiber_log/src/storage/search/folded_text_search.dart';
import 'package:fiber_log/src/storage/table/context_row.dart';
import 'package:fiber_log/src/storage/table/entry_row.dart';
import 'package:fiber_log/src/storage/value/context_id.dart';
import 'package:fiber_log/src/storage/value/log_id.dart';
import 'package:fiber_log/src/storage/value/run_id.dart';
import 'package:fiber_log/src/storage/value/severity_rank.dart';
import 'package:meta/meta.dart';

/// The entries of the table `logan_entries`: written one at a time as the
/// app logs, then read, counted, searched and deleted by an [EntryFilter].
///
/// Each insert reuses the statement the table prepared once, so writing
/// many entries costs no parsing of SQL. A read joins each entry with its
/// context in the same query, and gives them as [EntryInContext].
///
/// ```dart
/// final id = storage.entries.insert(draft);
/// final page = storage.entries.read(const EntryFilter(), limit: 100);
/// final errors = storage.entries.count(
///   const EntryFilter(minSeverity: SeverityRank(4)),
/// );
/// ```
final class EntryDao {
  final LoganTables _tables;
  final FoldedTextSearch _search;

  /// The entries of [_tables], given by `LogStorage.entries`.
  @internal
  EntryDao(this._tables) : _search = FoldedTextSearch(_tables);

  /// Adds [draft], and returns the id of the entry, larger than every id
  /// still in the table.
  LogId insert(EntryRowDraft draft) => _tables.entries.insert(draft).orThrow().id;

  /// The entry [id] with its context, `null` when there is none.
  EntryInContext? find(LogId id) => switch (_withContexts.where((first, second) => first.id.eq(id)).first()) {
    final Joined2<EntryRow, ContextRow> row => EntryInContext(row),
    null => null,
  };

  /// The entries [filter] keeps, in its order, with their contexts,
  /// skipping [offset] of them and giving at most [limit], all of them
  /// when [limit] is `null`.
  List<EntryInContext> read(EntryFilter filter, {int? limit, int offset = 0}) {
    final onRoute = _contextsOn(filter);
    final found = _search.find(filter: filter, onRoute: onRoute, needed: limit == null ? null : offset + limit);
    var query = _withContexts;
    if (filter.isFiltering) {
      query = query.where((first, second) {
        filter.writeTo(entries: first, found: found);
        if (onRoute != null) {
          second.id.isIn(onRoute);
        }
      });
    }
    query = query.order(column: (first, second) => first.id, isDescending: filter.isNewestFirst);
    if (limit != null) {
      query = query.limit(limit);
    }
    if (offset > 0) {
      query = query.offset(offset);
    }
    return [for (final row in query.get()) EntryInContext(row)];
  }

  /// How many entries [filter] keeps.
  int count(EntryFilter filter) => switch (_search.find(filter: filter, onRoute: _contextsOn(filter))) {
    final found? => found.length,
    null => _tables.entriesWhere(_conditionsOf(filter)).count(),
  };

  /// Whether [filter] keeps an entry, which stops at the first one found.
  bool exists(EntryFilter filter) => switch (_search.find(filter: filter, onRoute: _contextsOn(filter), needed: 1)) {
    final found? => found.isNotEmpty,
    null => _tables.entriesWhere(_conditionsOf(filter)).exists(),
  };

  /// The id of the entry written last, `null` when there is none.
  LogId? lastId() => _tables.entries.all
      .order(column: (entries) => entries.id, isDescending: true)
      .select((entries) => entries.id)
      .first();

  /// The entry written last in the run [run] with its context, `null` when
  /// the run has none.
  EntryInContext? lastOf(RunId run) => switch (_withContexts
      .where((first, second) => first.runId.eq(run))
      .order(column: (first, second) => first.id, isDescending: true)
      .first()) {
    final Joined2<EntryRow, ContextRow> row => EntryInContext(row),
    null => null,
  };

  /// How many entries the run [run] holds, only those of [atLeast] and
  /// more serious when it is given.
  int countIn(RunId run, {SeverityRank? atLeast}) => _tables.entries.where((entries) {
    entries.runId.eq(run);
    if (atLeast != null) {
      entries.severity.gte(atLeast);
    }
    return entries;
  }).count();

  /// The counts of the entries [filter] keeps, by severity, by tag and by
  /// run, and how many carry an error.
  EntryTally tally(EntryFilter filter) {
    final conditions = _conditionsOf(filter);
    final entries = _tables.entriesWhere(conditions);
    return EntryTally(
      bySeverity: entries.groupBy((entries) => entries.severity).count().get(),
      withError: _tables.entries.where((entries) => (conditions?.call(entries) ?? entries)..error.isNotNull()).count(),
      byTag: entries.groupBy((entries) => entries.tag).count().get(),
      byRun: entries.groupBy((entries) => entries.runId).count().get(),
    );
  }

  /// Deletes up to [limit] entries written before [cutoff], every one when
  /// [limit] is `null`, other than the ones of the run [keep], and returns
  /// how many it deleted.
  ///
  /// A pruning deletes a batch at a time so the app never waits long:
  /// fewer than [limit] deleted means none is left.
  int deleteBefore({required DateTime cutoff, required RunId keep, int? limit}) {
    final old = _tables.entries.where((entries) => entries.time.lt(cutoff)..runId.neq(keep));
    return (limit == null ? old : old.limit(limit)).delete().orThrow();
  }

  /// Deletes every entry, and returns how many it deleted.
  int deleteAll() => _tables.entries.all.entireTable().delete().orThrow();

  /// Deletes the entries of the runs other than [keep] that ended before
  /// [cutoff], whatever their own time, and returns how many it deleted:
  /// an entry a wrong clock dated in the future goes with its run.
  int deleteOfRunsEndedBefore({required DateTime cutoff, required RunId keep}) {
    final ended = _tables.runs.where((runs) => runs.endedAt.lt(cutoff)..id.neq(keep)).select((runs) => runs.id).get();
    if (ended.isEmpty) return 0;
    return _tables.entries.where((entries) => entries.runId.isIn(ended)).delete().orThrow();
  }

  /// Deletes every entry of the run [run], and returns how many it deleted.
  int deleteRun(RunId run) => _tables.entries.where((entries) => entries.runId.eq(run)).delete().orThrow();

  /// The entries side by side with the context each one was written in.
  JoinQuery2<EntryRow, EntryRowWhere, ContextRow, ContextRowWhere> get _withContexts =>
      _tables.entries.join(other: _tables.contexts, on: (first, second) => first.contextId.eqColumn(second.id));

  /// The conditions of [filter], `null` when it keeps every entry, with
  /// the contexts of its route and, for a text outside ASCII, every entry
  /// whose message holds it.
  Filter<EntryRowWhere>? _conditionsOf(EntryFilter filter) {
    if (!filter.isFiltering) return null;
    final onRoute = _contextsOn(filter);
    final found = _search.find(filter: filter, onRoute: onRoute);
    return (entries) => filter.writeTo(entries: entries, onRoute: onRoute, found: found);
  }

  /// The contexts of the route of [filter], `null` when it has none.
  List<ContextId>? _contextsOn(EntryFilter filter) => switch (filter.route) {
    final route? => _tables.logQueries.contextsOnRoute(route),
    null => null,
  };
}
