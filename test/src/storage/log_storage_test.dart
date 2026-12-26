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
import 'package:fiber_log/src/storage/log_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  test('isInitialized is false until initialize completes and again after dispose', () async {
    // Arrange
    final storage = LogStorage();
    final isInitializedBefore = storage.isInitialized.value;

    // Act
    await storage.initialize(database: sqlite3.openInMemory());
    final isInitializedAfter = storage.isInitialized.value;
    await storage.dispose();

    // Assert
    expect(isInitializedBefore, isFalse);
    expect(isInitializedAfter, isTrue);
    expect(storage.isInitialized.value, isFalse);
  });

  test('a read before initialize throws a NotInitializedError', () {
    // Arrange
    final storage = LogStorage();

    // Act
    int count() => storage.contexts.all.count();

    // Assert
    expect(count, throwsA(isA<NotInitializedError>()));
  });

  test('initialize after dispose sets the tables up again', () async {
    // Arrange
    final database = sqlite3.openInMemory();
    final storage = LogStorage();
    await storage.initialize(database: database);
    await storage.dispose();

    // Act
    await storage.initialize(database: database);

    // Assert
    expect(storage.isInitialized.value, isTrue);
    expect(storage.contexts.all.count(), 0);
    await storage.dispose();
  });
}
