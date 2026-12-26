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

import 'package:fiber_log/src/model/log_severity.dart';
import 'package:fiber_log/src/model/log_tag.dart';
import 'package:fiber_log/src/storage/value/run_id.dart';
import 'package:fiber_parity/fiber_parity.dart';
import 'package:meta/meta.dart';

/// How many entries a query matches, in all and by severity, by tag and by
/// run, for the header and the filters of a log screen.
@immutable
final class LogStatistics with Parity {
  /// How many entries match.
  final int total;

  /// How many of them carry an error.
  final int withError;

  /// How many of them have no tag.
  final int untagged;

  /// How many of them have each severity, every severity included, with 0
  /// for one no entry has.
  final Map<LogSeverity, int> bySeverity;

  /// How many of them have each tag, the most used first. A tag no entry
  /// has is left out, and so are the entries without a tag, counted by
  /// [untagged].
  final Map<LogTag, int> byTag;

  /// How many of them belong to each run, the latest launched first. A run
  /// without a matching entry is left out.
  final Map<RunId, int> byRun;

  /// The counts of [total] entries.
  const LogStatistics({
    required this.total,
    required this.withError,
    required this.untagged,
    required this.bySeverity,
    required this.byTag,
    required this.byRun,
  });

  @override
  void props(ParityProps props) => props
    ..value(name: 'total', value: total)
    ..value(name: 'withError', value: withError)
    ..value(name: 'untagged', value: untagged)
    ..value(name: 'bySeverity', value: bySeverity)
    ..value(name: 'byTag', value: byTag)
    ..value(name: 'byRun', value: byRun);
}
