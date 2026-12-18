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
import 'package:fiber_log/src/model/log_app.dart';
import 'package:fiber_log/src/model/log_device.dart';
import 'package:fiber_log/src/storage/value/run_ending.dart';
import 'package:fiber_log/src/storage/value/run_id.dart';

/// One launch of the app, from its start to its stop, with the app and the
/// device it ran on. Its entries are read with `Logan.logs.ofRun(id)`.
final class LogRun {
  /// The id of the run, made of the time it started.
  final RunId id;

  /// When the run started, in UTC.
  final DateTime startedAt;

  /// When the run stopped, in UTC: the time of its last entry when the
  /// system stopped it. `null` while it runs.
  final DateTime? endedAt;

  /// How the run stopped.
  final RunEnding ending;

  /// The run before this one, to follow what led to it: a run that starts
  /// after a crash is often the one that crashes again.
  final RunId? previousRunId;

  /// The app that ran.
  final LogApp app;

  /// The device it ran on.
  final LogDevice device;

  /// A run of [app] on [device].
  const LogRun({
    required this.id,
    required this.startedAt,
    required this.ending,
    required this.app,
    required this.device,
    this.endedAt,
    this.previousRunId,
  });

  /// The run read back from [json], as written by [toJson].
  factory LogRun.fromJson(Map<String, Object?> json) {
    final fields = JsonFields(json);
    return LogRun(
      id: RunId(fields.string('id') ?? ''),
      startedAt: fields.time('startedAt') ?? DateTime.fromMicrosecondsSinceEpoch(0, isUtc: true),
      endedAt: fields.time('endedAt'),
      ending: RunEnding.values.named(fields.string('ending')) ?? RunEnding.running,
      previousRunId: switch (fields.string('previousRunId')) {
        final String id => RunId(id),
        null => null,
      },
      app: LogApp.fromJson(fields.object('app').json),
      device: LogDevice.fromJson(fields.object('device').json),
    );
  }

  /// How long the run lasted, `null` while it runs.
  Duration? get duration => endedAt?.difference(startedAt);

  /// The run as JSON, without the values that are not known.
  Map<String, Object?> toJson() => withoutNulls({
    'id': id.value,
    'startedAt': startedAt.toUtc().toIso8601String(),
    'endedAt': endedAt?.toUtc().toIso8601String(),
    'ending': ending.name,
    'previousRunId': previousRunId?.value,
    'app': app.toJson(),
    'device': device.toJson(),
  });
}
