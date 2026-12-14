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
import 'package:fiber_log/src/storage/table/run_row.dart';
import 'package:fiber_log/src/storage/value/run_ending.dart';
import 'package:fiber_log/src/storage/value/run_id.dart';
import 'package:meta/meta.dart';

/// The runs of the table `logan_runs`: one row per launch of the app, with
/// how it ended.
///
/// A run is added when the app starts, described once the platform has
/// answered, and ended when the app is disposed or at the next launch.
/// Deleting a run deletes its contexts and its entries with it.
///
/// ```dart
/// storage.runs.insert(row);
/// storage.runs.end(run: row.id, ending: RunEnding.closed, endedAt: now);
/// final runs = storage.runs.latest();
/// ```
final class RunDao {
  final LoganTables _tables;

  /// The runs of [_tables], given by `LogStorage.runs`.
  @internal
  const RunDao(this._tables);

  /// Adds [row].
  ///
  /// Throws a [DatabaseWriteRejectedError] when a run with the same id
  /// exists.
  void insert(RunRow row) => _tables.runs.insert(row).orThrow();

  /// Replaces the [app] and the [device] of the run [run], each the JSON
  /// the platform described.
  void describe({required RunId run, required String app, required String device}) =>
      _where(run).update((runs) => runs.app(app)..device(device)).orThrow();

  /// Ends the run [run] with [ending] at [endedAt].
  void end({required RunId run, required RunEnding ending, required DateTime endedAt}) =>
      _where(run).update((runs) => runs.ending(ending)..endedAt(endedAt)).orThrow();

  /// The runs still marked [RunEnding.running] other than [except]: the
  /// ones the system stopped before they could end.
  List<RunRow> unfinished({required RunId except}) =>
      _tables.runs.where((runs) => runs.ending.eq(RunEnding.running)..id.neq(except)).get();

  /// The run launched last other than [current], `null` when there is
  /// none: at launch, the run before [current].
  RunId? before(RunId current) => _tables.logQueries.runBefore(current);

  /// Every run, the latest launched first.
  List<RunRow> latest() => _tables.logQueries.latestRuns();

  /// The run [run], `null` when there is none.
  RunRow? find(RunId run) => _tables.runs.find(run);

  /// Deletes the runs other than [keep] that hold no entry, with their
  /// contexts, and returns how many it deleted.
  ///
  /// With [endedBefore], only the runs that ended before it go: a run that
  /// ended later may still be read by the user, even empty.
  int deleteEmpty({required RunId keep, DateTime? endedBefore}) {
    final candidates = _tables.runs
        .where((runs) {
          runs.id.neq(keep);
          if (endedBefore != null) {
            runs.endedAt.lt(endedBefore);
          }
          return runs;
        })
        .select((runs) => runs.id)
        .get();
    final empty = [
      for (final run in candidates)
        if (!_tables.entries.where((entries) => entries.runId.eq(run)).exists()) run,
    ];
    if (empty.isEmpty) return 0;
    return _tables.runs.where((runs) => runs.id.isIn(empty)).delete().orThrow();
  }

  /// Deletes the run [run] with its contexts and its entries, and returns
  /// how many runs it deleted, 0 when there was none.
  int delete(RunId run) => _where(run).delete().orThrow();

  FilteredQuery<RunRow, RunRowWhere, RunRowUpdates> _where(RunId run) => _tables.runs.where((runs) => runs.id.eq(run));
}
