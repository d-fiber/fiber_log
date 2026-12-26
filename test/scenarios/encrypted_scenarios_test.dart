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

import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:fiber_database/fiber_database.dart';
import 'package:fiber_log/fiber_log.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart' hide Database;

import '../support/scenario_log.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory folder;
  late MemoryKeyStore keys;

  File databaseFile() => File('${folder.path}/${Database.fileName}');

  Future<void> launch([DatabaseKeyStore? store]) => Logan.initializeWith(
    options: const LogOptions(isPrintingToConsole: false),
    database: null,
    device: const LogDeviceSource.none(),
    keys: store ?? keys,
  );

  setUp(() {
    folder = Directory.systemTemp.createTempSync('log_encrypted');
    keys = MemoryKeyStore();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      _pathProvider,
      (_) async => folder.path,
    );
  });

  tearDown(() async {
    await Logan.dispose();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(_pathProvider, null);
    folder.deleteSync(recursive: true);
  });

  test('the file on disk holds none of the messages', () async {
    // Arrange
    await launch();
    Logan.info(message: 'card 4970 declined');

    // Act
    await Logan.dispose();

    // Assert
    final bytes = latin1.decode(databaseFile().readAsBytesSync());
    expect(bytes, isNot(contains('card 4970 declined')));
    expect(keys.key, isNotNull);
  });

  test('the entries are read back at the next launch with the same '
      'key', () async {
    // Arrange
    await launch();
    final firstRunId = Logan.run!.id;
    Logan.info(message: 'Before the restart.');
    await Logan.dispose();

    // Act
    await launch();

    // Assert
    expect(Logan.run!.previousRunId, firstRunId);
    expect(entriesOf(firstRunId).map((entry) => entry.message), ['Before the restart.']);
  });

  test('a lost key starts a new database without the older runs', () async {
    // Arrange
    await launch();
    Logan.info(message: 'Unreadable after the key is lost.');
    await Logan.dispose();

    // Act
    await launch(MemoryKeyStore());

    // Assert
    expect(keptRuns(), hasLength(1));
    expect(Logan.run!.previousRunId, isNull);
  });

  test('a file whose first page was overwritten starts a new '
      'database', () async {
    // Arrange
    await launch();
    await Logan.dispose();
    final file = databaseFile();
    final bytes = file.readAsBytesSync();
    final random = Random(1);
    for (var index = 0; index < 512; index++) {
      bytes[index] = random.nextInt(256);
    }
    file.writeAsBytesSync(bytes);

    // Act
    await launch();

    // Assert
    expect(keptRuns(), hasLength(1));
  });

  test('a file damaged after its first page makes every launch throw the '
      'error of SQLite, and keeps the entries in memory', () async {
    // Arrange
    await launch();
    for (var index = 0; index < 200; index++) {
      Logan.info(message: 'Entry $index ${'x' * 200}');
    }
    await Logan.dispose();
    final file = databaseFile();
    final bytes = file.readAsBytesSync();
    final random = Random(2);
    for (var index = 4096; index < bytes.length; index++) {
      bytes[index] = random.nextInt(256);
    }
    file.writeAsBytesSync(bytes);
    Logan.info(message: 'Waiting in memory.');
    final corrupt = throwsA(
      isA<LogException>()
          .having((failure) => failure.code, 'code', LogErrorCode.unavailable)
          .having(
            (failure) => failure.cause,
            'cause',
            isA<SqliteException>().having((error) => error.resultCode, 'resultCode', SqlError.SQLITE_CORRUPT),
          ),
    );

    // Act
    final first = launch();

    // Assert
    await expectLater(first, corrupt);
    await expectLater(launch(), corrupt);
    await launch(MemoryKeyStore());
    expect(currentEntries().map((entry) => entry.message), [
      'Waiting in memory.',
      'The database of the app could not be read and started over empty: the logs kept before are lost.',
    ]);
  });

  test('a key store that refuses the key gives a typed error, and the '
      'entries wait for the next try', () async {
    // Arrange
    Logan.info(message: 'Kept for the next try.');
    final refusing = MemoryKeyStore()..isRefusing = true;

    // Act
    final starting = launch(refusing);

    // Assert
    await expectLater(
      starting,
      throwsA(
        isA<LogException>()
            .having((failure) => failure.code, 'code', LogErrorCode.keyUnavailable)
            .having((failure) => failure.cause, 'cause', isA<DatabaseKeyUnavailableError>()),
      ),
    );
    await launch();
    expect(currentEntries().map((entry) => entry.message), ['Kept for the next try.']);
  });
}

const MethodChannel _pathProvider = MethodChannel('plugins.flutter.io/path_provider');
