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

import 'package:clock/clock.dart';
import 'package:fiber_log/src/model/log_context.dart';
import 'package:fiber_log/src/model/log_entry.dart';
import 'package:fiber_log/src/model/log_run.dart';
import 'package:fiber_log/src/storage/value/run_id.dart';
import 'package:meta/meta.dart';

/// Runs and their entries as the JSON a developer receives.
@internal
final class LogJson {
  /// The version of the format, raised when a field changes meaning.
  static const int version = 1;

  /// The runs written, the latest launched first.
  final List<LogRun> runs;

  /// The entries written, in any order: each goes under its run, in the
  /// order the entries were written.
  final List<LogEntry> entries;

  /// The JSON of [runs], the latest launched first, with their [entries].
  const LogJson({required this.runs, required this.entries});

  /// The JSON, indented.
  String encode() {
    final byRun = <RunId, List<LogEntry>>{};
    for (final entry in entries) {
      (byRun[entry.runId] ??= []).add(entry);
    }
    return const JsonEncoder.withIndent('  ').convert({
      'format': 'log',
      'version': version,
      'exportedAt': clock.now().toUtc().toIso8601String(),
      'runs': [
        for (final run in runs) {...run.toJson(), 'entries': _entriesJson(byRun[run.id] ?? [])},
      ],
    });
  }

  /// [entries] as JSON in the order they were written, each context
  /// written only on the entry where it changed, so that the JSON stays
  /// small.
  static List<Map<String, Object?>> _entriesJson(List<LogEntry> entries) {
    entries.sort((first, second) => first.id.value.compareTo(second.id.value));
    final json = <Map<String, Object?>>[];
    LogContext? previous;
    for (final entry in entries) {
      final entryJson = entry.toJson();
      if (identical(entry.context, previous)) {
        entryJson.remove('context');
      }
      previous = entry.context;
      json.add(entryJson);
    }
    return json;
  }
}
