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
import 'package:log_example/src/write_screen.dart';
import 'package:material_ui/material_ui.dart';

import 'support/log_harness.dart';

void main() {
  testLog(
    description: 'each button writes an entry of its severity',
    body: (tester) async {
      await tester.pumpWidget(const MaterialApp(home: WriteScreen()));

      for (final severity in LogSeverity.values) {
        await tester.tap(find.text(severity.name));
      }

      final entries = currentEntries().where((entry) => entry.tag == WriteScreen.tag);
      expect(entries.map((entry) => entry.severity), LogSeverity.values);
      expect(entries.first.data, {'step': 1});
    },
  );

  testLog(
    description: 'the error entry keeps its exception and stack trace',
    body: (tester) async {
      await tester.pumpWidget(const MaterialApp(home: WriteScreen()));

      await tester.tap(find.text('error'));

      final entry = currentEntries().last;
      expect(entry.message, 'The input is not a number.');
      expect(entry.error?.type, 'FormatException');
      expect(entry.error?.stackTrace, isNotEmpty);
      expect(entry.data, {'input': 'abc'});
    },
  );
}
