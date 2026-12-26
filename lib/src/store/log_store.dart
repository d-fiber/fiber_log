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
import 'package:fiber_log/src/feed/log_feed.dart';
import 'package:fiber_log/src/model/log_context.dart';
import 'package:fiber_log/src/model/log_entry.dart';
import 'package:fiber_log/src/model/log_run.dart';
import 'package:fiber_log/src/storage/log_storage.dart';
import 'package:fiber_log/src/storage/value/context_id.dart';
import 'package:fiber_log/src/storage/value/log_id.dart';
import 'package:fiber_log/src/storage/value/run_ending.dart';
import 'package:fiber_log/src/storage/value/run_id.dart';
import 'package:fiber_log/src/storage/value/stored_json.dart';
import 'package:fiber_log/src/store/rows/entry_row_conversion.dart';
import 'package:fiber_log/src/store/rows/run_ending_after.dart';
import 'package:fiber_log/src/store/rows/run_row_conversion.dart';
import 'package:fiber_log/src/store/severity_ranks.dart';
import 'package:fiber_log/src/write/entry_draft.dart';
import 'package:meta/meta.dart';

/// The writes of the runs, their contexts and their entries to the tables
/// of Logan.
///
/// Every write is synchronous, so an entry is stored when the call that
/// logs it returns, even if the app stops right after. Each entry written
/// is told to [feed], for the streams of `Logan.logs`.
@internal
final class LogStore {
  final LogStorage _storage;

  /// What tells the streams of `Logan.logs` that entries were written or
  /// deleted.
  final LogFeed feed = LogFeed();

  /// The store of [_storage].
  LogStore(this._storage);

  /// Adds [run], the run of this launch.
  void startRun(LogRun run) => _storage.runs.insert(run.toRow());

  /// Replaces the app and the device of the run [run], once the platform
  /// has described them, and tells [feed] that the runs changed.
  void describeRun(LogRun run) {
    final row = run.toRow();
    _storage.runs.describe(run: run.id, app: row.app, device: row.device);
    feed.runsChanged();
  }

  /// Ends the run [run] with [ending] at [endedAt].
  void endRun({required RunId run, required RunEnding ending, required DateTime endedAt}) =>
      _storage.runs.end(run: run, ending: ending, endedAt: endedAt);

  /// Adds [context] to the run [run], and returns its id for the entries
  /// written in it.
  ContextId insertContext({required RunId run, required LogContext context}) =>
      _storage.contexts.insert(run: run, json: StoredJson.of(context.toJson()).text);

  /// Adds [draft] to the run [run], written in the context [context], and
  /// returns the id of the entry.
  LogId insertEntry({required EntryDraft draft, required RunId run, required ContextId context}) {
    final id = _storage.entries.insert(
      EntryRowDraft(
        runId: run,
        contextId: context,
        time: draft.time,
        elapsed: draft.elapsed,
        severity: draft.severity.rank,
        tag: draft.tag?.name,
        message: draft.message,
        error: switch (draft.error) {
          final error? => StoredJson.of(error.toJson()).text,
          null => null,
        },
        data: draft.data,
      ),
    );
    feed.written();
    return id;
  }

  /// Ends every run still marked running other than [currentRun], as its
  /// last entry tells, at the time of that entry, or as stopped in the
  /// foreground at its start when it has none.
  void settleUnfinished(RunId currentRun) {
    for (final run in _storage.runs.unfinished(currentRun).get()) {
      switch (_lastEntryOf(run.id)) {
        case final last?:
          endRun(run: run.id, ending: runEndingAfter(last), endedAt: last.time);
        case null:
          endRun(run: run.id, ending: RunEnding.stoppedInForeground, endedAt: run.startedAt);
      }
    }
  }

  /// The id of the run launched before [currentRun], `null` on the first
  /// launch.
  RunId? previousRunId(RunId currentRun) => _storage.runs.previous(currentRun);

  /// Closes [feed]. The tables are disposed of by the session.
  void close() => feed.close();

  /// The entry written last in the run [run], `null` when it has none.
  LogEntry? _lastEntryOf(RunId run) => switch (_storage.entries.run(run).last()) {
    final row? => row.entry.toEntry(row.context.toContext()),
    null => null,
  };
}
