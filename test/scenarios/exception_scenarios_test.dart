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

import 'package:fiber_database/fiber_database.dart' show DatabaseWriteRejectedError;
import 'package:fiber_log/fiber_log.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/common.dart' show SqliteException;

import '../support/scenario_log.dart';

TypeMatcher<LogException> _failure({required LogErrorCode code, Matcher cause = isNull}) => isA<LogException>()
    .having((failure) => failure.code, 'code', code)
    .having((failure) => failure.cause, 'cause', cause)
    .having((failure) => failure.message, 'message', isNotEmpty)
    .having((failure) => failure.toString(), 'toString', startsWith('LogException(${code.name}): '));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(Logan.dispose);

  test('every invalid query names its problem and has no cause', () async {
    // Arrange
    await startLog();
    final reads = <Object? Function()>[
      () => Logan.logs.latest(-1).value,
      () => Logan.logs.where(const LogQuery(offset: -1)).value,
      () => Logan.logs.where(const LogQuery(limit: -3)).count.value,
      () => Logan.logs.where(LogQuery(from: DateTime.utc(2027), to: DateTime.utc(2026))).isExisting.value,
      () => Logan.logs.where(const LogQuery(limit: -1)).statistics.value,
      () => Logan.logs.page(const LogPageRequest(size: -1)).value,
      () => Logan.logs.page(const LogPageRequest(query: LogQuery(offset: -1))).value,
      () => Logan.logs.tail(const LogQuery(limit: -1)),
      () => Logan.logs.toJson(const LogQuery(limit: -1)),
      () => Logan.logs.between(start: DateTime.utc(2027), end: DateTime.utc(2026)).value,
    ];

    // Act
    final failures = <Object?>[];
    for (final read in reads) {
      try {
        read();
      } on LogException catch (failure) {
        failures.add(failure);
      }
    }

    // Assert
    expect(failures, hasLength(reads.length));
    expect(failures, everyElement(_failure(code: LogErrorCode.invalidQuery)));
  });

  test('a write of the logs refused by SQLite throws an unavailable '
      'LogException with the refusal of the database', () async {
    // Arrange
    final file = DatabaseFile();
    final connection = file.open();
    await startLog(database: connection);
    Logan.info(message: 'Kept.');
    connection.execute(
      'CREATE TRIGGER refuse BEFORE DELETE ON logan_entries '
      "BEGIN SELECT RAISE(ABORT, 'refused'); END",
    );

    // Act
    final failures = <Object?>[];
    for (final clear in <int Function()>[
      Logan.logs.all.delete,
      () => Logan.logs.run(Logan.run!.id).delete(),
      () => Logan.logs.before(DateTime.utc(3000)).delete(),
    ]) {
      try {
        clear();
      } on LogException catch (failure) {
        failures.add(failure);
      }
    }

    // Assert
    expect(failures, hasLength(2));
    expect(
      failures,
      everyElement(
        _failure(
          code: LogErrorCode.unavailable,
          cause: isA<DatabaseWriteRejectedError>(),
        ).having((failure) => failure.message, 'message', contains('be cleared')),
      ),
    );
    expect(messagesOf(Logan.logs.all.value), ['Kept.']);
  });

  test('every read of a dropped table throws an unavailable LogException', () async {
    // Arrange
    final file = DatabaseFile();
    await startLog(database: file.open());
    file.execute('DROP TABLE logan_entries');
    final reads = <Object? Function()>[
      () => Logan.logs.key(const LogId(1)).value,
      () => Logan.logs.all.value,
      () => Logan.logs.count.value,
      () => Logan.logs.isExisting.value,
      () => Logan.logs.page(const LogPageRequest()).value,
      () => Logan.logs.runSummaries.value,
      () => Logan.logs.runSummary(Logan.run!.id).value,
      () => Logan.logs.statistics.value,
      () => Logan.logs.toJson(),
    ];

    // Act
    final failures = <Object?>[];
    for (final read in reads) {
      try {
        read();
      } on LogException catch (failure) {
        failures.add(failure);
      }
    }

    // Assert
    expect(failures, hasLength(reads.length));
    expect(failures, everyElement(_failure(code: LogErrorCode.unavailable, cause: isA<SqliteException>())));
  });

  test('a keepFor of zero names the problem and has no cause', () async {
    // Arrange
    const keepFor = Duration.zero;

    // Act
    Future<void> start() => startLog(keepFor: keepFor);

    // Assert
    await expectLater(start, throwsA(_failure(code: LogErrorCode.invalidKeepFor)));
  });

  test('every code has a message that says what to do', () {
    // Arrange
    final failures = <LogException>[
      const LogException.notInitialized(),
      LogException.invalidKeepFor(Duration.zero),
      LogException.invalidQuery('limit is -1.'),
      const LogException.noFileSystem(),
    ];

    // Act
    final codes = failures.map((failure) => failure.code).toSet();

    // Assert
    expect(codes, hasLength(failures.length));
    for (final failure in failures) {
      expect(failure.message, endsWith('.'));
      expect(failure.cause, isNull);
      expect(failure.causeStackTrace, isNull);
    }
  });
}
