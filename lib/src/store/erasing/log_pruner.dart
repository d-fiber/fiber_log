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

import 'dart:async';
import 'dart:developer' as developer;

import 'package:clock/clock.dart';
import 'package:fiber_log/src/model/log_severity.dart';
import 'package:fiber_log/src/store/erasing/log_eraser.dart';
import 'package:meta/meta.dart';

/// Deletes the entries older than [keepFor], and the runs left without
/// entries, when the session starts and then once a [period].
///
/// The clock of the device can go back, so the current run and its entries
/// are never deleted, whatever their time, and an entry dated in the future
/// is kept until the clock passes it.
///
/// After the start, a pruning is triggered by the first entry written once
/// a [period] has passed rather than by a timer, so no timer outlives a
/// widget test. Entries are deleted [batchSize] at a time, one batch per
/// turn of the event loop, so the app never waits for a large prune.
@internal
final class LogPruner {
  /// How long between two prunings while the session runs.
  static const Duration period = Duration(days: 1);

  /// How many entries are deleted on each turn of the event loop.
  static const int batchSize = 1000;

  /// What deletes the entries, never the ones of the current run.
  final LogEraser eraser;

  /// How long an entry is kept.
  final Duration keepFor;
  DateTime? _nextAt;
  Timer? _batch;
  Completer<void>? _pruning;
  bool _isStopped = false;

  /// A pruner deleting through [eraser] the entries older than [keepFor].
  LogPruner({required this.eraser, required this.keepFor});

  /// Completes once the pruning under way is done, at once when none is.
  Future<void> get pruning => _pruning?.future ?? Future<void>.value();

  /// Prunes in a microtask, once the session has started.
  void start() => _prune(clock.now().toUtc());

  /// Prunes when a [period] has passed since the last pruning started, at
  /// [time], the time of an entry being written.
  void pruneIfDue(DateTime time) {
    final nextAt = _nextAt;
    if (nextAt != null && !time.isBefore(nextAt)) {
      _prune(time);
    }
  }

  /// Stops pruning: the batch under way, if any, is the last one.
  void stop() {
    _isStopped = true;
    _batch?.cancel();
    _finish();
  }

  /// Starts a pruning of the entries older than [keepFor] at [now], unless
  /// one is under way.
  void _prune(DateTime now) {
    if (_isStopped || _pruning != null) return;
    _pruning = Completer<void>();
    _nextAt = now.add(period);
    final cutoff = now.subtract(keepFor);
    scheduleMicrotask(() => _deleteBatch(cutoff));
  }

  /// Deletes a batch of the entries written before [cutoff], then the next
  /// one on the next turn of the event loop, and the empty runs once no
  /// entry is left. Does nothing once stopped.
  void _deleteBatch(DateTime cutoff) {
    if (_isStopped) return;
    try {
      final deleted = eraser.deleteEntriesBefore(cutoff: cutoff, limit: batchSize);
      if (deleted == batchSize) {
        _batch = Timer(Duration.zero, () => _deleteBatch(cutoff));
        return;
      }
      eraser
        ..deleteEntriesOfRunsEndedBefore(cutoff)
        ..deleteEmptyRunsEndedBefore(cutoff);
    } on Object catch (failure, failureStack) {
      developer.log(
        'The old entries could not be deleted.',
        name: 'log',
        level: LogSeverity.error.level,
        error: failure,
        stackTrace: failureStack,
      );
    }
    _finish();
  }

  void _finish() {
    _batch = null;
    _pruning?.complete();
    _pruning = null;
  }
}
