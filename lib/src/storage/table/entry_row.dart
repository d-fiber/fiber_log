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
import 'package:fiber_log/src/storage/table/context_row.dart';
import 'package:fiber_log/src/storage/table/run_row.dart';
import 'package:fiber_log/src/storage/value/context_id.dart';
import 'package:fiber_log/src/storage/value/log_id.dart';
import 'package:fiber_log/src/storage/value/run_id.dart';
import 'package:fiber_log/src/storage/value/severity_rank.dart';

/// An entry as the table `logan_entries` keeps it, its error and its data
/// kept as JSON, deleted with its run.
///
/// The indexes let `Logan.logs` filter and page the entries, and the
/// pruning find the old ones, without reading the whole table.
@Table(
  name: 'entries',
  indexes: [
    Index(['runId', 'severity']),
    Index(['severity', 'id']),
    Index(['tag', 'id']),
    Index(['runId', 'id']),
  ],
)
final class EntryRow {
  /// The id of the row.
  @PrimaryKey.rowId()
  final LogId id;

  /// The run the entry was written in.
  @References(table: RunRow, onDelete: OnChange.cascade)
  final RunId runId;

  /// The context the entry was written in.
  @Indexed()
  @References(table: ContextRow)
  final ContextId contextId;

  /// When the entry was written.
  @Indexed()
  final DateTime time;

  /// How long after the start of the run the entry was written.
  final Duration elapsed;

  /// How serious the entry is.
  final SeverityRank severity;

  /// The part of the app that wrote the entry.
  final String? tag;

  /// What the entry says.
  final String message;

  /// The JSON of the `LogError` the entry carries.
  final String? error;

  /// The JSON of the data of the entry.
  final String? data;

  /// The row of the entry [id].
  const EntryRow({
    required this.id,
    required this.runId,
    required this.contextId,
    required this.time,
    required this.elapsed,
    required this.severity,
    required this.message,
    this.tag,
    this.error,
    this.data,
  });
}
