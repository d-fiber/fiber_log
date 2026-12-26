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

import 'package:fiber_parity/fiber_parity.dart';
import 'package:flutter/foundation.dart';

/// The battery of the device at one change, as the contexts of the logs
/// keep it.
///
/// Plugging in, unplugging, power saving and a level that drops under 20,
/// 10 or 5 percent are each worth an entry of their own.
///
/// ```dart
/// const LogBatteryReading(level: 42, isCharging: false, isPowerSaving: true);
/// ```
@immutable
final class LogBatteryReading with Parity {
  /// The charge, from 0 to 100, `null` without a battery or when the
  /// platform does not tell.
  final int? level;

  /// Whether the device is plugged in: charging, full, or held below full
  /// by the system.
  final bool isCharging;

  /// Whether the power saving mode of the system is on.
  final bool isPowerSaving;

  /// A battery at [level].
  const LogBatteryReading({required this.level, required this.isCharging, required this.isPowerSaving});

  @override
  void props(ParityProps props) => props
    ..value(name: 'level', value: level)
    ..value(name: 'isCharging', value: isCharging)
    ..value(name: 'isPowerSaving', value: isPowerSaving);
}
