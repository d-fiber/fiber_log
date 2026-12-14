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

import 'package:fiber_log/src/model/log_error.dart';
import 'package:fiber_log/src/model/log_severity.dart';
import 'package:fiber_log/src/model/log_tag.dart';
import 'package:meta/meta.dart';

/// An entry as the app wrote it, before it is stored with an id and a
/// context.
@internal
final class EntryDraft {
  /// How serious it is.
  final LogSeverity severity;

  /// What happened.
  final String message;

  /// When it was written, in UTC.
  final DateTime time;

  /// How long after the start of the run it was written.
  final Duration elapsed;

  /// What part of the app wrote it.
  final LogTag? tag;

  /// The error it reports.
  final LogError? error;

  /// The values given with it, already encoded as JSON, so that a change
  /// of the map after the entry was written does not reach it.
  final String? data;

  /// An entry of [severity] saying [message], written at [time], [elapsed]
  /// after the start of the run.
  const EntryDraft({
    required this.severity,
    required this.message,
    required this.time,
    required this.elapsed,
    this.tag,
    this.error,
    this.data,
  });
}
