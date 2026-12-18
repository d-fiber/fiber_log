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

import 'package:clock/clock.dart';
import 'package:meta/meta.dart';

/// When the current run started, and how long ago, measured from the first
/// entry written, even before `Logan.initialize()`, so that the entries kept
/// for the run keep their order and their delays.
///
/// The time of an entry follows the clock of the device, which can jump;
/// [elapsed] follows a monotonic clock, which never does.
@internal
final class RunClock {
  final Stopwatch _stopwatch = Stopwatch();
  DateTime? _startedAt;

  /// How long since [start] first ran, zero before it.
  Duration get elapsed => _stopwatch.elapsed;

  /// When the run started, in UTC: now on the first call, the same time on
  /// each call after it, until [reset].
  DateTime start() {
    if (_startedAt case final startedAt?) return startedAt;
    final startedAt = _startedAt = clock.now().toUtc();
    _stopwatch.start();
    return startedAt;
  }

  /// Forgets the run, so that the next [start] begins a new one.
  void reset() {
    _startedAt = null;
    _stopwatch
      ..stop()
      ..reset();
  }
}
