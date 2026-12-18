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

import 'package:fiber_log/fiber_log.dart' show Logan, LogSeverity;
import 'package:fiber_log/write.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/scenario_log.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(Logan.dispose);

  test('log writes every severity with the tag it is given', () async {
    // Arrange
    await startLog();
    const payment = LogTag('payment');
    final error = Exception('refused');

    // Act
    log
      ..trace(message: 't', tag: payment)
      ..debug(message: 'd', tag: payment)
      ..info(message: 'Cart paid.', tag: payment, data: {'items': 3})
      ..warning(message: 'w', tag: payment)
      ..error(message: 'e', tag: payment, error: error, stackTrace: StackTrace.empty)
      ..fatal(message: 'f', tag: payment);

    // Assert
    final entries = currentEntries();
    expect(entries.map((entry) => entry.severity), LogSeverity.values);
    expect(entries.map((entry) => entry.tag), everyElement(payment));
    expect(entries[2].data, {'items': 3});
    expect(entries[4].error?.description, contains('refused'));
  });

  test('log is the writer with no tag', () {
    // Act
    const writer = log;

    // Assert
    expect(writer.tag, isNull);
    expect(identical(writer, const LogWriter()), isTrue);
  });
}
