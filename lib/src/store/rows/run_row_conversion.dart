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

import 'package:fiber_log/src/model/log_app.dart';
import 'package:fiber_log/src/model/log_device.dart';
import 'package:fiber_log/src/model/log_run.dart';
import 'package:fiber_log/src/storage/table/run_row.dart';
import 'package:fiber_log/src/storage/value/stored_json.dart';
import 'package:meta/meta.dart';

/// A row of `logan_runs` read back as the run it keeps.
@internal
extension RunRowConversionExtension on RunRow {
  /// The run this row keeps, its app and device as far as their JSON reads.
  LogRun toRun() => LogRun(
    id: id,
    startedAt: startedAt,
    endedAt: endedAt,
    ending: ending,
    previousRunId: previousRunId,
    app: LogApp.fromJson(StoredJson(app).object),
    device: LogDevice.fromJson(StoredJson(device).object),
  );
}

/// A run written as a row of `logan_runs`.
@internal
extension LogRunConversionExtension on LogRun {
  /// The row that keeps this run, its app and device as JSON.
  RunRow toRow() => RunRow(
    id: id,
    startedAt: startedAt,
    endedAt: endedAt,
    ending: ending,
    previousRunId: previousRunId,
    app: StoredJson.of(app.toJson()).text,
    device: StoredJson.of(device.toJson()).text,
  );
}
