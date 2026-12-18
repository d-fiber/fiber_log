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
import 'package:fiber_log/src/storage/value/run_ending.dart';
import 'package:fiber_log/src/storage/value/run_id.dart';

/// A run as the table `logan_runs` keeps it, one row per launch, its app
/// and its device kept as the JSON of `LogApp` and `LogDevice`.
@Table(name: 'runs')
final class RunRow {
  /// The id of the run, given by Logan.
  final RunId id;

  /// When the run started.
  final DateTime startedAt;

  /// When the run ended, `null` while it runs.
  final DateTime? endedAt;

  /// How the run ended.
  final RunEnding ending;

  /// The run launched before it, `null` on the first launch.
  final RunId? previousRunId;

  /// The JSON of the app the run is a launch of.
  final String app;

  /// The JSON of the device the run is on.
  final String device;

  /// The row of the run [id].
  const RunRow({
    required this.id,
    required this.startedAt,
    required this.ending,
    required this.app,
    required this.device,
    this.endedAt,
    this.previousRunId,
  });
}
