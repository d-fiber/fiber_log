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
import 'package:fiber_log/src/storage/dao/route_contexts.dart';
import 'package:fiber_log/src/storage/table/context_row.dart';
import 'package:fiber_log/src/storage/value/context_id.dart';
import 'package:fiber_log/src/storage/value/run_id.dart';
import 'package:meta/meta.dart';

/// The contexts of the table `logan_contexts`: what the app was doing when
/// entries were written, kept once for every entry written in it.
///
/// The entries of a run share a few contexts, so an entry stores the id of
/// its context rather than the context itself. A context goes with its
/// run.
///
/// ```dart
/// final context = storage.contexts.insert(run: run, json: '{"route":"/cart"}');
/// final onCart = storage.contexts.route('/cart').get();
/// final total = storage.contexts.all.count();
/// ```
final class ContextDao {
  final LoganTables _tables;

  /// The contexts of [_tables], given by `LogStorage.contexts`.
  @internal
  const ContextDao(this._tables);

  /// Every context of every run.
  ListSelection<ContextRow> get all => ListSelection.of(_tables.contexts.all);

  /// The contexts whose `route` key, in their JSON, is [route].
  RouteContexts route(String route) => RouteContexts(tables: _tables, route: route);

  /// Adds the context [json] to the run [run], and returns its id for the
  /// entries written in it.
  ContextId insert({required RunId run, required String json}) =>
      _tables.contexts.insert(ContextRowDraft(runId: run, json: json)).orThrow().id;
}
