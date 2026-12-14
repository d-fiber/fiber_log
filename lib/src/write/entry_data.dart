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

import 'package:meta/meta.dart';

/// [data] as the JSON an entry keeps: a date in UTC, a duration in
/// microseconds, an enum by its name, any other iterable as a list, and any
/// other value JSON cannot hold by its `toString()`.
///
/// It is encoded as the entry is written, so that a change of the map
/// afterwards does not reach the entry.
///
/// ```dart
/// encodeEntryData({'at': DateTime.utc(2026), 'wait': Duration(seconds: 1)});
/// // {"at":"2026-01-01T00:00:00.000Z","wait":1000000}
/// ```
///
/// Throws a [JsonUnsupportedObjectError] when [data] holds itself or a
/// value whose `toString()` throws.
@internal
String encodeEntryData(Map<String, Object?> data) => jsonEncode(data, toEncodable: _encodable);

Object? _encodable(Object? value) => switch (value) {
  final DateTime time => time.toUtc().toIso8601String(),
  final Duration duration => duration.inMicroseconds,
  final Enum value => value.name,
  final Iterable<Object?> values => values.toList(),
  _ => value.toString(),
};
