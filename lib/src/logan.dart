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
import 'package:fiber_database/fiber_database.dart';
import 'package:fiber_log/src/console/log_console.dart';
import 'package:fiber_log/src/context/context_tracker.dart';
import 'package:fiber_log/src/context/log_device_source.dart';
import 'package:fiber_log/src/context/run_describer.dart';
import 'package:fiber_log/src/context_providers/context_collector.dart';
import 'package:fiber_log/src/context_providers/log_context_provider.dart';
import 'package:fiber_log/src/error/log_exception.dart';
import 'package:fiber_log/src/error/log_exception_of.dart';
import 'package:fiber_log/src/error/log_operation.dart';
import 'package:fiber_log/src/log_options.dart';
import 'package:fiber_log/src/model/build_mode.dart';
import 'package:fiber_log/src/model/log_app.dart';
import 'package:fiber_log/src/model/log_entry.dart';
import 'package:fiber_log/src/model/log_error.dart';
import 'package:fiber_log/src/model/log_run.dart';
import 'package:fiber_log/src/model/log_severity.dart';
import 'package:fiber_log/src/model/log_tag.dart';
import 'package:fiber_log/src/read/log_book.dart';
import 'package:fiber_log/src/session/current_session.dart';
import 'package:fiber_log/src/session/error_capture.dart';
import 'package:fiber_log/src/session/log_session.dart';
import 'package:fiber_log/src/session/run_clock.dart';
import 'package:fiber_log/src/storage/log_storage.dart';
import 'package:fiber_log/src/storage/value/run_ending.dart';
import 'package:fiber_log/src/storage/value/run_id.dart';
import 'package:fiber_log/src/store/log_store.dart';
import 'package:fiber_log/src/uncaught/uncaught_error.dart';
import 'package:fiber_log/src/uncaught/uncaught_error_listener.dart';
import 'package:fiber_log/src/write/entry_data.dart';
import 'package:fiber_log/src/write/entry_draft.dart';
import 'package:fiber_log/src/write/pending_entries.dart';
import 'package:fiber_log/src/write/recent_entries.dart';
import 'package:meta/meta.dart';
import 'package:sqlite3/common.dart';

/// The logs of the app, kept on the device run by run, so a developer can
/// see what happened before a bug and set up the same device to reproduce
/// it.
///
/// Each launch is a run, described by the app version and the device
/// (model, system, memory, screen, languages, accessibility). Each entry
/// keeps its time, severity, message, error, data, and where the app was
/// when it was written: its state, its screen, the network, the battery.
///
/// The app calls [initialize] once at launch, with the [LogDeviceSource]
/// it reads the device from:
///
/// ```dart
/// Future<void> main() async {
///   WidgetsFlutterBinding.ensureInitialized();
///   await Logan.initialize(device: const LogDeviceSource.none());
///   runApp(const App());
/// }
///
/// Logan.info(message: 'Profile saved.', tag: AppTags.profile, data: {'fields': 3});
/// Logan.error(message: 'The sync failed.', error: error, stackTrace: stackTrace);
///
/// final latest = Logan.logs.latest(20).value;
/// final path = await Logan.logs.writeFile();
/// ```
///
/// A web page that does not serve `sqlite3.wasm`, or an app that needs no
/// logs to read back, calls [initializeConsole] instead: the entries are
/// printed to the console and the last ones kept in memory, in
/// [recentEntries], without a database.
///
/// Logan also writes on its own the uncaught errors, the changes of app
/// state, of screen (with a `LogNavigatorObserver`), of network, battery,
/// memory and heat. A run that stopped without [dispose] is marked at the
/// next launch as crashed, frozen or closed in the background, from its last
/// entry.
///
/// The logs are encrypted and only the app can read them. Logan records
/// nothing that identifies the person or the device, but the `data` of an
/// entry is written as given: never put a password, a token or a personal
/// detail in it.
final class Logan {
  /// How many entries written before [initialize] are kept for the run.
  static const int pendingLimit = 1000;
  static final RunClock _runClock = RunClock();
  static final PendingEntries _pending = PendingEntries(pendingLimit);

  /// How many of the last entries [recentEntries] keeps.
  static const int recentLimit = 500;
  static final RecentEntries _recent = RecentEntries(recentLimit);
  static RunId? _consoleRunId;
  static final LogConsole _console = LogConsole();
  static Future<void>? _initializing;
  static Future<void>? _disposing;
  static int _generation = 0;
  static String? _route;
  static DatabaseRecovery? _reportedRecovery;

  /// The extra context added to the `data` of each error and fatal entry,
  /// one key per provider.
  ///
  /// Add a [LogContextProvider] when some state helps understand an error,
  /// and remove it when it no longer applies, such as the last screens and
  /// taps of the user. A provider added twice is asked once, and its key
  /// written once.
  static final List<LogContextProvider> contextProviders = [];
  static final ContextCollector _contextCollector = ContextCollector(contextProviders);

  /// Told of each error nothing caught, before Logan writes it, while
  /// Logan is started with [initialize].
  ///
  /// Add an [UncaughtErrorListener] to keep the uncaught errors elsewhere
  /// too, such as in a table of crashes, rather than replacing
  /// `FlutterError.onError` or `PlatformDispatcher.onError`, which Logan
  /// owns. Remove it when it is done.
  ///
  /// ```dart
  /// void keepCrash(UncaughtError error) => crashes.add(error.error.runtimeType);
  ///
  /// Logan.uncaughtListeners.add(keepCrash);
  /// ```
  ///
  /// The listeners are called in the order they were added, each one even
  /// when one before it throws. [initializeConsole] catches no error, so
  /// they are not called after it.
  static final List<UncaughtErrorListener> uncaughtListeners = [];

  const Logan._();

  /// Starts a new run and writes to it the entries logged before.
  ///
  /// Call it once at launch, before the app runs. [device] is where the
  /// runs and the contexts read the device: Logan reads nothing native
  /// itself, so the app gives the real one;
  /// `LogDeviceSource.none()` keeps only what Flutter knows. Entries are
  /// kept for [keepFor], 30 days at most, then deleted in the background: a
  /// longer [keepFor] keeps them for 30 days and writes a warning entry. [isPrintingToConsole]
  /// prints each entry to the console in a debug build, which is the
  /// default; Logan never prints in a profile or release build.
  ///
  /// When the database of the app could not be read and started over
  /// empty, the run starts with a warning entry that says so, once per
  /// recovery.
  ///
  /// It does not wait for the device to be described: that fills in shortly
  /// after. Calling it again while started, or after [initializeConsole],
  /// does nothing. When it throws,
  /// the entries logged so far are kept and a later call can try again.
  ///
  /// Throws a [LogException] whose `code` is
  /// `LogErrorCode.invalidKeepFor` when [keepFor] is not positive,
  /// `notEncrypted` when the app is built without encryption of its logs,
  /// `keyUnavailable` when the system refuses the key, `newerVersion` when
  /// the logs were written by a newer version of the app, and `unavailable`
  /// otherwise.
  ///
  /// A test starts Logan with `startLogForTest` of
  /// `package:fiber_log/testing.dart` instead.
  static Future<void> initialize({
    required LogDeviceSource device,
    Duration keepFor = LogOptions.defaultKeepFor,
    bool? isPrintingToConsole,
  }) => initializeWith(
    options: LogOptions(keepFor: keepFor, isPrintingToConsole: isPrintingToConsole),
    database: null,
    device: device,
    keys: const DatabaseKeyStore.secure(),
  );

  /// Starts Logan without its database: each entry is printed to the console
  /// and the last [recentLimit] ones are kept in memory, in
  /// [recentEntries], with the entries logged before.
  ///
  /// It opens nothing, so it suits a web page that does not serve
  /// `sqlite3.wasm`, and a test that checks what was logged without SQLite:
  ///
  /// ```dart
  /// await Logan.initializeConsole();
  /// Logan.info(message: 'Page shown.');
  /// Logan.recentEntries.value.last.message; // Page shown.
  /// ```
  ///
  /// [isPrintingToConsole] prints each entry to the console in a debug
  /// build, which is the default; Logan never prints in a profile or release
  /// build. [isInitialized] is `true` once it completes. There is no run to
  /// read: [run] stays `null` and the reads of [logs] throw a
  /// [LogException]. Logan writes no uncaught error, app state or device
  /// change by itself, only the entries of the app and the screens of a
  /// `LogNavigatorObserver`.
  ///
  /// Calling it, or [initialize], again while started does nothing: call
  /// [dispose] first.
  static Future<void> initializeConsole({bool? isPrintingToConsole}) {
    final options = LogOptions(isPrintingToConsole: isPrintingToConsole);
    return _initializing ??= switch (_disposing) {
      final disposing? => disposing.then((_) => _startConsole(options)),
      null => Future<void>.sync(() => _startConsole(options)),
    };
  }

  /// The last [recentLimit] entries written since [initializeConsole], the
  /// oldest first, now with `value` and as they change with `stream`.
  ///
  /// It is empty when Logan is started with [initialize], which keeps the
  /// entries in its database for [logs], and after [dispose].
  static Observable<List<LogEntry>> get recentEntries => _recent.entries;

  /// [initialize] on a given [database], [device] and [keys], for
  /// `startLogForTest`.
  @internal
  static Future<void> initializeWith({
    required LogOptions options,
    required CommonDatabase? database,
    required LogDeviceSource device,
    required DatabaseKeyStore keys,
  }) => _initializing ??= _initializeAfterDispose(options: options, database: database, device: device, keys: keys);

  /// Whether Logan is started, now with `value` and as it changes with
  /// `stream`.
  ///
  /// A screen that shows the logs waits for it rather than reading too
  /// early:
  ///
  /// ```dart
  /// Logan.isInitialized.value;               // false
  /// await Logan.initialize(device: device);
  /// Logan.isInitialized.value;               // true
  /// Logan.isInitialized.stream.listen(show); // true, then false
  /// await Logan.dispose();
  /// ```
  static Observable<bool> get isInitialized => isSessionCurrent;

  /// The current run, `null` before [initialize].
  static LogRun? get run => currentSession?.run;

  /// The logs kept on the device, to read, follow, send and clear.
  ///
  /// Each read gives its result now with `value` and as it changes with
  /// `stream`:
  ///
  /// ```dart
  /// final errors = Logan.logs.atLeast(LogSeverity.error);
  /// errors.stream.listen(showErrors);
  /// ```
  ///
  /// Its reads throw a [LogException] before [initialize].
  static LogBook get logs => const LogBook.internal();

  /// Completes once the app and the device of the current run are described.
  @visibleForTesting
  static Future<void> get described => currentSession?.describing ?? Future<void>.value();

  /// Completes once the entries older than `LogOptions.keepFor` are
  /// deleted.
  @visibleForTesting
  static Future<void> get pruned => currentSession?.pruning ?? Future<void>.value();

  /// Writes a [LogSeverity.trace] entry.
  static void trace({required String message, LogTag? tag, Map<String, Object?>? data}) =>
      log(severity: LogSeverity.trace, message: message, tag: tag, data: data);

  /// Writes a [LogSeverity.debug] entry.
  static void debug({required String message, LogTag? tag, Map<String, Object?>? data}) =>
      log(severity: LogSeverity.debug, message: message, tag: tag, data: data);

  /// Writes a [LogSeverity.info] entry.
  static void info({required String message, LogTag? tag, Map<String, Object?>? data}) =>
      log(severity: LogSeverity.info, message: message, tag: tag, data: data);

  /// Writes a [LogSeverity.warning] entry.
  static void warning({
    required String message,
    Object? error,
    StackTrace? stackTrace,
    LogTag? tag,
    Map<String, Object?>? data,
  }) =>
      log(severity: LogSeverity.warning, message: message, error: error, stackTrace: stackTrace, tag: tag, data: data);

  /// Writes a [LogSeverity.error] entry.
  static void error({
    required String message,
    Object? error,
    StackTrace? stackTrace,
    LogTag? tag,
    Map<String, Object?>? data,
  }) => log(severity: LogSeverity.error, message: message, error: error, stackTrace: stackTrace, tag: tag, data: data);

  /// Writes a [LogSeverity.fatal] entry. If it is the last entry of the run,
  /// the run counts as [RunEnding.crashed].
  static void fatal({
    required String message,
    Object? error,
    StackTrace? stackTrace,
    LogTag? tag,
    Map<String, Object?>? data,
  }) => log(severity: LogSeverity.fatal, message: message, error: error, stackTrace: stackTrace, tag: tag, data: data);

  /// Writes an entry of [severity], or keeps it for the run that
  /// [initialize] starts.
  ///
  /// Every entry is written, whatever its [severity] and the build mode. It
  /// never throws: an entry that cannot be written is printed instead, so
  /// logging never breaks the app.
  static void log({
    required LogSeverity severity,
    required String message,
    Object? error,
    StackTrace? stackTrace,
    LogTag? tag,
    Map<String, Object?>? data,
  }) {
    final EntryDraft draft;
    try {
      draft = _draftOf(
        severity: severity,
        message: message,
        error: error,
        stackTrace: stackTrace,
        tag: tag,
        data: data,
      );
    } on Object catch (failure, failureStack) {
      _printUnwritten(message: message, failure: failure, failureStack: failureStack);
      return;
    }
    _console.show(draft: draft, route: _route);
    final session = currentSession;
    final consoleRunId = _consoleRunId;
    if (session != null) {
      _write(session: session, draft: draft);
    } else if (consoleRunId != null) {
      _recent.add(draft: draft, runId: consoleRunId, route: _route);
    } else {
      _pending.add(draft);
    }
  }

  /// The entry [log] writes, with the context of [contextProviders] added
  /// for an error or worse.
  static EntryDraft _draftOf({
    required LogSeverity severity,
    required String message,
    required Object? error,
    required StackTrace? stackTrace,
    required LogTag? tag,
    required Map<String, Object?>? data,
  }) {
    _runClock.start();
    final time = clock.now().toUtc();
    final elapsed = _runClock.elapsed;
    final logError = error == null ? null : LogError.of(error: error, stackTrace: stackTrace);
    final withContext = severity.isAtLeast(LogSeverity.error) ? _contextCollector.addTo(data) : data;
    return EntryDraft(
      severity: severity,
      message: message,
      time: time,
      elapsed: elapsed,
      tag: tag,
      error: logError,
      data: withContext == null ? null : encodeEntryData(withContext),
    );
  }

  /// Sets the screen on top to [route], and writes [message].
  @internal
  static void changeRoute({required String? route, required String message}) {
    setRoute(route);
    info(message: message, tag: LogTag.route);
  }

  /// Sets the screen on top to [route], without writing an entry.
  ///
  /// A screen set before [initialize] belongs to the run it starts, since
  /// the navigator is often built first.
  @internal
  static void setRoute(String? route) {
    _route = route;
    currentSession?.tracker.setRoute(route);
  }

  /// Ends the current run as [RunEnding.closed]. The next [initialize]
  /// starts a new run. Does nothing before [initialize].
  ///
  /// After [initializeConsole], it stops keeping the entries and empties
  /// [recentEntries].
  ///
  /// Call it when the app shuts down or in the tear-down of a test. It never
  /// throws: a run that cannot be marked as closed is printed instead.
  static Future<void> dispose() {
    final initializing = _initializing;
    if (initializing == null) return _disposing ?? Future<void>.value();
    _initializing = null;
    _generation++;
    return _disposing = _dispose(initializing);
  }

  /// Ends the run [initializing] started.
  ///
  /// It waits for [initializing] only while no session exists: a future
  /// completed in the fake zone of a widget test would never call back a
  /// tear-down running outside that zone.
  static Future<void> _dispose(Future<void> initializing) async {
    final generation = _generation;
    try {
      if (currentSession == null && !isConsoleOnly) {
        await initializing.catchError((Object _) {});
      }
      final session = currentSession;
      currentSession = null;
      _consoleRunId = null;
      isConsoleOnly = false;
      _recent.clear();
      _runClock.reset();
      _route = null;
      await session?.dispose();
    } finally {
      if (generation == _generation) {
        _disposing = null;
      }
    }
  }

  static Future<void> _initializeAfterDispose({
    required LogOptions options,
    required CommonDatabase? database,
    required LogDeviceSource device,
    required DatabaseKeyStore keys,
  }) async {
    final generation = _generation;
    final disposing = _disposing;
    if (disposing != null) {
      await disposing;
    }
    try {
      await _initialize(options: options, database: database, device: device, keys: keys);
    } on Object {
      if (generation == _generation) {
        _initializing = null;
      }
      rethrow;
    }
  }

  static Future<void> _initialize({
    required LogOptions options,
    required CommonDatabase? database,
    required LogDeviceSource device,
    required DatabaseKeyStore keys,
  }) async {
    if (options.keepFor <= Duration.zero) {
      throw LogException.invalidKeepFor(options.keepFor);
    }
    final startedAt = _runClock.start();
    _console.isEnabled = options.isConsoleEnabled;
    final storage = LogStorage();
    try {
      await storage.initialize(database: database, keys: keys);
    } on Object catch (failure, failureStack) {
      throwAsLogException(error: failure, stackTrace: failureStack, during: LogOperation.initialize);
    }
    try {
      _startRun(storage: storage, startedAt: startedAt, keepFor: options.keptFor, device: device);
    } on Object catch (failure, failureStack) {
      await storage.dispose();
      throwAsLogException(error: failure, stackTrace: failureStack, during: LogOperation.startRun);
    }
    if (Database.recovery.value case final recovery? when recovery != _reportedRecovery) {
      _reportedRecovery = recovery;
      warning(
        message: 'The database of the app could not be read and started over empty: the logs kept before are lost.',
        data: {'reason': recovery.reason.name, 'at': recovery.at.toIso8601String()},
      );
    }
    if (options.isKeepForCapped) {
      warning(
        message:
            'keepFor is ${options.keepFor}, longer than the ${LogOptions.maxKeepFor.inDays} days logs may be kept: '
            'they are kept for ${LogOptions.maxKeepFor.inDays} days.',
        data: {'keepFor': options.keepFor.inMicroseconds, 'keptFor': options.keptFor.inMicroseconds},
      );
    }
  }

  /// Prints the entries with [options] and keeps the last ones, from the
  /// entries logged before, as [initializeConsole] does.
  static void _startConsole(LogOptions options) {
    final runId = RunId.startedAt(_runClock.start());
    _console.isEnabled = options.isConsoleEnabled;
    _recent.clear();
    for (final draft in _pending.drain()) {
      _recent.add(draft: draft, runId: runId, route: _route);
    }
    _consoleRunId = runId;
    isConsoleOnly = true;
  }

  /// Ends the runs left unfinished, starts the run of this launch in
  /// [storage], started at [startedAt], and writes the entries kept for it.
  static void _startRun({
    required LogStorage storage,
    required DateTime startedAt,
    required Duration keepFor,
    required LogDeviceSource device,
  }) {
    final store = LogStore(storage);
    final runId = RunId.startedAt(startedAt);
    final describer = RunDescriber(device);
    final tracker = ContextTracker(
      source: device,
      onChange: (severity, tag, message) => log(severity: severity, message: message, tag: tag),
    );
    tracker.setRoute(_route);
    store.settleUnfinished(runId);
    final run = LogRun(
      id: runId,
      startedAt: startedAt,
      ending: RunEnding.running,
      previousRunId: store.previousRunId(runId),
      app: LogApp(buildMode: BuildMode.current),
      device: describer.describeDisplay(),
    );
    store.startRun(run);
    final session = LogSession(
      storage: storage,
      store: store,
      tracker: tracker,
      describer: describer,
      capture: ErrorCapture(_onUncaught),
      keepFor: keepFor,
      run: run,
    );
    try {
      session.start();
    } on Object {
      session.stop();
      store.close();
      rethrow;
    }
    currentSession = session;
    for (final draft in _pending.drain()) {
      _write(session: session, draft: draft);
    }
  }

  static void _onUncaught(UncaughtError uncaught) {
    for (final listener in [...uncaughtListeners]) {
      try {
        listener(uncaught);
      } on Object catch (failure, failureStack) {
        developer.log(
          'A listener of the uncaught errors threw.',
          name: 'log',
          level: LogSeverity.warning.level,
          error: failure,
          stackTrace: failureStack,
        );
      }
    }
    Logan.error(
      message: uncaught.message,
      error: uncaught.error,
      stackTrace: uncaught.stackTrace,
      tag: LogTag.uncaught,
    );
  }

  static void _write({required LogSession session, required EntryDraft draft}) {
    try {
      session.write(draft);
    } on Object catch (failure, failureStack) {
      _printUnwritten(message: draft.message, failure: failure, failureStack: failureStack);
    }
  }

  static void _printUnwritten({required String message, required Object failure, required StackTrace failureStack}) =>
      developer.log(
        'The entry "$message" could not be written.',
        name: 'log',
        level: LogSeverity.error.level,
        error: failure,
        stackTrace: failureStack,
      );
}
