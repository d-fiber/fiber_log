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

import 'package:fiber_log/fiber_log.dart';
import 'package:fiber_log/src/model/json_fields.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a field of the asked type reads as itself', () {
    // Arrange
    const fields = JsonFields({
      'name': 'Shop',
      'count': 3,
      'ratio': 1.5,
      'isOn': true,
      'at': '2026-11-27T10:15:30.000Z',
    });

    // Act
    final read = [
      fields.string('name'),
      fields.integer('count'),
      fields.decimal('ratio'),
      fields.boolean('isOn'),
      fields.time('at'),
    ];

    // Assert
    expect(read, ['Shop', 3, 1.5, true, DateTime.utc(2026, 11, 27, 10, 15, 30)]);
  });

  test('a field missing or of another type reads as null', () {
    // Arrange
    const fields = JsonFields({'name': 3, 'count': 'three', 'at': 'later'});

    // Act
    final read = [
      fields.string('name'),
      fields.integer('count'),
      fields.boolean('missing'),
      fields.time('at'),
      fields.objectOrNull('name'),
    ];

    // Assert
    expect(read, everyElement(isNull));
  });

  test('a number reads as an int or a double whatever it was written as', () {
    // Arrange
    const fields = JsonFields({'whole': 2.0, 'decimal': 3});

    // Act
    final whole = fields.integer('whole');
    final decimal = fields.decimal('decimal');

    // Assert
    expect(whole, 2);
    expect(decimal, 3.0);
  });

  test('an object that is not one reads as no field, and a list keeps its '
      'strings only', () {
    // Arrange
    const fields = JsonFields({
      'app': 'not an object',
      'locales': ['fr-FR', 3, null, 'en-US'],
    });

    // Act
    final app = fields.object('app');
    final locales = fields.strings('locales');

    // Assert
    expect(app.json, isEmpty);
    expect(locales, ['fr-FR', 'en-US']);
  });

  test('an enum value is found by its name, and an unknown name gives '
      'null', () {
    // Arrange
    const values = LogSeverity.values;

    // Act
    final known = values.named('warning');
    final unknown = values.named('panic');
    final missing = values.named(null);

    // Assert
    expect(known, LogSeverity.warning);
    expect(unknown, isNull);
    expect(missing, isNull);
  });

  test('withoutNulls keeps only the known values', () {
    // Arrange
    final json = <String, Object?>{'name': 'Shop', 'version': null};

    // Act
    final known = withoutNulls(json);

    // Assert
    expect(known, {'name': 'Shop'});
  });

  test('a number too large for an int reads as null, so an entry from a hostile export still reads', () {
    // Arrange
    final json =
        jsonDecode('{"id": 1e400, "message": "m", "context": {"batteryLevel": -1e400}}') as Map<String, Object?>;

    // Act
    final entry = LogEntry.fromJson(json);

    // Assert
    expect(entry.id, const LogId(0));
    expect(entry.context.batteryLevel, isNull);
  });
}
