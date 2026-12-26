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

import 'package:fiber_log/src/storage/value/stored_json.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a JSON object is written as text and read back', () {
    // Arrange
    final stored = StoredJson.of({'route': '/cart', 'battery': 42});

    // Act
    final object = StoredJson(stored.text).object;

    // Assert
    expect(stored.text, '{"route":"/cart","battery":42}');
    expect(object, {'route': '/cart', 'battery': 42});
  });

  test('a column that is not a JSON object reads as an empty one', () {
    // Arrange
    const columns = [StoredJson('not json'), StoredJson('[1, 2]')];

    // Act
    final objects = columns.map((column) => column.object).toList();

    // Assert
    expect(objects, everyElement(isEmpty));
  });

  test('objectOrNull tells an empty object from a damaged column', () {
    // Arrange
    const empty = StoredJson('{}');
    const damaged = StoredJson('{"broken"');

    // Act
    final fromEmpty = empty.objectOrNull;
    final fromDamaged = damaged.objectOrNull;

    // Assert
    expect(fromEmpty, isEmpty);
    expect(fromDamaged, isNull);
  });

  test('a number that is not finite is written as null', () {
    // Arrange
    final json = <String, Object?>{'width': double.nan, 'height': double.infinity, 'scale': 1.5};

    // Act
    final stored = StoredJson.of(json);

    // Assert
    expect(stored.text, '{"width":null,"height":null,"scale":1.5}');
  });
}
