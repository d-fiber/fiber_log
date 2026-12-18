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
import 'package:fiber_log/src/model/log_entry.dart';
import 'package:fiber_log/src/read/log_observable.dart';
import 'package:fiber_log/src/read/query/log_query.dart';
import 'package:fiber_log/src/read/result_equality.dart';
import 'package:fiber_log/src/read/summary/log_statistics.dart';
import 'package:fiber_log/src/session/with_current_session.dart';
import 'package:fiber_log/src/store/reading/log_filter.dart';
import 'package:fiber_log/src/store/reading/log_reader.dart';
import 'package:meta/meta.dart';

/// The entries of one query, such as `Logan.logs.tagged(AppTags.sync)`: a
/// read of the entries themselves, with the reads of their [count],
/// whether one [isExisting], and their [statistics].
///
/// ```dart
/// final sync = Logan.logs.tagged(AppTags.sync);
/// final entries = sync.value;
/// final count = sync.count.value;
/// sync.exists.stream.listen((any) => print(any ? 'synced' : 'never'));
/// ```
///
/// [value] gives the entries in the order of the query, from its offset and
/// up to its limit. [count], [isExisting] and [statistics] read its filters,
/// not its order, limit and offset.
final class LogSelection extends LogObservable<List<LogEntry>> {
  final LogQuery Function() _query;

  /// The entries of the query [query] gives when it is read, which can
  /// depend on the current run.
  @internal
  LogSelection.internal(LogQuery Function() query)
    : _query = query,
      super.internal(
        read: () => _entriesOf(query()),
        same: (previous, next) => sameEntries(previous: previous, next: next),
        relevantTo: query,
      );

  /// How many entries match, whatever the limit and the offset.
  LogObservable<int> get count => _readOfFilter((reader, filter) => reader.count(filter));

  /// Whether an entry matches, whatever the limit and the offset.
  LogObservable<bool> get isExisting => _readOfFilter((reader, filter) => reader.exists(filter));

  /// How many entries match, in all and by severity, by tag and by run,
  /// whatever the order, the limit and the offset.
  LogObservable<LogStatistics> get statistics => _readOfFilter((reader, filter) => reader.statistics(filter));

  /// A read of what [read] gives for the filter of the query.
  LogObservable<T> _readOfFilter<T>(_FilterRead<T> read) => LogObservable.internal(
    read: () => _readFiltered(query: _query(), read: read),
    relevantTo: _query,
  );

  /// The entries of [query], in its order, from its offset and up to its
  /// limit.
  static List<LogEntry> _entriesOf(LogQuery query) => _readFiltered(
    query: query,
    read: (reader, filter) => reader.entries(filter: filter, limit: query.limit, offset: query.offset),
  );

  /// What [read] gives for the filter of [query].
  ///
  /// Throws a [LogException] of code `invalidQuery` when [query] cannot
  /// run, before it looks for the session.
  static T _readFiltered<T>({required LogQuery query, required _FilterRead<T> read}) {
    final filter = LogFilter(query: query);
    return withCurrentSession(use: (session) => read(session.reader, filter));
  }
}

/// A read of the entries [filter] keeps, through [reader].
typedef _FilterRead<T> = T Function(LogReader reader, LogFilter filter);
