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

import 'package:fiber_log/src/model/json_fields.dart';
import 'package:fiber_log/src/model/log_context.dart';
import 'package:fiber_log/src/model/log_error.dart';
import 'package:fiber_log/src/model/log_severity.dart';
import 'package:fiber_log/src/model/log_tag.dart';
import 'package:fiber_log/src/storage/value/log_id.dart';
import 'package:fiber_log/src/storage/value/run_id.dart';

/// One line of a run: what happened, how serious it was, and where the app
/// was at that moment.
final class LogEntry {
  /// The id of the entry, larger for a later entry.
  final LogId id;

  /// The run the entry belongs to.
  final RunId runId;

  /// When the entry was written, in UTC.
  final DateTime time;

  /// How long after the start of its run the entry was written, measured
  /// by a monotonic clock, so that a change of the time of the device does
  /// not move it.
  final Duration elapsed;

  /// How serious it is.
  final LogSeverity severity;

  /// What part of the app wrote it. The entries Logan writes itself use
  /// the tags of [LogTag].
  final LogTag? tag;

  /// What happened.
  final String message;

  /// The error it reports, if any.
  final LogError? error;

  /// The values given with it, as JSON.
  final Map<String, Object?>? data;

  /// Where the app was when it was written.
  final LogContext context;

  /// An entry of the run [runId].
  const LogEntry({
    required this.id,
    required this.runId,
    required this.time,
    required this.elapsed,
    required this.severity,
    required this.message,
    required this.context,
    this.tag,
    this.error,
    this.data,
  });

  /// The entry read back from [json], as written by [toJson].
  factory LogEntry.fromJson(Map<String, Object?> json) {
    final fields = JsonFields(json);
    return LogEntry(
      id: LogId(fields.integer('id') ?? 0),
      runId: RunId(fields.string('runId') ?? ''),
      time: fields.time('time') ?? DateTime.fromMicrosecondsSinceEpoch(0, isUtc: true),
      elapsed: Duration(microseconds: fields.integer('elapsedMicroseconds') ?? 0),
      severity: LogSeverity.values.named(fields.string('severity')) ?? LogSeverity.info,
      tag: switch (fields.string('tag')) {
        final String name => LogTag(name),
        null => null,
      },
      message: fields.string('message') ?? '',
      error: json['error'] == null ? null : LogError.fromJson(fields.object('error').json),
      data: fields.objectOrNull('data'),
      context: LogContext.fromJson(fields.object('context').json),
    );
  }

  /// The entry as JSON, without the values that are not known.
  Map<String, Object?> toJson() => withoutNulls({
    'id': id.value,
    'runId': runId.value,
    'time': time.toUtc().toIso8601String(),
    'elapsedMicroseconds': elapsed.inMicroseconds,
    'severity': severity.name,
    'tag': tag?.name,
    'message': message,
    'error': error?.toJson(),
    'data': data,
    'context': context.toJson(),
  });
}
