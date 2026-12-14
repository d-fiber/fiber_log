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

import 'package:fiber_log/src/model/log_context.dart';
import 'package:fiber_log/src/model/log_entry.dart';
import 'package:fiber_log/src/model/log_error.dart';
import 'package:fiber_log/src/model/log_tag.dart';
import 'package:fiber_log/src/storage/table/context_row.dart';
import 'package:fiber_log/src/storage/table/entry_row.dart';
import 'package:fiber_log/src/storage/value/stored_json.dart';
import 'package:fiber_log/src/store/severity_ranks.dart';
import 'package:meta/meta.dart';

/// A row of `logan_entries` read back as the entry it keeps.
@internal
extension EntryRowConversionExtension on EntryRow {
  /// The entry this row keeps, written in [context], its error and data as
  /// far as their JSON reads.
  ///
  /// The entries written in one context share one [LogContext], so the
  /// reader reads each context row once and gives it here.
  LogEntry toEntry(LogContext context) => LogEntry(
    id: id,
    runId: runId,
    time: time,
    elapsed: elapsed,
    severity: severity.severity,
    tag: switch (tag) {
      final String name => LogTag(name),
      null => null,
    },
    message: message,
    error: switch (_objectOrNull(error)) {
      final Map<String, Object?> json => LogError.fromJson(json),
      null => null,
    },
    data: _objectOrNull(data),
    context: context,
  );

  static Map<String, Object?>? _objectOrNull(String? column) => switch (column) {
    final String text => StoredJson(text).objectOrNull,
    null => null,
  };
}

/// A row of `logan_contexts` read back as the context it keeps.
@internal
extension ContextRowConversionExtension on ContextRow {
  /// The context this row keeps, as far as its JSON reads.
  LogContext toContext() => LogContext.fromJson(StoredJson(json).object);
}
