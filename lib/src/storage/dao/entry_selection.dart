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
import 'package:fiber_log/src/storage/dao/entry_tally.dart';
import 'package:fiber_log/src/storage/search/entries_where.dart';
import 'package:fiber_log/src/storage/search/entry_filter.dart';
import 'package:fiber_log/src/storage/search/folded_text_search.dart';
import 'package:fiber_log/src/storage/value/context_id.dart';
import 'package:meta/meta.dart';

/// The entries an [EntryFilter] keeps, given by `EntryDao.where` and
/// `EntryDao.all`: nothing is read until one of its operations is called.
///
/// [get] joins each entry with its context in the same query. A text
/// outside ASCII is searched in Dart, its case folded, before the other
/// operations read the entries it found.
///
/// ```dart
/// final errors = storage.entries.where(const EntryFilter(minSeverity: SeverityRank(4)));
/// final page = errors.get(limit: 100);
/// final total = errors.count();
/// storage.entries.all.delete();
/// ```
@internal
final class EntrySelection {
  final LoganTables _tables;
  final FoldedTextSearch _search;
  final EntryFilter _filter;

  /// The entries of `tables` that `filter` keeps, searched with `search`.
  const EntrySelection({required this._tables, required this._search, required this._filter});

  /// The entries, in the order of the filter, with their contexts, skipping
  /// [offset] of them and giving at most [limit], all of them when [limit]
  /// is `null`.
  List<EntryInContext> get({int? limit, int offset = 0}) {
    final routeContexts = _contextsOnRoute();
    final found = _search.find(
      filter: _filter,
      routeContexts: routeContexts,
      needed: limit == null ? null : offset + limit,
    );
    var query = _tables.entriesWithContexts;
    if (_filter.isFiltering) {
      query = query.where((first, second) {
        _filter.writeTo(entries: first, found: found);
        if (routeContexts != null) {
          second.id.isIn(routeContexts);
        }
      });
    }
    query = query.order(column: (first, _) => first.id, isDescending: _filter.isNewestFirst);
    if (limit != null) {
      query = query.limit(limit);
    }
    if (offset > 0) {
      query = query.offset(offset);
    }
    return query.get().map(EntryInContext.new).toList();
  }

  /// How many entries are selected.
  int count() => switch (_search.find(filter: _filter, routeContexts: _contextsOnRoute())) {
    final found? => found.length,
    null => _tables.entriesWhere(_conditions()).count(),
  };

  /// Whether an entry is selected, which stops at the first one found.
  bool exists() => switch (_search.find(filter: _filter, routeContexts: _contextsOnRoute(), needed: 1)) {
    final found? => found.isNotEmpty,
    null => _tables.entriesWhere(_conditions()).exists(),
  };

  /// The counts of the entries, by severity, by tag and by run, and how
  /// many carry an error.
  EntryTally tally() {
    final conditions = _conditions();
    final entries = _tables.entriesWhere(conditions);
    return EntryTally(
      bySeverity: entries.groupBy((entries) => entries.severity).count().get(),
      withError: _tables.entries.where((entries) => (conditions?.call(entries) ?? entries)..error.isNotNull()).count(),
      byTag: entries.groupBy((entries) => entries.tag).count().get(),
      byRun: entries.groupBy((entries) => entries.runId).count().get(),
    );
  }

  /// Deletes the entries, and returns how many it deleted.
  int delete() => _tables.entriesWhere(_conditions()).delete().orThrow();

  /// The conditions of the filter, `null` when it keeps every entry, with
  /// the contexts of its route and, for a text outside ASCII, every entry
  /// whose message holds it.
  Filter<EntryRowWhere>? _conditions() {
    if (!_filter.isFiltering) return null;
    final routeContexts = _contextsOnRoute();
    final found = _search.find(filter: _filter, routeContexts: routeContexts);
    return (entries) => _filter.writeTo(entries: entries, routeContexts: routeContexts, found: found);
  }

  /// The contexts of the route of the filter, `null` when it has none.
  List<ContextId>? _contextsOnRoute() => switch (_filter.route) {
    final route? => _tables.logQueries.contextsOnRoute(route),
    null => null,
  };
}
