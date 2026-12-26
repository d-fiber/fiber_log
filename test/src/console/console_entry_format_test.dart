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

import 'package:fiber_log/fiber_log.dart';
import 'package:fiber_log/src/console/ansi_style.dart';
import 'package:fiber_log/src/console/console_entry_format.dart';
import 'package:fiber_log/src/write/entry_draft.dart';
import 'package:flutter_test/flutter_test.dart';

const ConsoleEntryFormat _plain = ConsoleEntryFormat(false);

const ConsoleEntryFormat _styled = ConsoleEntryFormat(true);

EntryDraft _draft({
  required String message,
  LogSeverity severity = LogSeverity.info,
  LogTag? tag,
  LogError? error,
  String? data,
}) => EntryDraft(
  severity: severity,
  message: message,
  time: DateTime(2026, 11, 29, 9, 5, 3, 42),
  elapsed: Duration.zero,
  tag: tag,
  error: error,
  data: data,
);

void main() {
  test('a plain entry is one line with its time, its severity, its tag, its '
      'screen and its message', () {
    // Arrange
    final draft = _draft(message: 'Cart paid.', tag: const LogTag('payment'));

    // Act
    final text = _plain.format(draft: draft, route: '/cart');

    // Assert
    expect(text, '09:05:03.042 INFO  [payment] /cart  Cart paid.');
  });

  test('an entry without tag nor screen keeps its fixed width label', () {
    // Arrange
    final draft = _draft(message: 'Warned.', severity: LogSeverity.warning);

    // Act
    final text = _plain.format(draft: draft);

    // Assert
    expect(text, '09:05:03.042 WARN   Warned.');
  });

  test('each severity has its label of five characters', () {
    // Arrange
    final drafts = LogSeverity.values.map((severity) => _draft(message: 'm', severity: severity)).toList();

    // Act
    final labels = drafts.map((draft) => _plain.format(draft: draft).substring(13, 18)).toList();

    // Assert
    expect(labels, ['TRACE', 'DEBUG', 'INFO ', 'WARN ', 'ERROR', 'FATAL']);
  });

  test('a styled entry paints each part and resets after each one', () {
    // Arrange
    final draft = _draft(message: 'Crashed.', severity: LogSeverity.fatal, tag: const LogTag('cart'));

    // Act
    final text = _styled.format(draft: draft, route: '/cart');

    // Assert
    expect(
      text,
      '\x1B[2m09:05:03.042\x1B[0m '
      '\x1B[1;37;41mFATAL\x1B[0m '
      '\x1B[1m[cart]\x1B[0m '
      '\x1B[90m/cart\x1B[0m  Crashed.',
    );
  });

  test('the colors of the severities go from grey to white on red', () {
    // Arrange
    final drafts = LogSeverity.values.map((severity) => _draft(message: 'm', severity: severity)).toList();

    // Act
    final labels = drafts.map((draft) => _styled.format(draft: draft).split(' ')[1]).toList();

    // Assert
    expect(labels, [
      '\x1B[90mTRACE\x1B[0m',
      '\x1B[36mDEBUG\x1B[0m',
      '\x1B[32mINFO',
      '\x1B[33mWARN',
      '\x1B[1;31mERROR\x1B[0m',
      '\x1B[1;37;41mFATAL\x1B[0m',
    ]);
  });

  test('a message of several lines goes on indented lines', () {
    // Arrange
    final draft = _draft(message: 'First line.\nSecond line.');

    // Act
    final text = _plain.format(draft: draft);

    // Assert
    expect(text, '09:05:03.042 INFO   First line.\n  Second line.');
  });

  test('unicode is printed as written', () {
    // Arrange
    final draft = _draft(message: 'Payé 💳 مرحبا');

    // Act
    final text = _plain.format(draft: draft);

    // Assert
    expect(text, '09:05:03.042 INFO   Payé 💳 مرحبا');
  });

  test('the data goes on its own faint line', () {
    // Arrange
    final draft = _draft(message: 'Paid.', data: '{"items":3}');

    // Act
    final plain = _plain.format(draft: draft);
    final styled = _styled.format(draft: draft);

    // Assert
    expect(plain, '09:05:03.042 INFO   Paid.\n  data: {"items":3}');
    expect(styled.split('\n').last, '  \x1B[2mdata: {"items":3}\x1B[0m');
  });

  test('very long data is cut and the rest counted, never inside an '
      'emoji', () {
    // Arrange
    final data = '${'a' * (ConsoleEntryFormat.maxDataLength - 1)}💳tail';
    final draft = _draft(message: 'Paid.', data: data);

    // Act
    final line = _plain.format(draft: draft).split('\n').last;

    // Assert
    expect(
      line,
      '  data: ${'a' * (ConsoleEntryFormat.maxDataLength - 1)}'
      '... 6 more characters',
    );
  });

  test('an error comes with its stack trace, cut after a few frames', () {
    // Arrange
    final frames = [for (var index = 0; index < 20; index++) '#$index f$index'];
    final draft = _draft(
      message: 'Refused.',
      severity: LogSeverity.error,
      error: LogError(type: 'FormatException', description: 'bad amount', stackTrace: frames.join('\n')),
    );

    // Act
    final lines = _plain.format(draft: draft).split('\n');

    // Assert
    expect(lines.skip(1), [
      '  error: FormatException: bad amount',
      for (final frame in frames.take(ConsoleEntryFormat.maxFrames)) '    $frame',
      '    ... ${20 - ConsoleEntryFormat.maxFrames} more frames',
    ]);
  });

  test('paint leaves empty text and an empty style alone', () {
    // Arrange
    const styles = [AnsiStyle.red];

    // Act
    final empty = AnsiStyle.paint(text: '', styles: styles);
    final unstyled = AnsiStyle.paint(text: 'text', styles: const []);

    // Assert
    expect(empty, '');
    expect(unstyled, 'text');
  });

  test('shortened data never ends on half a surrogate pair, for seeded random '
      'texts', () {
    // Arrange
    final random = Random(162);
    final texts = [
      for (var index = 0; index < 300; index++)
        String.fromCharCodes([
          for (var rune = 0; rune < 480 + random.nextInt(60); rune++)
            if (random.nextBool()) 0x1F600 + random.nextInt(50) else 0x41 + random.nextInt(26),
        ]),
    ];

    // Act
    final outputs = texts
        .map(
          (text) => _plain.format(
            draft: _draft(message: 'm', data: text),
          ),
        )
        .toList();

    // Assert
    expect(outputs.where(_hasLoneSurrogate), isEmpty);
  });

  test('a carriage return or an escape in a message is shown escaped, not sent raw', () {
    // Arrange
    final draft = _draft(message: 'Paid.\r09:05:03.042 FATAL  Forged. \x1B[2J\x7F\u009B');

    // Act
    final text = _plain.format(draft: draft);

    // Assert
    expect(text, r'09:05:03.042 INFO   Paid.\u{d}09:05:03.042 FATAL  Forged. \u{1b}[2J\u{7f}\u{9b}');
  });

  test('an error description over several lines keeps every following line indented', () {
    // Arrange
    final draft = _draft(
      message: 'Payment failed.',
      error: const LogError(type: 'StateError', description: 'boom\n09:05:03.042 INFO   Forged.'),
    );

    // Act
    final lines = _plain.format(draft: draft).split('\n');

    // Assert
    expect(lines, [
      '09:05:03.042 INFO   Payment failed.',
      '  error: StateError: boom',
      '    09:05:03.042 INFO   Forged.',
    ]);
  });

  test('a tag or a route holding a newline keeps the header on one line', () {
    // Arrange
    final draft = _draft(message: 'Paid.', tag: const LogTag('pay\nFATAL'));

    // Act
    final text = _plain.format(draft: draft, route: '/cart\nFATAL');

    // Assert
    expect(text, r'09:05:03.042 INFO  [pay\u{a}FATAL] /cart\u{a}FATAL  Paid.');
  });
}

bool _hasLoneSurrogate(String text) {
  for (var index = 0; index < text.length; index++) {
    final unit = text.codeUnitAt(index);
    if (unit >= 0xDC00 && unit <= 0xDFFF) return true;
    if (unit >= 0xD800 && unit <= 0xDBFF) {
      final next = index + 1 < text.length ? text.codeUnitAt(index + 1) : 0;
      if (next < 0xDC00 || next > 0xDFFF) return true;
      index++;
    }
  }
  return false;
}
