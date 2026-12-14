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

import 'dart:convert';

import 'package:fiber_log/src/model/log_entry.dart';
import 'package:fiber_log/src/read/page/log_page.dart';
import 'package:fiber_log/src/read/summary/log_run_summary.dart';
import 'package:fiber_observable/fiber_observable.dart';
import 'package:meta/meta.dart';

/// Whether [previous] and [next] hold the same entries in the same order.
@internal
bool sameEntries({required List<LogEntry> previous, required List<LogEntry> next}) => _sameLists(
  previous: previous,
  next: next,
  same: (previous, next) => sameEntry(previous: previous, next: next),
);

/// Whether [previous] and [next] are the same entry, or both `null`.
///
/// Two entries are the same when they have the same id and the same time:
/// an entry never changes once written, but a new entry can reuse the id of
/// a deleted one.
@internal
bool sameEntry({required LogEntry? previous, required LogEntry? next}) =>
    previous == null || next == null ? previous == next : previous.id == next.id && previous.time == next.time;

/// Whether [previous] and [next] hold the same entries and lead to the
/// same next page.
@internal
bool samePage({required LogPage previous, required LogPage next}) =>
    previous.next == next.next && sameEntries(previous: previous.entries, next: next.entries);

/// Whether [previous] and [next] hold the same runs with the same counts.
@internal
bool sameRuns({required List<LogRunSummary> previous, required List<LogRunSummary> next}) => _sameLists(
  previous: previous,
  next: next,
  same: (previous, next) => sameRun(previous: previous, next: next),
);

/// Whether [previous] and [next] are the same run with the same counts,
/// or both `null`.
@internal
bool sameRun({required LogRunSummary? previous, required LogRunSummary? next}) => previous == null || next == null
    ? previous == next
    : previous.entryCount == next.entryCount &&
          previous.errorCount == next.errorCount &&
          jsonEncode(previous.run.toJson()) == jsonEncode(next.run.toJson());

/// Whether [previous] and [next] have the same length and the same items
/// in the same order, as [same] compares them.
bool _sameLists<T>({required List<T> previous, required List<T> next, required ObservableEquality<T> same}) {
  if (previous.length != next.length) return false;
  for (var index = 0; index < previous.length; index++) {
    if (!same(previous[index], next[index])) return false;
  }
  return true;
}
