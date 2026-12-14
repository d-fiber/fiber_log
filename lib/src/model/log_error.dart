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

import 'package:fiber_log/src/model/json_fields.dart';

/// An error attached to an entry, kept as text so that it outlives the
/// objects it came from.
final class LogError {
  /// The type of the error: `FormatException`, `HttpException`.
  final String type;

  /// What the error says about itself, its `toString()`.
  final String description;

  /// Where it was thrown, `null` when it came without a stack trace.
  final String? stackTrace;

  /// An error of [type], described by [description], thrown at
  /// [stackTrace].
  const LogError({required this.type, required this.description, this.stackTrace});

  /// [error] and [stackTrace] as text.
  ///
  /// It never throws: an error whose `toString()` throws is described by
  /// its type, and a stack trace whose `toString()` throws is left out, so
  /// that a broken error cannot break the log that reports it.
  factory LogError.of({required Object error, required StackTrace? stackTrace}) {
    final type = error.runtimeType.toString();
    return LogError(
      type: type,
      description:
          _textOf(error) ??
          'An instance of $type that cannot be '
              'described: its toString() throws.',
      stackTrace: stackTrace == null || stackTrace == StackTrace.empty ? null : _textOf(stackTrace),
    );
  }

  /// The error read back from [json], as written by [toJson].
  factory LogError.fromJson(Map<String, Object?> json) {
    final fields = JsonFields(json);
    return LogError(
      type: fields.string('type') ?? '',
      description: fields.string('description') ?? '',
      stackTrace: fields.string('stackTrace'),
    );
  }

  /// The error as JSON, without its stack trace when it has none.
  Map<String, Object?> toJson() => withoutNulls({'type': type, 'description': description, 'stackTrace': stackTrace});

  /// The `toString()` of [value], `null` when it throws.
  static String? _textOf(Object value) {
    try {
      return value.toString();
    } on Object {
      return null;
    }
  }
}
