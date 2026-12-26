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
import 'package:fiber_log/gen/database/tables.g.dart';
import 'package:fiber_log/src/storage/dao/entry_in_context.dart';
import 'package:fiber_log/src/storage/search/entries_where.dart';
import 'package:fiber_log/src/storage/table/context_row.dart';
import 'package:fiber_log/src/storage/table/entry_row.dart';
import 'package:fiber_log/src/storage/value/log_id.dart';
import 'package:meta/meta.dart';

/// The entry of one id, given by `EntryDao.key`: nothing is read until
/// [get] is called.
///
/// ```dart
/// final entry = storage.entries.key(id).get();
/// ```
@internal
final class EntryAtKey {
  final LoganTables _tables;
  final LogId _id;

  /// The entry `id` of `tables`.
  const EntryAtKey({required this._tables, required this._id});

  /// The entry with its context, `null` when no entry has the id.
  EntryInContext? get() => switch (_tables.entriesWithContexts.where((first, _) => first.id.eq(_id)).first()) {
    final Joined2<EntryRow, ContextRow> row => EntryInContext(row),
    null => null,
  };
}
