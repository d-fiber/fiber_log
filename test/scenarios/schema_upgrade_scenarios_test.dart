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
import 'package:flutter_test/flutter_test.dart';

import '../support/scenario_log.dart';

/// The indexes each past version of the module did not have yet.
const Map<int, List<String>> _missingIndexes = {
  1: [
    'logan_entries_time_index',
    'logan_entries_context_id_index',
    'logan_entries_severity_id_index',
    'logan_entries_tag_id_index',
    'logan_entries_run_id_id_index',
  ],
  2: ['logan_entries_severity_id_index', 'logan_entries_tag_id_index', 'logan_entries_run_id_id_index'],
};

List<String> _schemaOf(DatabaseFile file) {
  final connection = file.open();
  try {
    return connection
        .select(
          "SELECT type, name, sql FROM sqlite_master WHERE name LIKE 'logan_%' "
          'ORDER BY type, name',
        )
        .map((row) => '${row['type']} ${row['name']}: ${row['sql']}')
        .toList();
  } finally {
    connection.close();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(Logan.dispose);

  late List<String> freshSchema;

  setUpAll(() async {
    final fresh = DatabaseFile();
    await startLog(database: fresh.open());
    await Logan.dispose();
    freshSchema = _schemaOf(fresh);
  });

  for (final MapEntry(key: version, value: indexes) in _missingIndexes.entries) {
    test('a database of version $version gets the schema of a fresh install, '
        'and keeps its runs, contexts and entries', () async {
      // Arrange
      final file = DatabaseFile();
      await startLog(database: file.open());
      final runId = Logan.run!.id;
      Logan.setRoute('/old');
      for (final severity in LogSeverity.values) {
        Logan.log(severity: severity, message: 'Old ${severity.name}.', tag: const LogTag('old'));
      }
      await Logan.dispose();
      for (final index in indexes) {
        file.execute('DROP INDEX $index');
      }
      file.execute(
        'UPDATE app_database_modules SET version = $version '
        "WHERE name = 'logan'",
      );

      // Act
      await startLog(database: file.open());

      // Assert
      expect(_schemaOf(file), freshSchema);
      final old = Logan.logs.run(runId).value;
      expect(old, hasLength(LogSeverity.values.length));
      expect(old.map((entry) => entry.context.route), everyElement('/old'));
      expect(Logan.logs.runSummaries.value, hasLength(2));
      expect(Logan.logs.tag(const LogTag('old')).value, hasLength(6));
    });
  }

  test('reopening a database of the current version changes nothing', () async {
    // Arrange
    final file = DatabaseFile();
    await startLog(database: file.open());
    Logan.info(message: 'Kept.');
    await Logan.dispose();

    // Act
    await startLog(database: file.open());

    // Assert
    expect(_schemaOf(file), freshSchema);
    expect(Logan.logs.count.value, 1);
  });

  test('the common reads use an index rather than a scan of the entries', () async {
    // Arrange
    final file = DatabaseFile();
    await startLog(database: file.open());
    final connection = file.open();
    addTearDown(connection.close);
    const entries = '"logan_entries" AS "t0"';
    const withContexts =
        'SELECT "t0"."id", "t1"."json" FROM $entries '
        'JOIN "logan_contexts" AS "t1" WHERE ("t0"."context_id" = "t1"."id"';
    const newestFirst = 'ORDER BY "t0"."id" DESC LIMIT 50';
    final queries = <String, String>{
      'severity': '$withContexts AND "t0"."severity" IN (5)) $newestFirst',
      'tag': "$withContexts AND \"t0\".\"tag\" IN ('a')) $newestFirst",
      'time':
          'SELECT count(*) FROM $entries '
          'WHERE ("t0"."time" >= 1 AND "t0"."time" < 2)',
      'run': '$withContexts AND "t0"."run_id" IN (\'a\')) $newestFirst',
      'cursor': '$withContexts AND "t0"."id" < 100) $newestFirst',
      'route': 'SELECT count(*) FROM $entries WHERE "t0"."context_id" IN (1, 2)',
      'statistics':
          'SELECT k, count(*) AS value FROM (SELECT "t0"."severity" AS k '
          'FROM $entries) GROUP BY k',
      'pruning':
          'DELETE FROM "logan_entries" WHERE rowid IN (SELECT "t0".rowid '
          'FROM $entries WHERE ("t0"."time" < 1 AND "t0"."run_id" IS NOT '
          "'a') LIMIT 1000)",
    };

    // Act
    final plans = {
      for (final MapEntry(key: name, value: sql) in queries.entries)
        name: connection.select('EXPLAIN QUERY PLAN $sql').map((row) => row['detail'] as String).join(' | '),
    };

    // Assert
    for (final MapEntry(key: name, value: plan) in plans.entries) {
      expect(plan, isNot(matches(RegExp(r'(^| \| )SCAN t0( \||$)'))), reason: '$name: $plan');
      expect(plan, isNot(contains('TEMP B-TREE')), reason: '$name: $plan');
      printOnFailure('$name: $plan');
    }
  });
}
