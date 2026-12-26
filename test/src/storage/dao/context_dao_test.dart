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

import 'package:fiber_log/src/storage/log_storage.dart';
import 'package:fiber_log/src/storage/value/run_id.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/log_rows.dart';

const RunId _runId = RunId('a');

void main() {
  late LogStorage storage;

  setUp(() async {
    storage = await initializeStorage();
    storage.runs.insert(runRow(id: _runId.value, startedAt: DateTime.utc(2026, 11, 27)));
  });

  tearDown(() => storage.dispose());

  test('each context inserted gets an id of its own', () {
    // Arrange
    const json = '{"route":"/cart"}';

    // Act
    final first = storage.contexts.insert(run: _runId, json: json);
    final second = storage.contexts.insert(run: _runId, json: json);

    // Assert
    expect(first, isNot(second));
    expect(storage.contexts.all.count(), 2);
  });

  test('route(route).get() finds the contexts by the route of their JSON', () {
    // Arrange
    final cart = storage.contexts.insert(run: _runId, json: '{"route":"/cart","battery":42}');
    storage.contexts
      ..insert(run: _runId, json: '{"route":"/home"}')
      ..insert(run: _runId, json: '{}');

    // Act
    final onCart = storage.contexts.route('/cart').get();

    // Assert
    expect(onCart, [cart]);
    expect(storage.contexts.route('/nowhere').get(), isEmpty);
  });

  test('a context of a run that does not exist is refused', () {
    // Arrange
    const missing = RunId('missing');

    // Act
    void insert() => storage.contexts.insert(run: missing, json: '{}');

    // Assert
    expect(insert, throwsA(anything));
  });
}
