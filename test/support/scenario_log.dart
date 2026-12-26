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

import 'dart:io';

import 'package:clock/clock.dart';
import 'package:fiber_log/fiber_log.dart';
import 'package:fiber_log/testing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/common.dart' show CommonDatabase;
import 'package:sqlite3/sqlite3.dart';

/// Starts Logan on [database], an empty database in memory when left out,
/// with a device that reports nothing unless [device] is given, keeping
/// the entries for [keepFor], printing nothing.
Future<void> startLog({
  CommonDatabase? database,
  LogDeviceSource device = const LogDeviceSource.none(),
  Duration keepFor = LogOptions.defaultKeepFor,
  bool isPrintingToConsole = false,
}) => startLogForTest(
  options: LogOptions(keepFor: keepFor, isPrintingToConsole: isPrintingToConsole),
  database: database ?? sqlite3.openInMemory(),
  device: device,
);

/// The entries of the run [run], the oldest first.
List<LogEntry> entriesOf(RunId run) => Logan.logs.where(LogQuery(runs: {run}, order: LogOrder.oldestFirst)).value;

/// The entries of the current run, the oldest first.
List<LogEntry> currentEntries() => entriesOf(Logan.run!.id);

/// Every run kept, the latest launched first.
List<LogRun> keptRuns() => Logan.logs.runSummaries.value.map((summary) => summary.run).toList();

/// The messages of the current run, the oldest first.
List<String> currentMessages() => currentEntries().map((entry) => entry.message).toList();

/// Writes an info entry saying [message] at [time], as the clock of the
/// device would have it.
void writeAt({required DateTime time, required String message}) =>
    withClock(Clock.fixed(time), () => Logan.info(message: message));

/// Lets the microtasks and the events of the streams run.
Future<void> settle() => Future<void>.delayed(Duration.zero);

/// The messages of [entries], in their order.
List<String> messagesOf(Iterable<LogEntry> entries) => entries.map((entry) => entry.message).toList();

/// A matcher of a [LogException] of [code].
Matcher isLogException(LogErrorCode code) => isA<LogException>().having((failure) => failure.code, 'code', code);

/// A matcher of a function that throws a [LogException] of [code].
Matcher throwsLogException(LogErrorCode code) => throwsA(isLogException(code));

/// A matcher of a stream that adds a [LogException] of [code], then
/// ends.
Matcher failsThenEnds(LogErrorCode code) => emitsInOrder([emitsError(isLogException(code)), emitsDone]);

/// A database file of a temporary folder, opened again by each run as the
/// app opens it at each launch, and deleted after the test once Logan is
/// disposed.
final class DatabaseFile {
  final Directory _folder;

  /// A file in a new temporary folder.
  DatabaseFile() : _folder = Directory.systemTemp.createTempSync('log') {
    addTearDown(() async {
      await Logan.dispose();
      _folder.deleteSync(recursive: true);
    });
  }

  /// The path of the file.
  String get path => '${_folder.path}/app.sqlite';

  /// A new connection to the file, unencrypted.
  Database open() => sqlite3.open(path);

  /// Runs [statement] on its own connection, as another writer would.
  void execute(String statement) {
    final database = open();
    try {
      database.execute(statement);
    } finally {
      database.close();
    }
  }

  /// Deletes the file and its journals.
  void delete() {
    for (final suffix in const ['', '-wal', '-shm', '-journal']) {
      final file = File('$path$suffix');
      if (file.existsSync()) {
        file.deleteSync();
      }
    }
  }
}
