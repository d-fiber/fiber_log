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

/// The analyzer resolves the group, which takes long on a busy machine.
@Timeout(Duration(minutes: 2))
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../support/builder/log_fixture.dart';

/// The words of the watch family, which `stream` and `follow` replace.
const List<String> _retiredStreamWords = ['watch', 'watched', 'watcher', 'watching', 'watches', 'watchable'];

/// The names of `dart:core` that end with a scope word and that the
/// generated code may call.
const List<String> _coreNames = ['hashAll', 'hashAllUnordered', 'addAll', 'containsAll', 'replaceAll', 'forEach'];

/// The generated libraries of the package: the tables of the database in
/// `lib`, the parts of the `@Log` groups of the tests.
List<File> _generatedFiles() => ['lib', 'test']
    .expand((folder) => Directory(folder).listSync(recursive: true).whereType<File>())
    .where((file) => file.path.endsWith('.g.dart'))
    .toList();

/// The lower-case words of [identifier], split at each capital letter and
/// each underscore.
List<String> _wordsOf(String identifier) => identifier
    .replaceAllMapped(RegExp('([a-z0-9])([A-Z])'), (match) => '${match[1]}_${match[2]}')
    .split('_')
    .where((word) => word.isNotEmpty)
    .map((word) => word.toLowerCase())
    .toList();

/// The names of [code] that break the naming rules: a word of the watch
/// family, an `open` of setup, or a member named after its scope. The
/// texts of the messages are left out: they are words of the app, not
/// names of the code.
List<String> _bannedNamesOf(String code) {
  final names = code.replaceAll(RegExp(r"'(?:[^'\\\n]|\\.)*'"), "''");
  final identifiers = RegExp(r'[A-Za-z_$][A-Za-z0-9_$]*').allMatches(names).map((match) => match[0]!).toSet();
  return identifiers.where((identifier) {
    final words = _wordsOf(identifier);
    final isRetiredStreamWord = words.any(_retiredStreamWords.contains);
    final isOpen = words.firstOrNull == 'open' || identifier == 'isOpen' || identifier == 'isOpened';
    final isScoped = RegExp(r'^_?[a-z]+(All|Each|Many)$').hasMatch(identifier) && !_coreNames.contains(identifier);
    return isRetiredStreamWord || isOpen || isScoped;
  }).toList();
}

/// A group with a message of each level, of each shape of value, and with
/// a default value, an error and a stack trace.
const String _everyShape = '''
enum SyncFailure { offline }

@Log(tag: 'sync')
abstract final class SyncLogs {
  @TraceLog('Sync of {count} items started.')
  void started({required int count});

  @DebugLog('Batch {index} of {ratio} sent.')
  void batchSent({required int index, double? ratio});

  @InfoLog('Sync of {tags} done.')
  void done({required List<String> tags, int attempts = 1});

  @WarningLog('Sync refused: {reason}.')
  void refused({required SyncFailure reason, List<SyncFailure>? others, Object? error});

  @ErrorLog('Sync failed.')
  void failed({Object? error, StackTrace? stackTrace});

  @FatalLog('Store lost.')
  void storeLost({Object? error, StackTrace? stackTrace});
}
''';

void main() {
  late LogFixture fixture;

  setUpAll(() => fixture = LogFixture.create());
  tearDownAll(() => fixture.dispose());

  test('the check finds each kind of banned name, and passes the names of dart:core', () {
    // Arrange
    const code = '''
Stream<List<LogEntry>> watchEntries() => entries.watched;
static Future<LoganTables> open() async => LoganTables.openInMemory(isOpen: true);
void deleteAll() => upsertEach(insertMany);
int get hashCode => Object.hashAll([stopwatch, opener]);
''';

    // Act
    final banned = _bannedNamesOf(code);

    // Assert
    expect(banned, [
      'watchEntries',
      'watched',
      'open',
      'openInMemory',
      'isOpen',
      'deleteAll',
      'upsertEach',
      'insertMany',
    ]);
  });

  test('the part the builder writes for a group holds no banned name', () async {
    // Act
    final outcome = await fixture.compile(body: _everyShape, name: 'sync_logs');

    // Assert
    expect(outcome.problems, isEmpty, reason: '$outcome');
    expect(_bannedNamesOf(outcome.part!), isEmpty);
  });

  test('the part the builder writes analyzes with no diagnostic', () async {
    // Act
    final outcome = await fixture.compile(body: _everyShape, name: 'shape_logs');

    // Assert
    expect(outcome.partDiagnostics, isEmpty, reason: '$outcome');
  });

  test('the part of a group named with a prefix analyzes with no diagnostic', () async {
    // Act
    final outcome = await fixture.compile(
      logImport: "import 'package:fiber_log/write.dart' as log;",
      body: '''
@log.Log(tag: 'cache')
abstract final class CacheLogs {
  @log.InfoLog('Cache built.')
  void built();
}
''',
      name: 'cache_logs',
    );

    // Assert
    expect(outcome.partDiagnostics, isEmpty, reason: '$outcome');
  });

  test('the header of the part silences the lints and nothing else', () async {
    // Act
    final outcome = await fixture.compile(body: _everyShape, name: 'header_logs');

    // Assert
    expect(outcome.part!.split('\n').where((line) => line.contains('ignore')).toList(), [
      '// ignore_for_file: type=lint',
    ]);
  });

  test('the generated libraries hold no watch word, no open of setup and no scoped member', () {
    // Arrange
    final files = _generatedFiles();

    // Act
    final banned = {for (final file in files) file.path: _bannedNamesOf(file.readAsStringSync())}
      ..removeWhere((_, names) => names.isEmpty);

    // Assert
    expect(files.map((file) => p.basename(file.path)), containsAll(['tables.g.dart', 'task_logs.g.dart']));
    expect(banned, isEmpty);
  });
}
