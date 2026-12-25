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

/// A JSON object as a column of the tables of Logan keeps it, as text.
///
/// It reads back leniently: a column another writer left with something
/// else than a JSON object reads as an empty one, so that a damaged row
/// still gives its entry.
extension type const StoredJson(String text) {
  /// The text of [json], where a number that is not finite, such as the
  /// size of a view without a pixel ratio, is written as `null`.
  StoredJson.of(Map<String, Object?> json) : text = jsonEncode(json, toEncodable: _finiteOrNull);

  /// The JSON object, empty when the text holds something else.
  Map<String, Object?> get object {
    try {
      return switch (jsonDecode(text)) {
        final Map<String, Object?> json => json,
        _ => const {},
      };
    } on FormatException {
      return const {};
    }
  }

  /// The JSON object, `null` when the text holds something else than a
  /// JSON object.
  Map<String, Object?>? get objectOrNull {
    final decoded = object;
    return decoded.isEmpty && text != '{}' ? null : decoded;
  }

  static Object? _finiteOrNull(Object? value) => switch (value) {
    final double number when !number.isFinite => null,
    _ => throw JsonUnsupportedObjectError(value),
  };
}
