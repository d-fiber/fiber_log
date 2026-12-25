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

import 'package:fiber_log/src/feed/log_feed.dart';
import 'package:fiber_log/src/storage/log_storage.dart';
import 'package:fiber_log/src/storage/value/log_id.dart';
import 'package:fiber_log/src/storage/value/run_id.dart';
import 'package:meta/meta.dart';

/// The deletions of the entries and the runs of the tables of Logan, for
/// the clears of `Logan.logs` and the pruning of the old entries.
///
/// The current run [currentRun] is never deleted, so that the next entry is
/// written to it. Each deletion is told to [feed], with the last entry
/// left, for the streams of `Logan.logs`.
@internal
final class LogEraser {
  /// The tables the entries and the runs are deleted from.
  final LogStorage storage;

  /// What tells the streams of `Logan.logs` of the deletions.
  final LogFeed feed;

  /// The run being written, never deleted.
  final RunId currentRun;

  /// An eraser of [storage] that keeps [currentRun], telling [feed].
  const LogEraser({required this.storage, required this.feed, required this.currentRun});

  /// Deletes up to [limit] entries written before [cutoff], every one when
  /// [limit] is `null`, other than the ones of [currentRun], and returns how
  /// many it deleted.
  ///
  /// The pruning deletes a batch at a time so the app never waits long:
  /// fewer than [limit] deleted means none is left.
  int deleteEntriesBefore({required DateTime cutoff, int? limit}) {
    final deleted = storage.entries.deleteBefore(cutoff: cutoff, keep: currentRun, limit: limit);
    if (deleted > 0) {
      _tellDeleted();
    }
    return deleted;
  }

  /// Deletes the entries of the runs other than [currentRun] that ended
  /// before [cutoff], even those dated after it by a wrong clock.
  void deleteEntriesOfRunsEndedBefore(DateTime cutoff) {
    if (storage.entries.deleteOfRunsEndedBefore(cutoff: cutoff, keep: currentRun) > 0) {
      _tellDeleted();
    }
  }

  /// Deletes the runs other than [currentRun] that ended before [cutoff]
  /// and have no entry left, with their contexts.
  void deleteEmptyRunsEndedBefore(DateTime cutoff) {
    final deleted = storage.runs.deleteEmpty(keep: currentRun, endedBefore: cutoff);
    if (deleted > 0) {
      feed.runsChanged();
    }
  }

  /// Deletes every entry, the ones of [currentRun] included, and every run
  /// other than [currentRun] with its contexts, and returns how many entries
  /// it deleted.
  ///
  /// [currentRun] and its contexts stay, so that the next entry is written
  /// to it.
  int deleteAll() => _deleting(() {
    final deleted = storage.entries.deleteAll();
    storage.runs.deleteEmpty(keep: currentRun);
    return deleted;
  });

  /// Deletes every entry of the run [run], and the run itself with its
  /// contexts unless it is [currentRun], and returns how many entries it
  /// deleted.
  int deleteRun(RunId run) => _deleting(() {
    final deleted = storage.entries.deleteRun(run);
    if (run != currentRun) {
      storage.runs.delete(run);
    }
    return deleted;
  });

  /// Runs [delete] all or nothing, and tells [feed] of the entries deleted,
  /// or of the runs it may have deleted without an entry.
  int _deleting(int Function() delete) {
    final deleted = storage.transaction(delete);
    if (deleted > 0) {
      _tellDeleted();
    } else {
      feed.runsChanged();
    }
    return deleted;
  }

  /// Tells [feed] that entries were deleted, with the last entry left.
  void _tellDeleted() => feed.deleted(storage.entries.lastId() ?? const LogId(0));
}
