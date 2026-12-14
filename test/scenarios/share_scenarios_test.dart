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

import 'package:fiber_log/fiber_log.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../support/scenario_log.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(Log.dispose);

  test('the JSON escapes quotes, backslashes, newlines and control '
      'characters, and reads back as written', () async {
    // Arrange
    await startLog();
    const message =
        'He said "pay", then \\ left,\nwith a tab\t, a null\u0000 '
        'and a bell\u0007; a,b;c|d';
    Log.info(message: message, data: {'csv': 'a,"b",c\r\n'});

    // Act
    final json = Log.logs.toJson();

    // Assert
    final entry = _entriesOf(json).single;
    expect(entry['message'], message);
    expect(entry['data'], {'csv': 'a,"b",c\r\n'});
    expect(json, isNot(contains('\u0000')));
  });

  test('the JSON keeps emoji and right to left text', () async {
    // Arrange
    await startLog();
    Log.info(message: '💳 مرحبا');

    // Act
    final json = Log.logs.toJson();

    // Assert
    expect(_entriesOf(json).single['message'], '💳 مرحبا');
  });

  test('the JSON of every entry gives every run with an entry, the latest '
      'launched first', () async {
    // Arrange
    final file = DatabaseFile();
    await startLog(database: file.open());
    final firstRunId = Log.run!.id;
    Log.info(message: 'In the first run.');
    await Log.dispose();
    await startLog(database: file.open());
    Log.info(message: 'In the second run.');

    // Act
    final json = Log.logs.toJson();

    // Assert
    expect(_runsOf(json).map((run) => run['id']), [Log.run!.id.value, firstRunId.value]);
  });

  test('the JSON of named runs gives each run kept, even without a matching '
      'entry, and leaves an unknown run out', () async {
    // Arrange
    final file = DatabaseFile();
    await startLog(database: file.open());
    final firstRunId = Log.run!.id;
    Log.info(message: 'Only info.');
    await Log.dispose();
    await startLog(database: file.open());
    final run = Log.run!;

    // Act
    final json = Log.logs.toJson(
      LogQuery(runs: {run.id, ?run.previousRunId, const RunId('missing')}, minSeverity: LogSeverity.error),
    );

    // Assert
    final runs = _runsOf(json);
    expect(runs.map((run) => run['id']), [run.id.value, firstRunId.value]);
    expect(runs.map((run) => run['entries']), everyElement(isEmpty));
  });

  test('the JSON of a query no entry matches has no runs', () async {
    // Arrange
    await startLog();
    Log.info(message: 'Not matched.');

    // Act
    final json = Log.logs.toJson(const LogQuery(text: 'missing'));

    // Assert
    expect(_runsOf(json), isEmpty);
  });

  test('the JSON keeps the entries from a severity on, in the order they '
      'were written', () async {
    // Arrange
    await startLog();
    for (final severity in LogSeverity.values) {
      Log.log(severity: severity, message: severity.name);
    }

    // Act
    final json = Log.logs.toJson(const LogQuery(minSeverity: LogSeverity.error));

    // Assert
    expect(_entriesOf(json).map((entry) => entry['message']), ['error', 'fatal']);
  });

  test('the JSON has the same shape as the export of version 1', () async {
    // Arrange
    await startLog();
    Log.info(message: 'Shaped.');

    // Act
    final json = jsonDecode(Log.logs.toJson()) as Map<String, Object?>;

    // Assert
    expect(json.keys, ['format', 'version', 'exportedAt', 'runs']);
    expect(json['format'], 'log');
    expect(json['version'], 1);
    final run = _runsOf(Log.logs.toJson()).single;
    expect(run.keys, containsAll(['id', 'startedAt', 'ending', 'app', 'device', 'entries']));
    expect(
      _entriesOf(Log.logs.toJson()).single.keys,
      containsAll(['id', 'runId', 'time', 'elapsedMicroseconds', 'severity', 'message', 'context']),
    );
  });

  test('an entry has its context only when it changed since the entry '
      'before', () async {
    // Arrange
    await startLog();
    Log.info(message: 'First.');
    Log.info(message: 'Same screen.');
    Log.setRoute('/cart');
    Log.info(message: 'New screen.');

    // Act
    final entries = _entriesOf(Log.logs.toJson());

    // Assert
    expect(entries.map((entry) => entry.containsKey('context')), [true, false, true]);
  });

  test('an entry whose context is hidden by the severity filter is written '
      'on the next entry kept', () async {
    // Arrange
    await startLog();
    Log.setRoute('/a');
    Log.debug(message: 'Hidden on /a.');
    Log.setRoute('/b');
    Log.error(message: 'Shown on /b.');

    // Act
    final entries = _entriesOf(Log.logs.toJson(const LogQuery(minSeverity: LogSeverity.error)));

    // Assert
    final context = entries.single['context']! as Map<String, Object?>;
    expect(context['route'], '/b');
  });

  test('times are written in UTC with the Z suffix, whatever the time '
      'zone', () async {
    // Arrange
    await startLog();
    Log.info(message: 'When.');

    // Act
    final json = jsonDecode(Log.logs.toJson()) as Map<String, Object?>;

    // Assert
    final run = _runsOf(Log.logs.toJson()).single;
    expect(json['exportedAt']! as String, endsWith('Z'));
    expect(run['startedAt']! as String, endsWith('Z'));
    expect(_entriesOf(Log.logs.toJson()).single['time']! as String, endsWith('Z'));
  });

  test('the JSON reads back into the same entries', () async {
    // Arrange
    await startLog();
    Log.error(
      message: 'Parse failed.',
      error: const FormatException('bad'),
      stackTrace: StackTrace.current,
      tag: const LogTag('api'),
      data: {'status': 500},
    );
    final written = Log.logs.latest(1).value.single;

    // Act
    final read = LogEntry.fromJson(_entriesOf(Log.logs.toJson()).single);

    // Assert
    expect(read.id, written.id);
    expect(read.time, written.time);
    expect(read.elapsed, written.elapsed);
    expect(read.tag, written.tag);
    expect(read.error!.stackTrace, written.error!.stackTrace);
    expect(read.data, written.data);
    expect(read.context, written.context);
  });

  group('writeFile', () {
    late Directory folder;

    setUp(() {
      folder = Directory.systemTemp.createTempSync('log_export');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        _pathProvider,
        (call) async => folder.path,
      );
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(_pathProvider, null);
      folder.deleteSync(recursive: true);
    });

    test('writes the JSON of every entry to a file named after the current '
        'run', () async {
      // Arrange
      await startLog();
      Log.info(message: 'In the file.');

      // Act
      final path = await Log.logs.writeFile();

      // Assert
      expect(p.basename(path), 'log-${Log.run!.id.value}.json');
      expect(p.dirname(path), folder.path);
      expect(File(path).readAsStringSync(), contains('In the file.'));
    });

    test('never writes outside the temporary folder, whatever the run '
        'id', () async {
      // Arrange
      await startLog();

      // Act
      final path = await Log.logs.writeFile(const LogQuery(runs: {RunId('../../escape/x')}));

      // Assert
      expect(p.dirname(path), folder.path);
      expect(p.basename(path), 'log-______escape_x.json');
    });

    test('a file of one run is named after that run', () async {
      // Arrange
      final file = DatabaseFile();
      await startLog(database: file.open());
      final firstRunId = Log.run!.id;
      await Log.dispose();
      await startLog(database: file.open());

      // Act
      final path = await Log.logs.writeFile(LogQuery(runs: {firstRunId}));

      // Assert
      expect(p.basename(path), 'log-${firstRunId.value}.json');
    });

    test('a file that cannot be written throws an unavailable '
        'LogException', () async {
      // Arrange
      await startLog();
      folder.deleteSync(recursive: true);

      // Act
      Future<String> write() => Log.logs.writeFile();

      // Assert
      await expectLater(
        write,
        throwsA(
          isA<LogException>()
              .having((failure) => failure.code, 'code', LogErrorCode.unavailable)
              .having((failure) => failure.cause, 'cause', isA<FileSystemException>())
              .having((failure) => failure.message, 'message', contains('be written to a file')),
        ),
      );
      folder.createSync();
    });

    test('writing it twice replaces the first file', () async {
      // Arrange
      await startLog();
      await Log.logs.writeFile();
      Log.info(message: 'Added after the first file.');

      // Act
      final path = await Log.logs.writeFile();

      // Assert
      expect(folder.listSync(), hasLength(1));
      expect(File(path).readAsStringSync(), contains('Added after the first file.'));
    });
  });
}

const MethodChannel _pathProvider = MethodChannel('plugins.flutter.io/path_provider');

List<Map<String, Object?>> _runsOf(String json) => [
  for (final run in (jsonDecode(json) as Map<String, Object?>)['runs']! as List<Object?>) run! as Map<String, Object?>,
];

List<Map<String, Object?>> _entriesOf(String json) => [
  for (final entry in _runsOf(json).first['entries']! as List<Object?>) entry! as Map<String, Object?>,
];
