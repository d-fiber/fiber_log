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
import 'package:fiber_log/src/console/console_entry_format.dart';
import 'package:fiber_log/src/write/entry_draft.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/scenario_log.dart';

EntryDraft _draft({required String message, LogSeverity severity = LogSeverity.info, String? data, LogError? error}) =>
    EntryDraft(
      severity: severity,
      message: message,
      time: DateTime(2026, 11, 29, 9, 5, 3, 42),
      elapsed: Duration.zero,
      error: error,
      data: data,
    );

final RegExp _escape = RegExp('\u001b\\[[0-9;]*m');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(Logan.dispose);

  for (final severity in LogSeverity.values) {
    test('a ${severity.name} entry reads the same styled once the escape '
        'codes are taken out', () {
      // Arrange
      final draft = _draft(message: 'Message.', severity: severity);

      // Act
      final styled = const ConsoleEntryFormat(true).format(draft: draft, route: '/r');

      // Assert
      final plain = const ConsoleEntryFormat(false).format(draft: draft, route: '/r');
      expect(styled.replaceAll(_escape, ''), plain);
      expect(styled, endsWith('Message.'));
      expect(plain, startsWith('09:05:03.042 '));
    });
  }

  test('a megabyte of data is cut to its first characters and the rest '
      'counted', () {
    // Arrange
    final data = 'x' * (1 << 20);

    // Act
    final line = const ConsoleEntryFormat(false).format(
      draft: _draft(message: 'Big.', data: data),
    );

    // Assert
    expect(line.length, lessThan(ConsoleEntryFormat.maxDataLength + 100));
    expect(line, contains('${(1 << 20) - ConsoleEntryFormat.maxDataLength} more characters'));
  });

  test('data cut right after an emoji keeps the emoji whole', () {
    // Arrange
    final data = '${'x' * (ConsoleEntryFormat.maxDataLength - 2)}💳💳';

    // Act
    final line = const ConsoleEntryFormat(false).format(
      draft: _draft(message: 'Cut.', data: data),
    );

    // Assert
    expect(line, contains('${'x' * (ConsoleEntryFormat.maxDataLength - 2)}💳...'));
  });

  test('a message of many lines, emoji included, keeps every line indented', () {
    // Arrange
    final message = ['First 💳', 'Second مرحبا', '', 'Fourth'].join('\n');

    // Act
    final line = const ConsoleEntryFormat(false).format(draft: _draft(message: message));

    // Assert
    expect(line.split('\n'), ['09:05:03.042 INFO   First 💳', '  Second مرحبا', '  ', '  Fourth']);
  });

  test('a stack trace of a thousand frames prints eight and counts the rest', () {
    // Arrange
    final stackTrace = [for (var index = 0; index < 1000; index++) '#$index x'].join('\n');
    final error = LogError(type: 'E', description: 'd', stackTrace: stackTrace);

    // Act
    final line = const ConsoleEntryFormat(false).format(
      draft: _draft(message: 'Deep.', error: error),
    );

    // Assert
    expect(line.split('\n'), hasLength(1 + 1 + ConsoleEntryFormat.maxFrames + 1));
    expect(line, endsWith('... 992 more frames'));
  });

  for (final mode in BuildMode.values) {
    for (final isPrintingToConsole in const [null, true, false]) {
      test('in $mode, printToConsole $isPrintingToConsole prints '
          '${mode == BuildMode.debug && isPrintingToConsole != false}', () {
        // Arrange
        final options = LogOptions(isPrintingToConsole: isPrintingToConsole);

        // Act
        // ignore: invalid_use_of_internal_member
        final isPrinting = options.printsToConsoleIn(mode);

        // Assert
        expect(isPrinting, mode == BuildMode.debug && isPrintingToConsole != false);
      });
    }
  }

  test('an entry is printed through debugPrint once, only when asked', () async {
    // Arrange
    final printed = <String>[];
    final previous = debugPrint;
    debugPrint = (message, {wrapWidth}) => printed.add(message ?? '');
    addTearDown(() => debugPrint = previous);
    await startLog(isPrintingToConsole: true);

    // Act
    Logan.info(message: 'Printed.');
    await Logan.dispose();
    await startLog();
    Logan.info(message: 'Not printed.');

    // Assert
    expect(printed.where((line) => line.contains('Printed.')), hasLength(1));
    expect(printed.where((line) => line.contains('Not printed.')), isEmpty);
  });
}
