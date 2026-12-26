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

/// The app as the platform describes it, read once per run for its
/// `LogApp`.
///
/// ```dart
/// const LogAppReading(
///   name: 'Shop',
///   packageName: 'com.example.shop',
///   version: '2.4.0',
///   buildNumber: '118',
/// );
/// ```
@immutable
final class LogAppReading with Parity {
  /// The name of the app shown to the user.
  final String name;

  /// The identifier of the app: its bundle id or its Android package.
  final String packageName;

  /// The version shown to the user, such as `2.4.0`.
  final String version;

  /// The build number, such as `118`.
  final String buildNumber;

  /// The app named [name], at [version] and [buildNumber].
  const LogAppReading({
    required this.name,
    required this.packageName,
    required this.version,
    required this.buildNumber,
  });

  @override
  void props(ParityProps props) => props
    ..value(name: 'name', value: name)
    ..value(name: 'packageName', value: packageName)
    ..value(name: 'version', value: version)
    ..value(name: 'buildNumber', value: buildNumber);
}
