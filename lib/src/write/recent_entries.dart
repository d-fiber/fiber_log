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

import 'package:fiber_log/src/model/log_context.dart';
import 'package:fiber_log/src/model/log_entry.dart';
import 'package:fiber_log/src/storage/value/log_id.dart';
import 'package:fiber_log/src/storage/value/run_id.dart';
import 'package:fiber_log/src/write/entry_draft.dart';
import 'package:fiber_observable/fiber_observable.dart';
import 'package:meta/meta.dart';

/// The last entries written while Log only prints to the console, kept in
/// memory, the oldest dropped past [limit].
@internal
final class RecentEntries {
  /// How many entries are kept.
  final int limit;
  final ObservableList<LogEntry> _entries = ObservableList<LogEntry>();
  int _lastId = 0;

  /// The entries kept, the oldest first, now with `value` and as they
  /// change with `stream`.
  late final Observable<List<LogEntry>> entries = _entries.toObservable();

  /// An empty list of at most [limit] entries.
  RecentEntries(this.limit);

  /// Keeps [draft] as an entry of the run [runId], written on the screen
  /// [route], dropping the oldest one when [limit] is reached.
  void add({required EntryDraft draft, required RunId runId, required String? route}) {
    _lastId++;
    final entry = LogEntry(
      id: LogId(_lastId),
      runId: runId,
      time: draft.time,
      elapsed: draft.elapsed,
      severity: draft.severity,
      tag: draft.tag,
      message: draft.message,
      error: draft.error,
      data: _dataOf(draft.data),
      context: LogContext(route: route),
    );
    _entries.modify((entries) {
      entries.add(entry);
      if (entries.length > limit) entries.removeAt(0);
    });
  }

  /// Drops every entry, and numbers the next one from 1 again.
  void clear() {
    _lastId = 0;
    _entries.clear();
  }

  /// The values of [text], the JSON an entry was written with.
  static Map<String, Object?>? _dataOf(String? text) => switch (text) {
    null => null,
    final String json => switch (jsonDecode(json)) {
      final Map<String, Object?> values => values,
      _ => null,
    },
  };
}
