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
  for (final isPrintingToConsole in const [null, true, false]) {
    test('printToConsole $isPrintingToConsole never prints in profile nor in '
        'release', () {
      // Arrange
      final options = LogOptions(isPrintingToConsole: isPrintingToConsole);

      // Act
      final printing = [options.printsToConsoleIn(BuildMode.profile), options.printsToConsoleIn(BuildMode.release)];

      // Assert
      expect(printing, [false, false]);
    });
  }

  test('a debug build prints unless printToConsole is false', () {
    // Arrange
    const options = [LogOptions(), LogOptions(isPrintingToConsole: true), LogOptions(isPrintingToConsole: false)];

    // Act
    final printing = options.map((option) => option.printsToConsoleIn(BuildMode.debug)).toList();

    // Assert
    expect(printing, [true, true, false]);
  });

  test('the options keep the entries for thirty days by default', () {
    // Arrange
    const options = LogOptions();

    // Act
    final keepFor = options.keepFor;

    // Assert
    expect(keepFor, LogOptions.defaultKeepFor);
    expect(LogOptions.defaultKeepFor, const Duration(days: 30));
  });
  test('a keepFor longer than thirty days is cut down to thirty days', () {
    // Arrange
    const options = LogOptions(keepFor: Duration(days: 90));

    // Act
    final keptFor = options.keptFor;

    // Assert
    expect(options.isKeepForCapped, isTrue);
    expect(keptFor, LogOptions.maxKeepFor);
  });

  test('a keepFor of thirty days or less is kept as given', () {
    // Arrange
    const options = [LogOptions(keepFor: Duration(days: 3)), LogOptions()];

    // Act
    final keptFor = options.map((option) => option.keptFor).toList();

    // Assert
    expect(keptFor, const [Duration(days: 3), Duration(days: 30)]);
    expect(options.map((option) => option.isKeepForCapped), [false, false]);
  });
}
