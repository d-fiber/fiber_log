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
import 'package:fiber_log/src/model/log_context.dart';
import 'package:fiber_log/src/model/log_entry.dart';
import 'package:fiber_log/src/model/log_run.dart';
import 'package:fiber_log/src/model/log_severity.dart';
import 'package:fiber_log/src/model/log_tag.dart';
import 'package:fiber_log/src/read/summary/log_run_summary.dart';
import 'package:fiber_log/src/read/summary/log_statistics.dart';
import 'package:fiber_log/src/storage/log_storage.dart';
import 'package:fiber_log/src/storage/table/run_row.dart';
import 'package:fiber_log/src/storage/value/context_id.dart';
import 'package:fiber_log/src/storage/value/log_id.dart';
import 'package:fiber_log/src/storage/value/run_id.dart';
import 'package:fiber_log/src/storage/value/severity_rank.dart';
import 'package:fiber_log/src/store/reading/log_filter.dart';
import 'package:fiber_log/src/store/rows/entry_row_conversion.dart';
import 'package:fiber_log/src/store/rows/run_row_conversion.dart';
import 'package:fiber_log/src/store/severity_ranks.dart';
import 'package:meta/meta.dart';

/// The reads of the runs and the entries from the tables of Logan, turned
/// into the models of `Logan.logs`.
@internal
final class LogReader {
  static final SeverityRank _errorRank = LogSeverity.error.rank;
  final LogStorage _storage;

  /// The reader of [_storage].
  const LogReader(this._storage);

  /// The entry [id], `null` when there is none.
  LogEntry? entry(LogId id) => switch (_storage.entries.key(id).get()) {
    final row? => row.entry.toEntry(row.context.toContext()),
    null => null,
  };

  /// The entries [filter] matches, in its order, skipping [offset] of them
  /// and giving at most [limit], all of them when [limit] is `null`.
  ///
  /// The entries written in one context share one [LogContext], read once.
  List<LogEntry> entries({required LogFilter filter, required int? limit, required int offset}) {
    final contexts = <ContextId, LogContext>{};
    return _storage.entries
        .where(filter.stored)
        .get(limit: limit, offset: offset)
        .map((row) => row.entry.toEntry(contexts.putIfAbsent(row.context.id, row.context.toContext)))
        .toList();
  }

  /// How many entries [filter] matches.
  int count(LogFilter filter) => _storage.entries.where(filter.stored).count();

  /// Whether [filter] matches an entry.
  bool exists(LogFilter filter) => _storage.entries.where(filter.stored).exists();

  /// The id of the entry written last, `null` when there is none.
  LogId? lastId() => _storage.entries.lastId();

  /// Every run, the latest launched first, with how many entries it holds.
  List<LogRunSummary> runSummaries() => _storage.runs.latest().map(_summaryOf).toList();

  /// The run [run] with how many entries it holds, `null` when there is
  /// none.
  LogRunSummary? runSummary(RunId run) => switch (_storage.runs.key(run).get()) {
    final row? => _summaryOf(row),
    null => null,
  };

  /// Every run, the latest launched first, without their counts.
  List<LogRun> plainRuns() => _storage.runs.latest().map((row) => row.toRun()).toList();

  /// The counts of the entries [filter] matches.
  LogStatistics statistics(LogFilter filter) {
    final tally = _storage.entries.where(filter.stored).tally();
    final bySeverity = {for (final severity in LogSeverity.values) severity: 0};
    var total = 0;
    for (final group in tally.bySeverity) {
      final severity = group.key.severity;
      bySeverity[severity] = (bySeverity[severity] ?? 0) + group.value;
      total += group.value;
    }
    final tags = [...tally.byTag]..sort(_byCountThenTag);
    final byTag = <LogTag, int>{};
    var untagged = 0;
    for (final group in tags) {
      switch (group.key) {
        case final String name:
          byTag[LogTag(name)] = group.value;
        case null:
          untagged = group.value;
      }
    }
    final perRun = {for (final group in tally.byRun) group.key: group.value};
    return LogStatistics(
      total: total,
      withError: tally.withError,
      untagged: untagged,
      bySeverity: Map.unmodifiable(bySeverity),
      byTag: Map.unmodifiable(byTag),
      byRun: Map.unmodifiable({
        for (final run in _storage.runs.latest())
          if (perRun[run.id] case final count?) run.id: count,
      }),
    );
  }

  /// The run of [row] with how many entries it holds.
  LogRunSummary _summaryOf(RunRow row) => LogRunSummary(
    run: row.toRun(),
    entryCount: _storage.entries.run(row.id).count(),
    errorCount: _storage.entries.run(row.id).count(atLeast: _errorRank),
  );

  static int _byCountThenTag(Group<String?, int> first, Group<String?, int> second) {
    final byCount = second.value.compareTo(first.value);
    if (byCount != 0) return byCount;
    return (first.key ?? '').compareTo(second.key ?? '');
  }
}
