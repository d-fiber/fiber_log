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
import 'package:fiber_log/src/read/page/log_cursor.dart';
import 'package:fiber_log/src/read/query/log_order.dart';
import 'package:fiber_log/src/read/query/log_query.dart';
import 'package:fiber_log/src/storage/search/entry_filter.dart';
import 'package:fiber_log/src/storage/value/log_id.dart';
import 'package:fiber_log/src/store/severity_ranks.dart';
import 'package:meta/meta.dart';

/// A [LogQuery] checked and turned into the [EntryFilter] the tables read.
///
/// The query speaks of severities, tags and an order; the tables store
/// ranks, tag names and ids. The query is checked once here, so a read that
/// cannot be answered throws before any SQL runs.
@internal
final class LogFilter {
  /// The query this filter reads.
  final LogQuery query;

  /// The conditions of [query] as the tables read them.
  final EntryFilter stored;

  /// The filter of [query], whose entries come after [after] in its order
  /// and were written after [newerThan], when they are given.
  ///
  /// Throws a [LogException] when [query] cannot be read: a negative
  /// limit or offset, or a [LogQuery.to] before its [LogQuery.from].
  factory LogFilter({required LogQuery query, LogCursor? after, LogId? newerThan}) {
    check(query);
    return LogFilter._(
      query: query,
      stored: EntryFilter(
        runs: query.runs?.toSet().toList(),
        from: query.from,
        to: query.to,
        minSeverity: query.minSeverity?.rank,
        severities: switch (query.severities) {
          final severities? => severities.map((severity) => severity.rank).toSet().toList(),
          null => null,
        },
        tags: switch (query.tags) {
          final tags? => tags.map((tag) => tag.name).toSet().toList(),
          null => null,
        },
        route: query.route,
        text: query.text,
        isFailed: query.isFailed,
        after: after?.last,
        newerThan: newerThan,
        isNewestFirst: query.order == LogOrder.newestFirst,
      ),
    );
  }

  const LogFilter._({required this.query, required this.stored});

  /// Throws a [LogException] when [query] cannot be read: a negative
  /// limit or offset, or a [LogQuery.to] before its [LogQuery.from].
  static void check(LogQuery query) {
    final limit = query.limit;
    if (limit != null && limit < 0) {
      throw LogException.invalidQuery('limit is $limit: give 0 or more, or leave it out for every entry.');
    }
    if (query.offset < 0) {
      throw LogException.invalidQuery('offset is ${query.offset}: give 0 or more.');
    }
    final from = query.from;
    final to = query.to;
    if (from != null && to != null && to.isBefore(from)) {
      throw LogException.invalidQuery(
        'the end $to is before the start $from: give an end at or after '
        'the start.',
      );
    }
  }
}
