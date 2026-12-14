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
import 'package:fiber_log/src/storage/value/run_id.dart';
import 'package:fiber_log/src/storage/value/severity_rank.dart';
import 'package:meta/meta.dart';

/// How many entries a filter keeps, counted by severity, by tag and by run,
/// each count read by the database rather than by loading the entries.
///
/// A screen of statistics reads one tally instead of counting each group
/// with a query of its own. A group with no entry is not listed.
///
/// ```dart
/// final tally = storage.entries.tally(const EntryFilter());
/// final total = tally.bySeverity.fold(0, (sum, group) => sum + group.value);
/// ```
@immutable
final class EntryTally {
  /// How many entries of each severity, in no given order.
  final List<Group<SeverityRank, int>> bySeverity;

  /// How many entries carry an error.
  final int withError;

  /// How many entries of each tag, `null` for the entries with no tag, in no
  /// given order.
  final List<Group<String?, int>> byTag;

  /// How many entries in each run, in no given order.
  final List<Group<RunId, int>> byRun;

  /// The counts of the entries of a filter.
  const EntryTally({required this.bySeverity, required this.withError, required this.byTag, required this.byRun});
}
