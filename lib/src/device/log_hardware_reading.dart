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

/// The system and the model of the device, read once per run for its
/// `LogDevice`.
///
/// ```dart
/// const LogHardwareReading(
///   osName: 'iOS',
///   osVersion: '17.4',
///   manufacturer: 'Apple',
///   model: 'iPhone15,2',
/// );
/// ```
@immutable
final class LogHardwareReading with Parity {
  /// The name of the system: `Android`, `iOS`, `macOS`.
  final String osName;

  /// The version of the system: `17.4`, `14`.
  final String osVersion;

  /// The maker of the device, `null` when the platform does not tell.
  final String? manufacturer;

  /// The model of the device, `null` when the platform does not tell.
  final String? model;

  /// The device running [osName] at [osVersion].
  const LogHardwareReading({required this.osName, required this.osVersion, this.manufacturer, this.model});

  @override
  void props(ParityProps props) => props
    ..value(name: 'osName', value: osName)
    ..value(name: 'osVersion', value: osVersion)
    ..value(name: 'manufacturer', value: manufacturer)
    ..value(name: 'model', value: model);
}
