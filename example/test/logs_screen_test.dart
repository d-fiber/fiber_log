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
import 'package:log_example/src/logs_screen.dart';
import 'package:material_ui/material_ui.dart';

import 'support/log_harness.dart';

void main() {
  testLog(
    description: 'the latest entry is shown first',
    body: (tester) async {
      Logan.info(message: 'First entry.');
      Logan.info(message: 'Second entry.');

      await tester.pumpWidget(const MaterialApp(home: LogsScreen()));
      await tester.pump();

      final first = tester.getTopLeft(find.text('Second entry.'));
      final second = tester.getTopLeft(find.text('First entry.'));
      expect(first.dy, lessThan(second.dy));
    },
  );

  testLog(
    description: 'the share button shows the JSON of the run',
    body: (tester) async {
      Logan.info(message: 'Shared entry.');
      await tester.pumpWidget(const MaterialApp(home: LogsScreen()));

      await tester.tap(find.byTooltip('Share'));
      await tester.pumpAndSettle();

      final json = tester.widget<SelectableText>(find.byType(SelectableText));
      expect(json.data, contains('"format": "log"'));
      expect(json.data, contains('Shared entry.'));
    },
  );

  testLog(
    description: 'a new entry shows up without leaving the screen',
    body: (tester) async {
      await tester.pumpWidget(const MaterialApp(home: LogsScreen()));
      await tester.pump();

      Logan.error(message: 'Written while shown.');
      await tester.pump();
      await tester.pump();

      expect(find.text('Written while shown.'), findsOneWidget);
      expect(find.text('1 errors kept'), findsOneWidget);
    },
  );

  testLog(
    description: 'the clear button empties the list',
    body: (tester) async {
      Logan.info(message: 'Cleared entry.');
      await tester.pumpWidget(const MaterialApp(home: LogsScreen()));
      await tester.pump();

      await tester.tap(find.byTooltip('Clear'));
      await tester.pump();
      await tester.pump();

      expect(find.text('Cleared entry.'), findsNothing);
      expect(Logan.logs.count.value, 0);
    },
  );
}
