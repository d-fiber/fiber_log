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
import 'package:flutter_test/flutter_test.dart';

import '../support/scenario_log.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(Logan.dispose);

  test('each severity is written and read back as itself', () async {
    // Arrange
    await startLog();

    // Act
    for (final severity in LogSeverity.values) {
      Logan.log(severity: severity, message: severity.name);
    }

    // Assert
    expect(currentEntries().map((entry) => entry.severity), LogSeverity.values);
  });

  test('each shortcut writes its own severity', () async {
    // Arrange
    await startLog();

    // Act
    Logan.trace(message: 'trace');
    Logan.debug(message: 'debug');
    Logan.info(message: 'info');
    Logan.warning(message: 'warning');
    Logan.error(message: 'error');
    Logan.fatal(message: 'fatal');

    // Assert
    expect(currentEntries().map((entry) => entry.severity.name), currentMessages());
  });

  test('an empty message is kept as an empty message', () async {
    // Arrange
    await startLog();

    // Act
    Logan.info(message: '');

    // Assert
    expect(currentMessages(), ['']);
  });

  test('a message of one megabyte is kept whole', () async {
    // Arrange
    await startLog();
    final message = 'x' * (1024 * 1024);

    // Act
    Logan.info(message: message);

    // Assert
    expect(currentMessages().single, message);
  });

  test('emoji, right to left text and accents are kept as written', () async {
    // Arrange
    await startLog();
    const message = 'Paiement refusé 💳🚫 مرحبا שלום 𝔘𝔫𝔦𝔠𝔬𝔡𝔢 é';

    // Act
    Logan.info(message: message, tag: const LogTag('ü-tag 🏷'));

    // Assert
    final entry = currentEntries().single;
    expect(entry.message, message);
    expect(entry.tag, const LogTag('ü-tag 🏷'));
  });

  test('a null byte and control characters are kept as written', () async {
    // Arrange
    await startLog();
    const message = 'before\u0000after\r\n\t\u0007end';

    // Act
    Logan.info(message: message, data: {'key\u0000': 'value\u0000'});

    // Assert
    final entry = currentEntries().single;
    expect(entry.message, message);
    expect(entry.data, {'key\u0000': 'value\u0000'});
  });

  test('a lone surrogate is written as the replacement character', () async {
    // Arrange
    await startLog();

    // Act
    Logan.info(message: 'broken \uD800 pair');

    // Assert
    expect(currentMessages().single, 'broken � pair');
  });

  test('a message that looks like SQL is stored as text', () async {
    // Arrange
    await startLog();
    const message = "'); DROP TABLE logan_entries; --";

    // Act
    Logan.info(message: message, tag: const LogTag("x' OR '1'='1"));
    Logan.info(message: 'After.');

    // Assert
    expect(currentMessages(), [message, 'After.']);
    expect(currentEntries().first.tag, const LogTag("x' OR '1'='1"));
  });

  test('an error and its stack trace are kept as text', () async {
    // Arrange
    await startLog();
    final stackTrace = StackTrace.current;

    // Act
    Logan.error(
      message: 'Parse failed.',
      error: const FormatException('Unexpected "<"', '<html>', 0),
      stackTrace: stackTrace,
    );

    // Assert
    final error = currentEntries().single.error!;
    expect(error.type, 'FormatException');
    expect(error.description, contains('Unexpected "<"'));
    expect(error.stackTrace, stackTrace.toString());
  });

  test('an error without a stack trace is kept without one', () async {
    // Arrange
    await startLog();

    // Act
    Logan.warning(message: 'Odd.', error: 'a plain string', stackTrace: StackTrace.empty);

    // Assert
    final error = currentEntries().single.error!;
    expect(error.type, 'String');
    expect(error.description, 'a plain string');
    expect(error.stackTrace, isNull);
  });

  test('an error whose toString throws does not make the log throw', () async {
    // Arrange
    await startLog();

    // Act
    Logan.error(message: 'Broken error.', error: _ThrowingError());

    // Assert
    final error = currentEntries().single.error!;
    expect(error.type, '_ThrowingError');
    expect(error.description, contains('_ThrowingError'));
  });

  test('an error whose toString throws does not make the log throw before '
      'initialize', () async {
    // Arrange
    Logan.error(message: 'Broken error.', error: _ThrowingError());

    // Act
    await startLog();

    // Assert
    expect(currentMessages(), ['Broken error.']);
  });

  test('an error whose toString throws does not make the console print '
      'throw', () async {
    // Arrange
    await startLog(isPrintingToConsole: true);

    // Act
    Logan.error(message: 'Broken error.', error: _ThrowingError());

    // Assert
    expect(currentMessages(), ['Broken error.']);
  });

  test('a stack trace whose toString throws is left out', () async {
    // Arrange
    await startLog();

    // Act
    Logan.error(message: 'Broken trace.', error: 'boom', stackTrace: _ThrowingTrace());

    // Assert
    final error = currentEntries().single.error!;
    expect(error.description, 'boom');
    expect(error.stackTrace, isNull);
  });

  test('an error whose toString logs writes both entries', () async {
    // Arrange
    await startLog();

    // Act
    Logan.error(message: 'Outer.', error: _LoggingError());

    // Assert
    expect(currentMessages(), ['Inner, from toString.', 'Outer.']);
  });

  test('data of every JSON kind is read back as written', () async {
    // Arrange
    await startLog();
    final data = <String, Object?>{
      'int': 1,
      'negative': -9007199254740991,
      'double': 1.5,
      'bool': true,
      'null': null,
      'string': r'a "quoted" \ value',
      'list': [1, 'two', null],
      'nested': {
        'deep': {'deeper': 'yes'},
      },
    };

    // Act
    Logan.info(message: 'Typed data.', data: data);

    // Assert
    expect(currentEntries().single.data, data);
  });

  test('data values JSON cannot hold are written as text', () async {
    // Arrange
    await startLog();

    // Act
    Logan.info(
      message: 'Odd data.',
      data: {
        'nan': double.nan,
        'infinity': double.infinity,
        'duration': const Duration(milliseconds: 1500),
        'set': {1, 2},
        'severity': LogSeverity.fatal,
        'local': DateTime.utc(2026, 3, 29, 1, 30).toLocal(),
        'intKeys': {1: 'one'},
        'object': const _Point(),
      },
    );

    // Assert
    expect(currentEntries().single.data, {
      'nan': 'NaN',
      'infinity': 'Infinity',
      'duration': 1500000,
      'set': [1, 2],
      'severity': 'fatal',
      'local': '2026-03-29T01:30:00.000Z',
      'intKeys': '{1: one}',
      'object': 'Point(1, 2)',
    });
  });

  test('data holding itself is not written, and the log goes on', () async {
    // Arrange
    await startLog();
    final data = <String, Object?>{};
    data['self'] = data;

    // Act
    Logan.info(message: 'Cyclic.', data: data);
    Logan.info(message: 'Next.');

    // Assert
    expect(currentMessages(), ['Next.']);
  });

  test('data whose value throws in toString is not written, and the log goes '
      'on', () async {
    // Arrange
    await startLog();

    // Act
    Logan.info(message: 'Bad value.', data: {'value': _ThrowingError()});
    Logan.info(message: 'Next.');

    // Assert
    expect(currentMessages(), ['Next.']);
  });

  test('the data map is copied, so a later change does not reach the '
      'entry', () async {
    // Arrange
    await startLog();
    final data = <String, Object?>{'items': 1};

    // Act
    Logan.info(message: 'Snapshot.', data: data);
    data['items'] = 2;

    // Assert
    expect(currentEntries().single.data, {'items': 1});
  });

  test('a thousand tasks logging at once lose nothing and share no id', () async {
    // Arrange
    await startLog();
    final random = Random(7);

    // Act
    await Future.wait([
      for (var task = 0; task < 1000; task++)
        Future<void>.delayed(Duration(microseconds: random.nextInt(2000)), () => Logan.info(message: 'Task $task.')),
    ]);

    // Assert
    final entries = currentEntries();
    final ids = entries.map((entry) => entry.id.value).toList();
    expect(entries, hasLength(1000));
    expect(ids.toSet(), hasLength(1000));
    expect(ids, orderedEquals([...ids]..sort()));
    expect(entries.map((entry) => entry.message).toSet(), {for (var task = 0; task < 1000; task++) 'Task $task.'});
  });

  test('entries keep the order they were written in, with a growing '
      'elapsed time', () async {
    // Arrange
    await startLog();

    // Act
    for (var index = 0; index < 200; index++) {
      Logan.info(message: '$index');
    }

    // Assert
    final entries = currentEntries();
    expect(currentMessages(), [for (var index = 0; index < 200; index++) '$index']);
    for (var index = 1; index < entries.length; index++) {
      expect(entries[index].elapsed, greaterThanOrEqualTo(entries[index - 1].elapsed));
    }
  });

  test('an entry is stored in UTC', () async {
    // Arrange
    await startLog();

    // Act
    Logan.info(message: 'When.');

    // Assert
    expect(currentEntries().single.time.isUtc, isTrue);
  });

  test('a writer without a tag writes entries without one', () async {
    // Arrange
    await startLog();
    const writer = LogWriter();

    // Act
    writer
      ..trace(message: 't')
      ..debug(message: 'd')
      ..info(message: 'i')
      ..warning(message: 'w')
      ..error(message: 'e')
      ..fatal(message: 'f');

    // Assert
    expect(currentEntries().map((entry) => entry.tag), everyElement(isNull));
    expect(currentMessages(), ['t', 'd', 'i', 'w', 'e', 'f']);
  });

  test('an empty tag is kept as an empty tag', () async {
    // Arrange
    await startLog();

    // Act
    Logan.info(message: 'Empty tag.', tag: const LogTag(''));

    // Assert
    expect(currentEntries().single.tag, const LogTag(''));
  });
}

final class _ThrowingError extends Error {
  @override
  String toString() => throw StateError('toString is broken');
}

final class _ThrowingTrace implements StackTrace {
  @override
  String toString() => throw StateError('toString is broken');
}

final class _LoggingError extends Error {
  @override
  String toString() {
    Logan.info(message: 'Inner, from toString.');
    return 'LoggingError';
  }
}

final class _Point {
  const _Point();

  @override
  String toString() => 'Point(1, 2)';
}
