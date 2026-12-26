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

import 'package:fiber_database/fiber_database.dart';
import 'package:fiber_log/fiber_log.dart';
import 'package:fiber_log/src/error/log_exception_of.dart';
import 'package:fiber_log/src/error/log_operation.dart';
import 'package:flutter_test/flutter_test.dart';

LogException _thrownFor({required Object error, required StackTrace stackTrace}) {
  try {
    throwAsLogException(error: error, stackTrace: stackTrace, during: LogOperation.initialize);
  } on LogException catch (thrown) {
    return thrown;
  }
}

Matcher _translated({required LogErrorCode code, required Object cause, required StackTrace stackTrace}) =>
    isA<LogException>()
        .having((failure) => failure.code, 'code', code)
        .having((failure) => failure.cause, 'cause', same(cause))
        .having((failure) => failure.causeStackTrace, 'stack', same(stackTrace));

void main() {
  final stackTrace = StackTrace.current;

  test('an app built without encryption gives notEncrypted, whose message '
      'says what to add', () {
    // Arrange
    final cause = DatabaseNotEncryptedError();

    // Act
    final thrown = _thrownFor(error: cause, stackTrace: stackTrace);

    // Assert
    expect(thrown, _translated(code: LogErrorCode.notEncrypted, cause: cause, stackTrace: stackTrace));
    expect(thrown.message, contains('source: sqlite3mc'));
  });

  test('a key store that refuses the key gives keyUnavailable with its '
      'cause', () {
    // Arrange
    final cause = DatabaseKeyUnavailableError(Exception('locked'));

    // Act
    final thrown = _thrownFor(error: cause, stackTrace: stackTrace);

    // Assert
    expect(thrown, _translated(code: LogErrorCode.keyUnavailable, cause: cause, stackTrace: stackTrace));
  });

  test('logs of a newer version give newerVersion with its cause', () {
    // Arrange
    final cause = DatabaseDowngradeError(module: ModuleName('logan'), stored: 3, known: 2);

    // Act
    final thrown = _thrownFor(error: cause, stackTrace: stackTrace);

    // Assert
    expect(thrown, _translated(code: LogErrorCode.newerVersion, cause: cause, stackTrace: stackTrace));
  });

  test('any other failure gives unavailable, whose message says what Logan '
      'tried', () {
    // Arrange
    const cause = FormatException('disk');

    // Act
    final thrown = _thrownFor(error: cause, stackTrace: stackTrace);

    // Assert
    expect(thrown, _translated(code: LogErrorCode.unavailable, cause: cause, stackTrace: stackTrace));
    expect(thrown.message, contains('be opened'));
  });

  test('no message names what failed below Logan', () {
    // Arrange
    final causes = <Object>[
      DatabaseNotEncryptedError(),
      DatabaseKeyUnavailableError(Exception('locked')),
      DatabaseDowngradeError(module: ModuleName('logan'), stored: 3, known: 2),
      const FormatException('disk'),
    ];

    // Act
    final messages = causes.map((cause) => _thrownFor(error: cause, stackTrace: stackTrace).message).toList();

    // Assert
    for (final message in messages) {
      expect(message, isNot(contains('Database')));
      expect(message, isNot(contains('database')));
    }
  });

  test('a LogException is thrown as it is, and its text shows its code '
      'and its message', () {
    // Arrange
    final failure = LogException.invalidQuery('limit is -1.');

    // Act
    final thrown = _thrownFor(error: failure, stackTrace: stackTrace);

    // Assert
    expect(thrown, same(failure));
    expect(thrown.toString(), startsWith('LogException(invalidQuery): '));
  });
}
