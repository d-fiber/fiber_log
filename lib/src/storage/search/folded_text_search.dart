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
import 'package:fiber_log/src/storage/search/entry_filter.dart';
import 'package:fiber_log/src/storage/table/entry_row.dart';
import 'package:fiber_log/src/storage/value/context_id.dart';
import 'package:fiber_log/src/storage/value/log_id.dart';
import 'package:meta/meta.dart';

/// The search of a text outside ASCII in the messages of the entries,
/// ignoring case.
///
/// The database lowers the case of ASCII letters only, so `ÉTÉ` would never
/// find `été` there: the messages of the entries that meet the other
/// conditions are read and folded in Dart by [EntryFilter.fold].
@internal
final class FoldedTextSearch {
  /// How many messages are read at a time at most.
  static const int batchSize = 2000;
  final LoganTables _tables;

  /// A search in [_tables].
  const FoldedTextSearch(this._tables);

  /// The entries [filter] matches whose message holds its folded text, in
  /// the order of [filter], `null` when its text is plain ASCII, which the
  /// database matches on its own.
  ///
  /// [routeContexts] holds the contexts of the route of [filter], `null` without
  /// a route. With [needed], the search stops once [needed] entries are
  /// found, reading the messages by growing batches.
  List<LogId>? find({required EntryFilter filter, required List<ContextId>? routeContexts, int? needed}) {
    final text = filter.foldedText;
    if (text == null) return null;
    final found = <LogId>[];
    var size = needed?.clamp(1, batchSize);
    LogId? last;
    while (needed == null || found.length < needed) {
      final batch = _messages(filter: filter, routeContexts: routeContexts, after: last, limit: size);
      for (final row in batch) {
        if (EntryFilter.fold(row.second).contains(text)) {
          found.add(row.first);
          if (found.length == needed) break;
        }
      }
      if (size == null || batch.length < size) break;
      last = batch.last.first;
      size = (size * 2).clamp(1, batchSize);
    }
    return found;
  }

  /// The ids and the messages of the entries [filter] matches beside its
  /// folded text, in its order, after the entry [after] when it is given,
  /// at most [limit] of them when it is given.
  List<Selected2<LogId, String>> _messages({
    required EntryFilter filter,
    required List<ContextId>? routeContexts,
    required LogId? after,
    required int? limit,
  }) {
    final entries = _tables.entries;
    if (!filter.isFilteringBesideFoldedText && after == null) {
      return _read(
        query: entries.order(column: (entries) => entries.id, isDescending: filter.isNewestFirst),
        limit: limit,
      );
    }
    final filtered = entries.where((entries) {
      filter.writeTo(entries: entries, routeContexts: routeContexts);
      if (after != null) {
        filter.isNewestFirst ? entries.id.lt(after) : entries.id.gt(after);
      }
      return entries;
    });
    return _read(
      query: filtered.order(column: (entries) => entries.id, isDescending: filter.isNewestFirst),
      limit: limit,
    );
  }

  /// The ids and the messages [query] reads, at most [limit] of them when
  /// it is given.
  static List<Selected2<LogId, String>> _read<Q extends QueryBase<EntryRow, EntryRowWhere, EntryRowUpdates, Q>>({
    required Q query,
    required int? limit,
  }) => (limit == null ? query : query.limit(limit))
      .select2(first: (entries) => entries.id, second: (entries) => entries.message)
      .get();
}
