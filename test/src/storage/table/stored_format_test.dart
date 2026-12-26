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

import 'package:fiber_log/gen/database/schema.g.dart';
import 'package:fiber_log/src/storage/log_storage.dart';
import 'package:fiber_log/src/storage/value/context_id.dart';
import 'package:fiber_log/src/storage/value/run_ending.dart';
import 'package:fiber_log/src/storage/value/run_id.dart';
import 'package:fiber_log/src/storage/value/severity_rank.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

import '../../../support/log_rows.dart';

void main() {
  late Database database;
  late LogStorage storage;

  setUp(() async {
    database = sqlite3.openInMemory();
    storage = LogStorage();
    await storage.initialize(database: database);
  });

  tearDown(() => storage.dispose());

  List<String> namesOf(String type) => database
      .select(
        "SELECT name FROM sqlite_master WHERE type = ? AND name LIKE 'logan_%' "
        'ORDER BY name',
        [type],
      )
      .map((row) => row['name'] as String)
      .toList();

  test('the history of the module log is still at version 3', () {
    // Arrange
    const history = databaseHistory;

    // Act
    final versions = history.versions.map((version) => version.version).toList();

    // Assert
    expect(history.module, 'logan');
    expect(versions, [1, 2, 3]);
  });

  test('the tables and their indexes keep their names', () {
    // Arrange
    const tables = ['logan_contexts', 'logan_entries', 'logan_runs'];

    // Act
    final names = namesOf('table');

    // Assert
    expect(names, tables);
    expect(namesOf('index'), [
      'logan_contexts_run_id_index',
      'logan_entries_context_id_index',
      'logan_entries_run_id_id_index',
      'logan_entries_run_id_severity_index',
      'logan_entries_severity_id_index',
      'logan_entries_tag_id_index',
      'logan_entries_time_index',
    ]);
  });

  test('a run, a context and an entry are stored as before the split', () {
    // Arrange
    final startedAt = DateTime.utc(2026, 11, 27, 9);
    storage.runs.insert(runRow(id: 'a', startedAt: startedAt, ending: RunEnding.crashed));
    final context = storage.contexts.insert(run: const RunId('a'), json: '{"route":"/cart"}');

    // Act
    storage.entries.insert(
      entryDraft(
        run: const RunId('a'),
        context: context,
        message: 'Paid.',
        time: startedAt,
        severity: errorRank,
        tag: 'network',
        error: '{"type":"E"}',
      ),
    );

    // Assert
    final run = database.select('SELECT * FROM logan_runs').single;
    expect(run['id'], 'a');
    expect(run['started_at'], startedAt.microsecondsSinceEpoch);
    expect(run['ending'], 'crashed');
    final entry = database.select('SELECT * FROM logan_entries').single;
    expect(entry['run_id'], 'a');
    expect(entry['context_id'], context.value);
    expect(entry['time'], startedAt.microsecondsSinceEpoch);
    expect(entry['elapsed'], 0);
    expect(entry['severity'], 4);
    expect(entry['tag'], 'network');
    expect(entry['message'], 'Paid.');
    expect(entry['error'], '{"type":"E"}');
    final stored = database.select('SELECT * FROM logan_contexts').single;
    expect(stored['json'], '{"route":"/cart"}');
  });

  test('rows written by an earlier version read back through the DAOs', () {
    // Arrange
    final time = DateTime.utc(2026, 11, 27, 10);
    database
      ..execute(
        'INSERT INTO logan_runs (id, started_at, ending, app, device) '
        "VALUES ('old', ?, 'stoppedInBackground', '{}', '{}')",
        [time.microsecondsSinceEpoch],
      )
      ..execute("INSERT INTO logan_contexts (id, run_id, json) VALUES (7, 'old', '{}')")
      ..execute(
        'INSERT INTO logan_entries '
        '(run_id, context_id, time, elapsed, severity, tag, message) '
        "VALUES ('old', 7, ?, 1000000, 5, 'lifecycle', 'Paused.')",
        [time.microsecondsSinceEpoch],
      );

    // Act
    final run = storage.runs.key(const RunId('old')).get();
    final entry = storage.entries.run(const RunId('old')).last();

    // Assert
    expect(run?.ending, RunEnding.stoppedInBackground);
    expect(run?.startedAt, time);
    expect(entry?.entry.severity, const SeverityRank(5));
    expect(entry?.entry.tag, 'lifecycle');
    expect(entry?.entry.elapsed, const Duration(seconds: 1));
    expect(entry?.entry.time, time);
    expect(entry?.context.id, const ContextId(7));
  });
}
