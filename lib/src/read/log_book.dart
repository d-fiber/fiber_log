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

import 'package:fiber_log/src/error/log_exception.dart';
import 'package:fiber_log/src/error/log_exception_of.dart';
import 'package:fiber_log/src/error/log_operation.dart';
import 'package:fiber_log/src/feed/listeners/entries_tail.dart';
import 'package:fiber_log/src/model/log_entry.dart';
import 'package:fiber_log/src/model/log_severity.dart';
import 'package:fiber_log/src/model/log_tag.dart';
import 'package:fiber_log/src/read/deletable_log_selection.dart';
import 'package:fiber_log/src/read/log_observable.dart';
import 'package:fiber_log/src/read/log_selection.dart';
import 'package:fiber_log/src/read/page/log_cursor.dart';
import 'package:fiber_log/src/read/page/log_page.dart';
import 'package:fiber_log/src/read/page/log_page_request.dart';
import 'package:fiber_log/src/read/query/log_order.dart';
import 'package:fiber_log/src/read/query/log_query.dart';
import 'package:fiber_log/src/read/result_equality.dart';
import 'package:fiber_log/src/read/summary/log_run_summary.dart';
import 'package:fiber_log/src/read/summary/log_statistics.dart';
import 'package:fiber_log/src/session/current_session.dart';
import 'package:fiber_log/src/session/with_current_session.dart';
import 'package:fiber_log/src/share/log_file_name.dart';
import 'package:fiber_log/src/share/log_json.dart';
import 'package:fiber_log/src/share/write_log_file.dart'
    if (dart.library.io) 'package:fiber_log/src/share/write_log_file_native.dart'
    if (dart.library.js_interop) 'package:fiber_log/src/share/write_log_file_web.dart';
import 'package:fiber_log/src/storage/value/log_id.dart';
import 'package:fiber_log/src/storage/value/run_id.dart';
import 'package:fiber_log/src/store/reading/log_filter.dart';
import 'package:meta/meta.dart';

/// The logs kept on the device, reached through `Logan.logs`, to show them
/// on a log screen, send them to a developer or clear them.
///
/// Each read is a [LogObservable]: `value` gives its result now and
/// `stream` gives it again whenever it changes. A query of entries is a
/// [LogSelection], which also gives their count, whether any exists and
/// their statistics.
///
/// ```dart
/// final latest = Logan.logs.latest(20).value;
/// final errors = Logan.logs.atLeast(LogSeverity.error);
/// errors.count.stream.listen((count) => print('$count errors'));
/// final live = Logan.logs.tail(const LogQuery()).listen(print);
/// final path = await Logan.logs.writeFile(LogQuery(runs: [Logan.run!.id]));
/// Logan.logs.all.delete();
/// ```
///
/// Reads are synchronous and give the newest entries first unless the
/// [LogQuery.order] says otherwise. Entries written before
/// `Logan.initialize()` show up once the run has started. Building a read
/// reads nothing: only its `value` and `stream` do.
///
/// Every method and every `value` throws only a [LogException], which the
/// `stream` of a read emits as an error instead: code
/// `LogErrorCode.notInitialized` when Logan is not started,
/// `invalidQuery` for a query it cannot run, and `unavailable` when the logs
/// cannot be read.
final class LogBook {
  /// The logs of `Logan.logs`, which is how an app reaches them.
  @internal
  const LogBook.internal();

  /// The entry [id], `null` when no entry has it, as after it was deleted.
  ///
  /// ```dart
  /// final entry = Logan.logs.key(id).value;
  /// ```
  LogObservable<LogEntry?> key(LogId id) => LogObservable.internal(
    read: () => withCurrentSession(use: (session) => session.reader.entry(id)),
    same: (previous, next) => sameEntry(previous: previous, next: next),
  );

  /// Every entry kept, the newest first.
  ///
  /// A log screen reads a long list with [page] or [latest] rather than
  /// every entry. Its `delete()` deletes every entry, the ones of the
  /// current run included, and every run but the current one, and returns
  /// how many entries it deleted: the "clear logs" of a log screen. The
  /// current run stays, so the next entry is written to it.
  ///
  /// ```dart
  /// final deleted = Logan.logs.all.delete();
  /// ```
  DeletableLogSelection get all =>
      DeletableLogSelection.internal(query: () => const LogQuery(), delete: (eraser) => eraser.delete());

  /// How many entries are kept: `all.count`.
  LogObservable<int> get count => all.count;

  /// Whether any entry is kept: `all.exists`.
  LogObservable<bool> get isExisting => all.isExisting;

  /// The counts of every entry kept: `all.statistics`.
  LogObservable<LogStatistics> get statistics => all.statistics;

  /// The [count] entries written last, the newest first, all of them when
  /// fewer are kept.
  ///
  /// Its reads throw a [LogException] of code `invalidQuery` when [count]
  /// is negative.
  LogSelection latest(int count) => where(LogQuery(limit: count));

  /// The entries written from [start], included, to [end], excluded, the
  /// newest first.
  ///
  /// A time names an instant: a local [DateTime] and a UTC one of the same
  /// instant give the same entries, whose own time is in UTC. An entry at
  /// [start] is given, an entry at [end] is not, so two ranges that meet
  /// never give an entry twice.
  ///
  /// Its reads throw a [LogException] of code `invalidQuery` when [end]
  /// is before [start]. An [end] equal to [start] gives no entry.
  LogSelection between({required DateTime start, required DateTime end}) => where(LogQuery(from: start, to: end));

  /// The entries written before [cutoff] in the past runs, the newest
  /// first: the entries of the current run stay out, whatever their time.
  ///
  /// Its reads and its `delete()` select the same entries: `value`,
  /// `count` and `stream` give what `delete()` deletes. `delete()` deletes
  /// them with the runs left without entries that ended before [cutoff],
  /// and returns how many entries it deleted. An entry exactly at [cutoff]
  /// is kept, as with the deletion of the entries older than `keepFor`.
  ///
  /// ```dart
  /// final weekAgo = Logan.logs.before(DateTime.now().subtract(const Duration(days: 7)));
  /// final shown = weekAgo.count.value;
  /// final deleted = weekAgo.delete();
  /// ```
  DeletableLogSelection before(DateTime cutoff) => DeletableLogSelection.internal(
    query: () {
      final session = requireCurrentSession();
      final current = session.run.id;
      return LogQuery(
        to: cutoff,
        runs: session.reader.plainRuns().map((run) => run.id).where((run) => run != current).toList(),
      );
    },
    delete: (eraser) {
      final deleted = eraser.deleteEntriesBefore(cutoff: cutoff);
      eraser.deleteEmptyRunsEndedBefore(cutoff);
      return deleted;
    },
  );

  /// The entries of the run [run], the newest first, none when no run has
  /// this id.
  ///
  /// Its `delete()` deletes them, and returns how many it deleted. A past
  /// run is deleted with them, so it leaves [runSummaries]. The current run
  /// stays, emptied, so the next entry is written to it. A [run] that no
  /// run has deletes nothing.
  ///
  /// ```dart
  /// final crashed = Logan.logs.run(Logan.run!.previousRunId!).value;
  /// ```
  DeletableLogSelection run(RunId run) => DeletableLogSelection.internal(
    query: () => LogQuery(runs: [run]),
    delete: (eraser) => eraser.deleteRun(run),
  );

  /// The entries of the current run, the newest first: the run current when
  /// the read runs.
  LogSelection get currentRun => LogSelection.internal(() => LogQuery(runs: [requireCurrentSession().run.id]));

  /// The entries of [severity], the newest first.
  LogSelection severity(LogSeverity severity) => where(LogQuery(severities: [severity]));

  /// The entries of [severity] or more serious, the newest first.
  LogSelection atLeast(LogSeverity severity) => where(LogQuery(minSeverity: severity));

  /// The entries of [tag], the newest first.
  LogSelection tag(LogTag tag) => where(LogQuery(tags: [tag]));

  /// The entries written on the screen [route], as `LogContext.route` names
  /// it, the newest first.
  LogSelection route(String route) => where(LogQuery(route: route));

  /// The entries whose message contains [text], ignoring case, the newest
  /// first.
  ///
  /// [text] is matched literally, with no wildcard, and the case of accented
  /// letters is ignored too: `ÉTÉ` finds `été`. An empty [text] gives every
  /// entry.
  LogSelection search(String text) => where(LogQuery(text: text));

  /// The entries that carry an error, the newest first.
  LogSelection get errors => where(const LogQuery(isFailed: true));

  /// The entries [query] matches, in its order, from its offset and up to
  /// its limit, with their count, whether one exists and their statistics.
  ///
  /// Its reads throw a [LogException] of code `invalidQuery` for a
  /// negative limit or offset, or a [LogQuery.to] before its
  /// [LogQuery.from].
  LogSelection where(LogQuery query) => LogSelection.internal(() => query);

  /// The page of entries [request] asks for, with the request of the next
  /// page.
  ///
  /// A page ends on a [LogCursor] that names its last entry, so the pages
  /// that follow neither repeat nor skip an entry when entries are written
  /// or deleted meanwhile. In [LogOrder.newestFirst], an entry written
  /// after the first page is read shows up in a new first page, not in the
  /// next pages, which is what the stream of the first page gives. The last
  /// page has no next request, even when it is full.
  ///
  /// Its reads throw a [LogException] of code `invalidQuery` when the
  /// size of [request] is below 1, or its query cannot run.
  LogObservable<LogPage> page(LogPageRequest request) => LogObservable.internal(
    read: () => _pageOf(request),
    same: (previous, next) => samePage(previous: previous, next: next),
    relevantTo: () => request.query,
  );

  /// Each new entry [query] matches, written after the stream is listened
  /// to, the oldest first: a live view of the logs.
  ///
  /// The order, limit and offset of [query] are not used. A read that fails
  /// comes as a [LogException] error and the stream goes on.
  ///
  /// The stream can be listened to once. Cancel the subscription to stop
  /// it; `Logan.dispose()` closes it.
  Stream<LogEntry> tail([LogQuery query = const LogQuery()]) {
    LogFilter.check(query);
    final session = requireCurrentSession();
    return EntriesTail(reader: session.reader, feed: session.store.feed, query: query).stream;
  }

  /// Every run kept, the latest launched first, with how many entries each
  /// holds.
  LogObservable<List<LogRunSummary>> get runSummaries => LogObservable.internal(
    read: () => withCurrentSession(use: (session) => session.reader.runSummaries()),
    same: (previous, next) => sameRuns(previous: previous, next: next),
  );

  /// The run [run] with how many entries it holds, `null` when no run has
  /// this id.
  LogObservable<LogRunSummary?> runSummary(RunId run) => LogObservable.internal(
    read: () => withCurrentSession(use: (session) => session.reader.runSummary(run)),
    same: (previous, next) => sameRun(previous: previous, next: next),
    relevantTo: () => LogQuery(runs: [run]),
  );

  /// The entries [query] matches, every entry when it is left out, as JSON
  /// to send to a developer, with the runs they belong to.
  ///
  /// Each run comes with its app and device and its entries in the order
  /// they were written, the latest run first. With [LogQuery.runs], every
  /// run named is included even without a matching entry; without it, only
  /// the runs with a matching entry are.
  ///
  /// To send the run that crashed with the one that followed it:
  ///
  /// ```dart
  /// final run = Logan.run!;
  /// final json = Logan.logs.toJson(
  ///   LogQuery(runs: [run.id, ?run.previousRunId]),
  /// );
  /// ```
  String toJson([LogQuery query = const LogQuery()]) {
    final filter = LogFilter(query: query);
    return withCurrentSession(
      use: (session) {
        final reader = session.reader;
        final entries = reader.entries(filter: filter, limit: query.limit, offset: query.offset);
        final runs = query.runs;
        final withEntries = entries.map((entry) => entry.runId).toSet();
        return LogJson(
          runs: [
            for (final run in reader.plainRuns())
              if (runs?.contains(run.id) ?? withEntries.contains(run.id)) run,
          ],
          entries: entries,
        ).encode();
      },
      during: LogOperation.export,
    );
  }

  /// Writes [toJson] of [query] to a file in the temporary folder of the
  /// app and returns its path, ready to share with a developer.
  ///
  /// The file is named after the run of [LogQuery.runs] when it names only
  /// one, after the current run otherwise, such as
  /// `log-20261127T101530Z-4f9a0c3e81b27d56.json`. A second file of the same run
  /// replaces the first. The file is not encrypted: it is meant to leave the
  /// app.
  ///
  /// Throws what [toJson] throws, and a [LogException] of code
  /// `noFileSystem` in a browser, where [toJson] gives the JSON to download,
  /// and `unavailable` when the file cannot be written.
  Future<String> writeFile([LogQuery query = const LogQuery()]) async {
    final json = toJson(query);
    final runs = query.runs?.toSet();
    final runId = runs != null && runs.length == 1 ? runs.single : requireCurrentSession().run.id;
    try {
      return await writeLogFile(name: logFileNameOf(runId), json: json);
    } on Object catch (failure, failureStack) {
      throwAsLogException(error: failure, stackTrace: failureStack, during: LogOperation.writeFile);
    }
  }

  static LogPage _pageOf(LogPageRequest request) {
    final size = request.size;
    if (size < 1) {
      throw LogException.invalidQuery('the page size is $size: give 1 or more.');
    }
    final filter = LogFilter(query: request.query, after: request.after);
    final read = withCurrentSession(
      use: (session) => session.reader.entries(filter: filter, limit: size + 1, offset: 0),
    );
    if (read.length <= size) return LogPage(entries: List.unmodifiable(read));
    final entries = List<LogEntry>.unmodifiable(read.take(size));
    return LogPage(
      entries: entries,
      next: LogPageRequest(query: request.query, size: size, after: LogCursor(entries.last.id)),
    );
  }
}
