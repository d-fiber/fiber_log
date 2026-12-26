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
import 'package:fiber_log/src/storage/dao/context_dao.dart';
import 'package:fiber_log/src/storage/dao/entry_dao.dart';
import 'package:fiber_log/src/storage/dao/run_dao.dart';
import 'package:fiber_observable/fiber_observable.dart';
import 'package:sqlite3/common.dart';

/// The tables of the logs in the encrypted database of the app, with the
/// object that writes and reads each of them.
///
/// Logan builds one and initializes it when it starts, and disposes of it
/// when it is disposed. The tables `logan_runs`, `logan_contexts` and
/// `logan_entries` live beside the tables of the other packages, and are
/// brought up to date by [initialize], so the logs a device already holds
/// read back as they were written.
///
/// ```dart
/// final storage = LogStorage();
/// await storage.initialize();
/// final latest = storage.entries.all.get(limit: 100);
/// await storage.dispose();
/// ```
final class LogStorage with Initializable {
  final LoganTables _tables = LoganTables();

  /// The runs, one per launch of the app.
  late final RunDao runs = RunDao(_tables);

  /// The contexts the entries were written in.
  late final ContextDao contexts = ContextDao(_tables);

  /// The entries.
  late final EntryDao entries = EntryDao(_tables);

  /// The tables of the logs, which read nothing until [initialize].
  LogStorage();

  /// Sets the tables up, creating or upgrading them first: [isInitialized]
  /// turns `true` once it completes.
  ///
  /// A call while it runs shares the same setup, and a call after it
  /// completed returns at once, its arguments ignored. [database] and
  /// [keys] replace the file and the key store of the system, in a test.
  /// Throws what the database throws when it cannot be set up, such as a
  /// file whose key is lost; a later call tries again.
  Future<void> initialize({CommonDatabase? database, DatabaseKeyStore keys = const DatabaseKeyStore.secure()}) =>
      initializing(() => _tables.initialize(database: database, keys: keys));

  /// Runs [action] all or nothing: when it throws, none of its writes
  /// stays.
  ///
  /// ```dart
  /// final deleted = storage.transaction(() {
  ///   final count = storage.entries.all.delete();
  ///   storage.runs.empty(keep: current).delete();
  ///   return count;
  /// });
  /// ```
  R transaction<R>(R Function() action) => _tables.transaction(action);

  /// Releases the tables. The file of the database closes once no other
  /// package uses it; [initialize] sets them up again.
  Future<void> dispose() => disposing(_tables.dispose);
}
