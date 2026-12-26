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

import 'package:fiber_log/src/device/log_network_kind.dart';
import 'package:fiber_parity/fiber_parity.dart';
import 'package:flutter/foundation.dart';

/// The network of the device at one change, as the contexts of the logs
/// keep it.
///
/// A change of [kind] or of [isOnline] is worth an entry of its own, such
/// as `The network is wifi, offline.`
///
/// ```dart
/// const LogNetworkReading(kind: LogNetworkKind.wifi, isOnline: true);
/// ```
@immutable
final class LogNetworkReading with Parity {
  /// The kind of network, `null` where the platform does not tell, as on a
  /// desktop.
  final LogNetworkKind? kind;

  /// Whether the internet answered.
  final bool isOnline;

  /// A network of [kind], reaching the internet when [isOnline].
  const LogNetworkReading({required this.kind, required this.isOnline});

  @override
  void props(ParityProps props) => props
    ..value(name: 'kind', value: kind)
    ..value(name: 'isOnline', value: isOnline);
}
