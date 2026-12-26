## 5.0.1

* Requires `fiber_database` 3.2.1 or later, its latest version.

## 5.0.0

Every read and every deletion of `Logan.logs` names its entries with a selector, then says what to do with them: `Logan.logs.tag(tag).value`, `Logan.logs.run(run).delete()`, `Logan.logs.all.delete()`. Migration: replace each name as the table below says.

### Breaking changes

| Removed | Replacement |
|---|---|
| `Logan.logs.byId(id)` | `Logan.logs.key(id)` |
| `Logan.logs.ofRun(run)` | `Logan.logs.run(run)` |
| `Logan.logs.ofCurrentRun` | `Logan.logs.currentRun` |
| `Logan.logs.ofSeverity(severity)` | `Logan.logs.severity(severity)` |
| `Logan.logs.tagged(tag)` | `Logan.logs.tag(tag)` |
| `Logan.logs.onRoute(route)` | `Logan.logs.route(route)` |
| `Logan.logs.run(run)`, the summary of a run | `Logan.logs.runSummary(run)` |
| `Logan.logs.runs` | `Logan.logs.runSummaries` |
| `Logan.logs.clear()` | `Logan.logs.all.delete()` |
| `Logan.logs.clearBefore(cutoff)` | `Logan.logs.before(cutoff).delete()` |
| `Logan.logs.clearRun(run)` | `Logan.logs.run(run).delete()` |
| `Set<RunId>? LogQuery.runs` | `List<RunId>? LogQuery.runs` |
| `Set<LogSeverity>? LogQuery.severities` | `List<LogSeverity>? LogQuery.severities` |
| `Set<LogTag>? LogQuery.tags` | `List<LogTag>? LogQuery.tags` |
| `Set<LogContextProvider> Logan.contextProviders` | `List<LogContextProvider> Logan.contextProviders` |

* `Logan.logs.run(run)` now gives the entries of the run, as `ofRun` did, and no longer its summary: code that read `Logan.logs.run(run).value!.entryCount` reads `Logan.logs.runSummary(run).value!.entryCount`.
* The filters of `LogQuery` and `Logan.contextProviders` are lists: write `LogQuery(runs: [run], tags: const [AppTags.payment])`. A value listed twice filters as if listed once, and a provider added twice is asked once. Two queries are equal when their lists hold the same values in the same order.
* The `toString` of a `LogQuery` names its error filter `isFailed`, the name of its field, instead of `hasError`.
* The `toString` of `LogQuery`, `LogStatistics`, `LogPageRequest`, `LogContext` and the readings escapes the texts it quotes, as `fiber_parity` 3.0.0 does: a backslash, a quote, a line break or a control character in a text no longer reads as another field. Texts without them print as before.
* Requires `fiber_database` 3.1.0, `fiber_observable` 4.0.1 and `fiber_parity` 3.0.0, their latest versions.

### Features

* `Logan.logs.before(cutoff)`, the entries of the past runs written before `cutoff`. Its reads and its `delete()` select the same entries: the current run stays out of both, so `before(cutoff).count.value` is what `before(cutoff).delete()` deletes.
* `DeletableLogSelection`, the selection of `all`, `run(run)` and `before(cutoff)`, whose `delete()` returns how many entries it deleted. The current run always stays, so the next entry is written to it.
* When the database of the app could not be read and started over empty, `Logan.initialize` starts the run with a warning entry that says so, once per recovery.
* The part the builder writes for the `@Log` groups silences only the lints, with `// ignore_for_file: type=lint`: it no longer silences `unused_element`, and it analyzes with no diagnostic.

### Fixes

* The console escapes the control characters of an entry other than the tab, as `\u{..}`, and indents every line after the first, including those of an error description: a carriage return, an ANSI escape or a newline in a message, a tag, a route or an error can no longer forge an entry or move the cursor. Stored entries and exports are unchanged.
* The pruning also deletes the entries of the runs that ended before the cutoff, whatever their own time: an entry a wrong clock dated in the future is no longer kept past 30 days after its run.
* A Flutter error whose context cannot be described is written as `Uncaught Flutter error.` and still reaches the handler set before Logan, instead of escaping from `FlutterError.onError`.
* `LogEntry.fromJson` and the other `fromJson` read a number too large for an `int`, such as `1e400`, as missing instead of throwing.
* A search finds the text after a NUL character in a message, which `fiber_database` 2.0.0 already allowed; a test now covers it.

## 4.0.0

The same code as 3.4.0, released as a major version because 3.4.0 changed the equality of public classes in a minor release.

* Requires `fiber_database` 2.0.1 or later, its latest version.

### Breaking changes

* `LogQuery`, `LogStatistics`, `LogPageRequest`, `LogContext`, `LogAppReading`, `LogBatteryReading`, `LogCpuReading`, `LogHardwareReading`, `LogMemoryReading`, `LogNetworkReading` and `LogStorageReading` take the `==` and `hashCode` of `fiber_parity` 2.0.0, which differ from 3.3.x in three edge cases:
  * a map keyed by NaN compares its values;
  * a set or a map with an equality of its own, such as `Map.identity()`, is compared by its contents;
  * an `int` equals a `double` only when the `double` holds exactly that `int`.

Migration: change the constraint to `fiber_log: ^4.0.0`. No call changes. Code that keeps these values in a set, uses them as map keys, or compares them only needs a look if they hold one of the three cases above, such as a `LogQuery` or a `LogContext` built from values that mix `int` and `double`.

## 3.4.0

* Requires `fiber_parity` 2.0.0 and `fiber_observable` 3.0.4 or later, their latest versions. `LogQuery`, `LogStatistics`, `LogPageRequest`, `LogContext` and the readings `LogAppReading`, `LogBatteryReading`, `LogCpuReading`, `LogHardwareReading`, `LogMemoryReading`, `LogNetworkReading` and `LogStorageReading` take the equality of `fiber_parity` 2.0.0 in three edge cases:
  * a map keyed by NaN compares its values;
  * a set or a map with an equality of its own, such as `Map.identity()`, is compared by its contents;
  * an `int` equals a `double` only when the `double` holds exactly that `int`.

## 3.3.3

* Requires `fiber_database` 2.0.0 or later, its latest version: key rotations run one after the other, imports refuse values the tables cannot read back, and text matches handle lone surrogates and the NUL character. The logs and their API are unchanged.
* Requires `fiber_observable` 3.0.3 and `sqlite3` 3.9.4 or later, their latest versions.

## 3.3.2

* A run id ends with sixteen random hexadecimal characters instead of four, such as `20261127T101530Z-4f9a0c3e81b27d56`: runs started in the same second, as when an app initializes and disposes Logan in a loop, no longer risk the same id, which made `Logan.initialize()` fail. The ids still sort by start time, and the ids of the runs already kept are read as before.

## 3.3.1

* A view without a pixel ratio yet no longer stops `Logan.initialize()` nor drops the entries of the run: its size and its pixel ratio are left out, and a number that is not finite is stored as `null`.
* A `LogDeviceSource` reading that throws at once, before giving a future, reads as `null` like one that fails or times out: the run is still described, nothing reaches the app as an uncaught error, and `Logan.dispose()` ends the run as closed.

## 3.3.0

* Logs are kept 30 days at most: `LogOptions.maxKeepFor` is 30 days, and `LogOptions.defaultKeepFor` is now 30 days instead of 7, so a `keepFor` left out keeps the entries longer than before.
* A `keepFor` longer than 30 days is cut down to 30 days: `Logan.initialize()` no longer keeps the entries longer, and writes a warning entry that says so. It still starts, so nothing breaks; set `keepFor` to 30 days or less to remove the warning. `LogOptions.keptFor` gives the time the entries are really kept, and `LogOptions.isKeepForCapped` whether `keepFor` was cut down.

## 3.2.0

* Adds `Logan.uncaughtListeners`, the `UncaughtErrorListener` functions told of each error nothing caught, before Logan writes it, with an `UncaughtError`: the error, its stack trace, its `UncaughtErrorSource` (`flutter` or `platform`) and the message of the entry. Another package can keep the uncaught errors that way, such as in a table of crashes, without installing a second `FlutterError.onError` or `PlatformDispatcher.onError`. A listener that throws stops neither the next one nor the entry.

## 3.1.1

* Requires `fiber_observable` 3.0.1 and `fiber_database` 1.2.1 or later, their latest versions.

## 3.1.0

* Requires `fiber_observable` 3.0.0 and `fiber_database` 1.2.0 or later, their latest versions.

## 3.0.1

* The build tells a message that takes `Object error`, which may not be null, to declare it `Object? error`, the one the entry keeps apart, null when there is none. Its messages write `an Object` rather than `a Object`.

## 3.0.0

* **Breaking:** the `tag` and the `name` of `@Log` are written in snake_case: lowercase letters, digits and underscores, starting with a letter, such as `tag: 'task_sync'`. The build refuses any other form and says what to write. The getter on `log` is their lowerCamelCase form, as before: `tag: 'task_sync'` gives `log.taskSync`, and `name: 'task_syncing'` gives `log.taskSyncing`.
* The entries written before keep the tag they were written with: after `tag: 'task-sync'` becomes `tag: 'task_sync'`, the old entries are still read under `task-sync` until the retention removes them.

Migration: write each `tag:` and `name:` of `@Log` in snake_case, then run `dart run build_runner build`. A `name:` written in lowerCamelCase keeps its getter once in snake_case (`name: 'taskSyncing'` becomes `name: 'task_syncing'`, still `log.taskSyncing`), so no call changes.

## 2.0.3

* Requires `fiber_database` 1.1.3 or later, its latest version.

## 2.0.2

* Requires `fiber_database` 1.1.2 and `fiber_observable` 2.1.0 or later, their latest versions.

## 2.0.1

* Requires `fiber_database` 1.1.1 and `path_provider` 2.1.7 or later, their latest versions.

## 2.0.0

* **Breaking:** renames the class `Log` to `Logan`. Every static member keeps its name: `Logan.initialize`, `Logan.initializeConsole`, `Logan.info`, `Logan.logs`, `Logan.recentEntries`, `Logan.isInitialized`, `Logan.dispose`...
* **Breaking:** renames the annotation `@LogMessages` to `@Log`. Its arguments (`tag:`, `name:`), the message annotations (`@InfoLog`, `@DebugLog`...), `LogWriter`, `LogGroupWriter` and the `log` getter keep their names, and the generated parts keep their paths under `gen/log/`.
* The builder factory of `build.yaml` is now `logBuilder`; its key `fiber_log:log` is unchanged, so a `build.yaml` that sets its options keeps working.
* Requires `fiber_observable` 2.0.0 and `fiber_database` 1.1.0 or later, their latest versions.

Migration: replace `Log.` with `Logan.` (and `show Log` with `show Logan`), then `@LogMessages(` with `@Log(`, in that order, and run `dart run build_runner build` to write the parts again.

```dart
@Log(tag: 'favorite')
abstract final class FavoriteLogs {
  @InfoLog('Favorite set to {isFavorite}.')
  void toggled({required bool isFavorite});
}

await Logan.initialize(device: const LogDeviceSource.none());
```

## 1.1.1

* Requires `fiber_database` 1.0.1, `fiber_observable` 1.0.1, `fiber_parity` 1.0.1, `analyzer` 14.8.0, `clock` 1.1.3, `dart_style` 3.1.14, `glob` 2.2.0, `meta` 1.19.0, `path` 1.9.1 and `sqlite3` 3.9.3 or later, their latest versions.

## 1.1.0

* Adds `Log.initializeConsole`, which starts Log without its database: each entry is printed to the console, as `isPrintingToConsole` asks, and nothing opens `fiber_database`, so a web page that does not serve `sqlite3.wasm` can log. The entries written before are kept with the others, `Log.isInitialized` is `true`, `Log.run` stays `null` and the reads of `Log.logs` throw a `LogException` of code `notInitialized`.
* Adds `Log.recentEntries`, an `Observable<List<LogEntry>>` of the last `Log.recentLimit` (500) entries written since `Log.initializeConsole`, the oldest first, which a test reads to check what was logged without SQLite. `Log.dispose` empties it.
* Writes the message of the `notInitialized` exception with `Log.initializeConsole`, which keeps no logs to read.

## 1.0.0

* Adds `Log.initialize`, which starts a run per launch of the app with the `device` it reads from, `Log.dispose`, which ends it, and `Log.isInitialized`, an `Observable<bool>` that is `true` from the end of `initialize` to the start of `dispose`.
* Keeps the logs in the encrypted database of `fiber_database`, shared with the rest of the app, so only the app can read them; logs written by an earlier build of the app are upgraded and read back.
* Exports `package:fiber_log/fiber_log.dart`, the whole package, for the code that starts and reads the logs, and `package:fiber_log/write.dart`, the writing only (`log`, `LogWriter`, `LogTag`, the log messages and `LogNavigatorObserver`), for the rest of the app.
* Adds `Log.trace`, `Log.debug`, `Log.info`, `Log.warning`, `Log.error` and `Log.fatal`, each with a `message`, an optional `tag` and `data`, plus an `error` and a `stackTrace` from `warning` up, stored as text in a `LogError`.
* Writes every entry, `trace` and `debug` included, in every build mode, synchronously, and never throws: an entry that cannot be written is printed instead.
* Adds `LogWriter`, a `const` writer that gives its tag to every entry without one, and `log`, the `LogWriter` with no tag.
* Adds `LogTag` to name the part of the app that wrote an entry, with the tags of the entries the package writes itself: `LogTag.uncaught`, `lifecycle`, `route`, `network`, `battery`, `memory`, `thermal` and `locale`.
* Adds `LogSeverity`, from `trace` to `fatal`, with the matching `dart:developer` level in `LogSeverity.level`.
* Keeps the entries written before `Log.initialize` completes, or after `Log.dispose`, in memory, up to `Log.pendingLimit` (1000), and writes them to the next run.
* Adds `@LogMessages`, with `@TraceLog`, `@DebugLog`, `@InfoLog`, `@WarningLog`, `@ErrorLog` and `@FatalLog`, to declare each event of a part of the app once, as an abstract method with its severity, its text and its named parameters, called as `log.<group>.<message>(...)`.
* Adds the builder of `package:fiber_log/builder.dart`, which writes the part of a group in `lib/gen/log/`, in the tree of its file without `src/features/` or else `src/` (`lib/src/tasks/task_logs.dart` gets `lib/gen/log/tasks/task_logs.g.dart`).
* Shows the parameters named between braces in the text of a log message, keeps every parameter in the `data` of the entry under its name, and lets a warning, an error or a fatal message take `Object? error` and `StackTrace? stackTrace`.
* Adds `LogGroups`, which has no member of its own and offers only the groups of log messages, and `LogGroupWriter`, the base of each generated group; a `LogWriter` is a `LogGroups` too.
* Stops the build, with the fix to make, on a positional parameter, a type an entry cannot keep, a text that names a missing parameter, a missing `part`, a group whose name or tag is taken, and two groups whose parts would be the same file.
* Adds `LogOptions` with `keepFor`, 7 days by default (`LogOptions.defaultKeepFor`): older entries, and past runs left without entries, are deleted in the background at launch and about once a day, never those of the current run.
* Prints each entry to the console as one line, with its data and its error below, in a debug build only, in color on Android, Linux and Windows; `isPrintingToConsole: false` turns it off.
* Writes uncaught errors, app state changes, and network, battery, memory, heat and language changes by itself, and hands uncaught errors back to the handlers that were there before.
* Adds `LogNavigatorObserver`, which writes the changes of screen and keeps the screen on top as the route of each entry.
* Records with each entry its `LogContext`: the app state, the screen, the network, the battery, the memory, the heat and the display.
* Adds `LogContextProvider`, `LogContextData` and `LogDataKey`: a provider added to `Log.contextProviders` adds what it knows to the `data` of each `error` and `fatal` entry.
* Adds `LogDeviceSource`, which hands the package the app, the device and their changes in its own types (`LogAppReading`, `LogHardwareReading`, `LogNetworkReading`, `LogBatteryReading`, `LogThermalState`...), and `LogDeviceSource.none()`, which keeps only what Flutter knows.
* Describes each `LogRun` with its `RunId`, its `LogApp`, its `LogDevice` and its `previousRunId`, in the background, without delaying `Log.initialize`.
* Detects at the next launch how a run that never closed ended, as a `RunEnding`: `crashed` after a fatal entry, otherwise `stoppedInBackground` or `stoppedInForeground`.
* Adds `Log.logs`, a `LogBook` that holds every read, each a `LogObservable` with a synchronous `value` and a `stream` that answers again when a write or a deletion changes the result.
* Adds the reads `byId`, `all`, `latest`, `between`, `ofRun`, `ofCurrentRun`, `ofSeverity`, `atLeast`, `tagged`, `onRoute`, `search` and `errors`, each but `byId` a `LogSelection` with its `count`, `isExisting` and `statistics`.
* Adds `LogQuery` and `LogOrder`, read by `Log.logs.where`, to filter the entries by run, time, severity, tag, screen, text and error, sorted newest or oldest first, with a `limit` and an `offset`.
* Matches `search` and `LogQuery.text` literally, ignoring case, accented and non-Latin letters included.
* Adds `Log.logs.page` with `LogPageRequest`, `LogPage` and `LogCursor`, pages that neither repeat nor skip an entry while entries are written.
* Adds `Log.logs.tail`, a stream of each new matching entry as it is written, for a live view.
* Adds `LogStatistics`, the counts of a selection by severity, tag and run, and `Log.logs.runs` and `Log.logs.run`, each run as a `LogRunSummary` with its entry and error counts.
* Adds `Log.logs.toJson`, the entries of a query with their runs as JSON (`"format": "log"`), read back with `LogEntry.fromJson`, and `Log.logs.writeFile`, which writes it to `log-<run>.json` in the temporary folder for a share sheet.
* Adds `Log.logs.clear`, `clearBefore` and `clearRun`, which return how many entries they deleted and keep the current run.
* Throws only `LogException`, with a `message`, its `cause` and a `LogErrorCode`: `notInitialized`, `invalidKeepFor`, `invalidQuery`, `noFileSystem`, `notEncrypted`, `keyUnavailable`, `newerVersion` or `unavailable`.
* Adds `startLogForTest` in `package:fiber_log/testing.dart`, which starts the logs on a test database and a `LogDeviceSource` that reads nothing, without console output.
* Names every boolean with `is` in the affirmative: `LogOptions(isPrintingToConsole:)` and `LogOptions.isConsoleEnabled`, `LogQuery(isFailed:)`, `LogPage.isMoreAvailable`, and `isExisting` on `LogBook` and `LogSelection`.
