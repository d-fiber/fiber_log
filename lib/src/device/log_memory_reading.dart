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

/// The memory of the device: its total once per run, what is still
/// available in each context.
///
/// The logs keep the values as given: give them rounded, as the device
/// reports them, so that they never tell one device from another.
///
/// ```dart
/// const LogMemoryReading(totalBytes: 6291456000, availableBytes: 2097152000);
/// ```
@immutable
final class LogMemoryReading with Parity {
  /// The memory of the device, in bytes.
  final int totalBytes;

  /// The memory still available, in bytes, `null` when the platform does
  /// not tell.
  final int? availableBytes;

  /// A memory of [totalBytes], [availableBytes] of them available.
  const LogMemoryReading({required this.totalBytes, this.availableBytes});

  @override
  void props(ParityProps props) => props
    ..value(name: 'totalBytes', value: totalBytes)
    ..value(name: 'availableBytes', value: availableBytes);
}
