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

import 'dart:async';
import 'dart:developer' as developer;

import 'package:clock/clock.dart';
import 'package:fiber_log/src/context/context_tracker.dart';
import 'package:fiber_log/src/context/run_describer.dart';
import 'package:fiber_log/src/model/log_context.dart';
import 'package:fiber_log/src/model/log_run.dart';
import 'package:fiber_log/src/model/log_severity.dart';
import 'package:fiber_log/src/session/error_capture.dart';
import 'package:fiber_log/src/storage/log_storage.dart';
import 'package:fiber_log/src/storage/value/context_id.dart';
import 'package:fiber_log/src/storage/value/run_ending.dart';
import 'package:fiber_log/src/store/erasing/log_eraser.dart';
import 'package:fiber_log/src/store/erasing/log_pruner.dart';
import 'package:fiber_log/src/store/log_store.dart';
import 'package:fiber_log/src/store/reading/log_reader.dart';
import 'package:fiber_log/src/write/entry_draft.dart';
import 'package:meta/meta.dart';

/// The run being written: its tables, where it is written, read and
/// erased, what follows its context, what describes it, what catches its
/// errors and what deletes the old entries.
@internal
final class LogSession {
  /// The tables of Logan, closed by [dispose].
  final LogStorage storage;

  /// Where the run is written.
  final LogStore store;

  /// Where `Logan.logs` reads the runs and the entries.
  final LogReader reader;

  /// What deletes the entries and the runs, never the current run.
  final LogEraser eraser;

  /// What follows the context of the app.
  final ContextTracker tracker;

  /// What describes the app and the device of the run.
  final RunDescriber describer;

  /// What catches the uncaught errors.
  final ErrorCapture capture;
  final LogPruner _pruner;
  LogRun _run;
  _StoredContext? _stored;
  Future<void> _describing = Future<void>.value();
  bool _isDescribed = false;

  /// A session writing [run] to [storage] through [store], following the
  /// context with [tracker], describing the run with [describer], catching
  /// the errors with [capture], and deleting the entries older than
  /// [keepFor].
  factory LogSession({
    required LogStorage storage,
    required LogStore store,
    required ContextTracker tracker,
    required RunDescriber describer,
    required ErrorCapture capture,
    required Duration keepFor,
    required LogRun run,
  }) {
    final eraser = LogEraser(storage: storage, feed: store.feed, currentRun: run.id);
    return LogSession._(
      storage: storage,
      store: store,
      reader: LogReader(storage),
      eraser: eraser,
      tracker: tracker,
      describer: describer,
      capture: capture,
      pruner: LogPruner(eraser: eraser, keepFor: keepFor),
      run: run,
    );
  }

  LogSession._({
    required this.storage,
    required this.store,
    required this.reader,
    required this.eraser,
    required this.tracker,
    required this.describer,
    required this.capture,
    required this._pruner,
    required this._run,
  });

  /// The run being written.
  LogRun get run => _run;

  /// Completes once the app and the device of the run are described.
  Future<void> get describing => _describing;

  /// Completes once the pruning of the old entries under way is done.
  Future<void> get pruning => _pruner.pruning;

  /// Starts following the context, catching the errors, describing the
  /// run and pruning the old entries, without waiting for the platform nor
  /// for the pruning.
  void start() {
    tracker.start();
    capture.install();
    _describing = _describe();
    _pruner.start();
  }

  /// Stops following the context, catching the errors and pruning, without
  /// ending the run: the first step of [dispose], and what undoes a [start]
  /// that threw halfway.
  void stop() {
    _pruner.stop();
    capture.uninstall();
    tracker.stop();
  }

  /// Writes [draft], and starts the daily pruning of the old entries when
  /// a day has passed since the last one.
  void write(EntryDraft draft) {
    _pruner.pruneIfDue(draft.time);
    store.insertEntry(draft: draft, run: _run.id, context: _contextId());
  }

  /// Ends the run as closed, stops following the app and pruning, and
  /// closes the tables.
  ///
  /// It first waits for the description of the run, up to
  /// `RunDescriber.readTimeout`, so it is not written after the close. It
  /// never throws: a run that cannot be marked as closed is printed.
  Future<void> dispose() async {
    stop();
    try {
      if (!_isDescribed) {
        await _describing;
      }
      store.endRun(run: _run.id, ending: RunEnding.closed, endedAt: clock.now().toUtc());
    } on Object catch (failure, failureStack) {
      _print(message: 'The run could not be marked as closed.', failure: failure, stack: failureStack);
    } finally {
      store.close();
      await storage.dispose();
    }
  }

  /// The id of the context the next entry is written in, stored again only
  /// when it changed since the last entry.
  ContextId _contextId() {
    final context = tracker.context;
    final stored = _stored;
    if (stored != null && stored.holds(context)) return stored.id;
    final id = store.insertContext(run: _run.id, context: context);
    _stored = _StoredContext(context: context, id: id);
    return id;
  }

  Future<void> _describe() async {
    final app = describer.describeApp();
    final device = describer.describeDevice();
    try {
      _run = LogRun(
        id: _run.id,
        startedAt: _run.startedAt,
        ending: _run.ending,
        previousRunId: _run.previousRunId,
        app: await app,
        device: await device,
      );
      store.describeRun(_run);
    } on Object catch (failure, failureStack) {
      device.ignore();
      _print(message: 'The run could not be described.', failure: failure, stack: failureStack);
    } finally {
      _isDescribed = true;
    }
  }

  static void _print({required String message, required Object failure, required StackTrace stack}) =>
      developer.log(message, name: 'log', level: LogSeverity.error.level, error: failure, stackTrace: stack);
}

/// The context of the last entry written, with its stored id.
final class _StoredContext {
  final LogContext context;
  final ContextId id;

  const _StoredContext({required this.context, required this.id});

  /// Whether [other] is this context, so an entry written in it reuses [id].
  bool holds(LogContext other) => identical(context, other) || context == other;
}
