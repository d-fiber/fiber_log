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

import 'dart:math';

/// The id of a run: the time it started, in UTC, and sixteen random
/// hexadecimal characters, such as `20261127T101530Z-4f9a0c3e81b27d56`,
/// so that the runs sort by date and runs started in the same second,
/// even many of them, stay apart.
extension type const RunId(String value) implements Object {
  static const int _suffixLength = 16;

  /// A new id for a run started at [startedAt].
  factory RunId.startedAt(DateTime startedAt) {
    final time = startedAt.toUtc();
    final random = Random.secure();
    final suffix = StringBuffer();
    for (var index = 0; index < _suffixLength; index++) {
      suffix.write(random.nextInt(16).toRadixString(16));
    }
    return RunId(
      '${time.year}${_two(time.month)}${_two(time.day)}'
      'T${_two(time.hour)}${_two(time.minute)}${_two(time.second)}Z-$suffix',
    );
  }

  static String _two(int value) => value.toString().padLeft(2, '0');
}
