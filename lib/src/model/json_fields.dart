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

import 'package:meta/meta.dart';

/// The fields of a JSON object written by a model of Logan, read back
/// leniently: a field that is missing or of another type reads as `null`,
/// so that a file written by a later version, or a row another writer
/// changed, still reads.
///
/// ```dart
/// final fields = JsonFields({'name': 'Shop', 'version': 3});
/// fields.string('name'); // 'Shop'
/// fields.string('version'); // null, it is a number
/// ```
@internal
extension type const JsonFields(Map<String, Object?> json) {
  /// The field [key] as a `String`, `null` when it is not one.
  String? string(String key) => switch (json[key]) {
    final String value => value,
    _ => null,
  };

  /// The field [key] as an `int`, `null` when it is not a number.
  int? integer(String key) => switch (json[key]) {
    final int value => value,
    final double value when value.isFinite => value.toInt(),
    _ => null,
  };

  /// The field [key] as a `double`, `null` when it is not a number.
  double? decimal(String key) => switch (json[key]) {
    final num value => value.toDouble(),
    _ => null,
  };

  /// The field [key] as a `bool`, `null` when it is not one.
  bool? boolean(String key) => switch (json[key]) {
    final bool isOn => isOn,
    _ => null,
  };

  /// The field [key] as a date, `null` when it is not one written by
  /// `DateTime.toIso8601String()`.
  DateTime? time(String key) => switch (string(key)) {
    final String text => DateTime.tryParse(text),
    null => null,
  };

  /// The field [key] as a JSON object, `null` when it is not one.
  Map<String, Object?>? objectOrNull(String key) => switch (json[key]) {
    final Map<String, Object?> value => value,
    _ => null,
  };

  /// The fields of the JSON object [key], none when it is not one.
  JsonFields object(String key) => JsonFields(objectOrNull(key) ?? const <String, Object?>{});

  /// The strings of the list [key], empty when it is not a list, its other
  /// values left out.
  List<String> strings(String key) => switch (json[key]) {
    final List<Object?> values => [
      for (final value in values)
        if (value is String) value,
    ],
    _ => const [],
  };
}

/// The values of an enum read back by their name, as the models of Logan
/// write them.
///
/// ```dart
/// BuildMode.values.named(fields.string('buildMode')); // BuildMode.debug
/// ```
@internal
extension EnumNamedExtension<T extends Enum> on List<T> {
  /// The value named [name], `null` when [name] is `null` or names none of
  /// them, as a value a later version added.
  T? named(String? name) {
    for (final value in this) {
      if (value.name == name) return value;
    }
    return null;
  }
}

/// [json] without its `null` values, so that the JSON of a model keeps only
/// what was known.
@internal
Map<String, Object?> withoutNulls(Map<String, Object?> json) => json..removeWhere((key, value) => value == null);
