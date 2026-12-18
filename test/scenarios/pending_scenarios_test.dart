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
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

import '../support/scenario_log.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(Logan.dispose);

  test('entries written before initialize keep their order', () async {
    // Arrange
    for (var index = 0; index < 10; index++) {
      Logan.info(message: 'Early $index.');
    }

    // Act
    await startLog();

    // Assert
    expect(currentMessages(), [for (var index = 0; index < 10; index++) 'Early $index.']);
  });

  test('past the pending limit, only the latest entries are kept, in '
      'order', () async {
    // Arrange
    const written = Logan.pendingLimit + 250;
    for (var index = 0; index < written; index++) {
      Logan.info(message: '$index');
    }

    // Act
    await startLog();

    // Assert
    expect(currentMessages(), [for (var index = 250; index < written; index++) '$index']);
  });

  test('pending entries are written once, not again after a second '
      'initialize', () async {
    // Arrange
    Logan.info(message: 'Once.');
    await startLog();
    final runId = Logan.run!.id;
    final database = sqlite3.openInMemory();

    // Act
    await Logan.dispose();
    await startLog(database: database);

    // Assert
    expect(currentMessages(), isNot(contains('Once.')));
    expect(keptRuns().map((run) => run.id), isNot(contains(runId)));
  });

  test('entries written while initialize runs reach the run', () async {
    // Arrange
    final starting = startLog();

    // Act
    Logan.info(message: 'While starting.');
    await starting;

    // Assert
    expect(currentMessages(), ['While starting.']);
  });

  test('pending entries of every severity are written at initialize, trace '
      'included', () async {
    // Arrange
    Logan.trace(message: 'Traced.');
    Logan.debug(message: 'Debugged.');
    Logan.warning(message: 'Warned.');

    // Act
    await startLog();

    // Assert
    expect(currentMessages(), ['Traced.', 'Debugged.', 'Warned.']);
  });

  test('pending entries are timed from the first entry, which starts the '
      'run', () async {
    // Arrange
    Logan.info(message: 'First.');
    await Future<void>.delayed(const Duration(milliseconds: 20));
    Logan.info(message: 'Second.');

    // Act
    await startLog();

    // Assert
    final entries = currentEntries();
    expect(entries.first.time.isBefore(Logan.run!.startedAt), isFalse);
    expect(entries.last.elapsed - entries.first.elapsed, greaterThanOrEqualTo(const Duration(milliseconds: 20)));
  });

  test('the data of a pending entry is the data when it was written', () async {
    // Arrange
    final data = <String, Object?>{'step': 1};
    Logan.info(message: 'Snapshot.', data: data);
    data['step'] = 2;

    // Act
    await startLog();

    // Assert
    expect(currentEntries().single.data, {'step': 1});
  });

  test('entries written after dispose wait for the next run', () async {
    // Arrange
    await startLog();
    final firstRunId = Logan.run!.id;
    await Logan.dispose();
    Logan.info(message: 'After dispose.');

    // Act
    await startLog();

    // Assert
    expect(Logan.run!.id, isNot(firstRunId));
    expect(currentMessages(), ['After dispose.']);
  });

  test('a failed initialize keeps the pending entries for the next '
      'try', () async {
    // Arrange
    Logan.info(message: 'Kept through the failure.');
    final readOnly = sqlite3.openInMemory()..execute('PRAGMA query_only = ON');
    Object? failure;
    try {
      await startLog(database: readOnly);
    } on Object catch (error) {
      failure = error;
    }

    // Act
    await startLog();

    // Assert
    expect(failure, isNotNull);
    expect(currentMessages(), ['Kept through the failure.']);
  });

  test('a route opened before initialize is carried by the first '
      'entries', () async {
    // Arrange
    LogNavigatorObserver().didPush(_route('/home'), null);

    // Act
    await startLog();
    Logan.info(message: 'Home shown.');

    // Assert
    expect(currentEntries().last.context.route, '/home');
  });
}

PageRouteBuilder<void> _route(String name) => PageRouteBuilder<void>(
  settings: RouteSettings(name: name),
  pageBuilder: (context, animation, secondaryAnimation) => const SizedBox(),
);
