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

import 'package:fiber_log/src/model/build_mode.dart';
import 'package:flutter/foundation.dart';

/// How long Logan keeps the logs, 30 days at most, and whether it prints them to the console.
///
/// Pass it to `startLogForTest`; `Logan.initialize()` takes the same values
/// one by one. Every entry is
/// written whatever its severity: filter by severity when reading, with
/// `Logan.logs`.
///
/// ```dart
/// await startLogForTest(options: const LogOptions(keepFor: Duration(days: 3)));
/// ```
@immutable
final class LogOptions {
  /// The longest time an entry may be kept: 30 days.
  ///
  /// Logs are diagnostic data kept on the device, so none of them stays
  /// longer, whatever [keepFor] says.
  static const Duration maxKeepFor = Duration(days: 30);

  /// How long the entries are kept when [keepFor] is left out: the
  /// [maxKeepFor] of 30 days.
  static const Duration defaultKeepFor = maxKeepFor;

  /// How long an entry is kept, at most [maxKeepFor]. Older entries are
  /// deleted, and so is a past run left without entries.
  ///
  /// A shorter time keeps less. A longer one is cut down to [maxKeepFor]:
  /// Logan keeps the entries for 30 days and writes a warning entry saying
  /// so.
  ///
  /// Old entries are deleted when Logan starts, then about once a day while
  /// it runs. The entries of the current run are never deleted, whatever
  /// the clock of the device says.
  ///
  /// `Logan.initialize()` throws a `LogException` of code
  /// `LogErrorCode.invalidKeepFor` when it is zero or negative.
  final Duration keepFor;

  /// Whether each entry is also printed to the console in a debug build,
  /// `true` when left out.
  ///
  /// Each entry takes one line with its time, severity, tag, screen and
  /// message, in color where the IDE console supports it, with its data and
  /// error below.
  ///
  /// Logan never prints in a profile or release build, even when it is
  /// `true`, so the logs never reach the console of a production app.
  final bool? isPrintingToConsole;

  /// The options of an app, each one left out set to its default.
  const LogOptions({this.keepFor = defaultKeepFor, this.isPrintingToConsole});

  /// Whether [keepFor] is longer than [maxKeepFor], and so cut down to it.
  bool get isKeepForCapped => keepFor > maxKeepFor;

  /// How long the entries are really kept: [keepFor], at most [maxKeepFor].
  Duration get keptFor => isKeepForCapped ? maxKeepFor : keepFor;

  /// Whether the entries are printed to the console in the mode of the
  /// app: see [isPrintingToConsole].
  bool get isConsoleEnabled => printsToConsoleIn(BuildMode.current);

  /// Whether the entries are printed to the console in [mode]: only in
  /// [BuildMode.debug], unless [isPrintingToConsole] is `false`.
  @internal
  bool printsToConsoleIn(BuildMode mode) => mode == BuildMode.debug && (isPrintingToConsole ?? true);
}
