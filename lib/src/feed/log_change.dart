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

import 'package:fiber_log/src/storage/value/log_id.dart';
import 'package:meta/meta.dart';

/// What changed in the logs since the listeners of a `LogFeed` were last
/// told: entries written, entries deleted, runs changed, or several of
/// them.
@internal
@immutable
final class LogChange {
  /// The id of the last entry left after the deletions, `LogId(0)` when
  /// none is left, `null` when no entry was deleted.
  ///
  /// After a deletion, a new entry can get an id a listener has already
  /// seen, so the listener reads again from this id.
  final LogId? keptUpTo;

  /// Whether a run was described or deleted, which changes a read of the
  /// runs even when no entry changed.
  final bool isChangingRuns;

  /// A change in which entries were written, entries were deleted when
  /// [keptUpTo] is given, and runs changed when [isChangingRuns].
  const LogChange({this.keptUpTo, this.isChangingRuns = false});

  /// Whether entries were deleted.
  bool get isDeleting => keptUpTo != null;

  /// Whether a read can change without a new entry, so that a stream reads
  /// again rather than looking for a new matching entry first.
  bool get isChangingMoreThanNewEntries => isDeleting || isChangingRuns;

  /// This change followed by [other], which keeps the lowest id left after
  /// the deletions of both.
  LogChange then(LogChange other) {
    final mine = keptUpTo;
    final theirs = other.keptUpTo;
    return LogChange(
      keptUpTo: mine == null || theirs == null ? mine ?? theirs : (mine.value <= theirs.value ? mine : theirs),
      isChangingRuns: isChangingRuns || other.isChangingRuns,
    );
  }
}
