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

import 'package:fiber_log/gen/database/tables.g.dart';
import 'package:fiber_log/src/storage/log_storage.dart';
import 'package:fiber_log/src/storage/table/run_row.dart';
import 'package:fiber_log/src/storage/value/context_id.dart';
import 'package:fiber_log/src/storage/value/log_id.dart';
import 'package:fiber_log/src/storage/value/run_ending.dart';
import 'package:fiber_log/src/storage/value/run_id.dart';
import 'package:fiber_log/src/storage/value/severity_rank.dart';
import 'package:sqlite3/sqlite3.dart';

/// The rank of an info entry.
const SeverityRank infoRank = SeverityRank(2);

/// The rank of an error entry.
const SeverityRank errorRank = SeverityRank(4);

/// The tables of the logs, initialized on a database in memory.
Future<LogStorage> initializeStorage() async {
  final storage = LogStorage();
  await storage.initialize(database: sqlite3.openInMemory());
  return storage;
}

/// A run [id] started at [startedAt], running unless [ending] says
/// otherwise, its app and device described by an empty JSON object.
RunRow runRow({
  required String id,
  required DateTime startedAt,
  RunEnding ending = RunEnding.running,
  DateTime? endedAt,
}) => RunRow(id: RunId(id), startedAt: startedAt, endedAt: endedAt, ending: ending, app: '{}', device: '{}');

/// A draft of an entry of the run [run] in [context], saying [message] at
/// [time], the start of a test day when left out.
EntryRowDraft entryDraft({
  required RunId run,
  required ContextId context,
  String message = 'Entry.',
  DateTime? time,
  SeverityRank severity = infoRank,
  String? tag,
  String? error,
}) => EntryRowDraft(
  runId: run,
  contextId: context,
  time: time ?? DateTime.utc(2026, 11, 27),
  elapsed: Duration.zero,
  severity: severity,
  tag: tag,
  message: message,
  error: error,
);

/// Writes one entry per message to the run [run], all in one new context,
/// and returns their ids in order.
List<LogId> writeMessages({required LogStorage storage, required RunId run, required List<String> messages}) {
  final context = storage.contexts.insert(run: run, json: '{}');
  return messages
      .map((message) => storage.entries.insert(entryDraft(run: run, context: context, message: message)))
      .toList();
}
