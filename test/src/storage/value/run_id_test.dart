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
import 'package:fiber_log/fiber_log.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('an id is the start second in UTC, then sixteen hexadecimal characters', () {
    // Arrange
    final startedAt = DateTime.utc(2026, 11, 27, 10, 15, 30, 999);

    // Act
    final id = RunId.startedAt(startedAt);

    // Assert
    expect(id.value, matches(RegExp(r'^20261127T101530Z-[0-9a-f]{16}$')));
  });

  test('a hundred thousand runs started in the same second all get their own id', () {
    // Arrange
    final startedAt = DateTime.utc(2026, 11, 27, 10, 15, 30);

    // Act
    final ids = [for (var index = 0; index < 100000; index++) RunId.startedAt(startedAt).value];

    // Assert
    expect(ids.toSet(), hasLength(100000));
  });

  test('ids sort by start time, whatever their random characters', () {
    // Arrange
    final times = [
      for (var second = 0; second < 120; second += 7) DateTime.utc(2026, 12, 31, 23, 59).add(Duration(seconds: second)),
    ];

    // Act
    final ids = times.reversed.map((time) => RunId.startedAt(time).value).toList()..sort();

    // Assert
    expect(ids, times.map((time) => startsWith(RunId.startedAt(time).value.substring(0, 16))).toList());
  });
}
