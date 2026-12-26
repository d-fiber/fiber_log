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

/// Logs of the app, kept on the device run by run, each entry with the
/// context it was written in, so a developer can see what led to a bug and
/// set up the same device to reproduce it.
///
/// Import this library where the logs are started, read and sent. Code that
/// only writes entries, such as screens and their state, imports
/// `package:fiber_log/write.dart`, which cannot read or delete the logs.
///
/// The app starts Logan once at launch, with the `LogDeviceSource` it reads
/// the device from:
///
/// ```dart
/// Future<void> main() async {
///   WidgetsFlutterBinding.ensureInitialized();
///   await Logan.initialize(device: const LogDeviceSource.none());
///   runApp(MaterialApp(navigatorObservers: [LogNavigatorObserver()]));
/// }
/// ```
library;

export 'package:fiber_log/src/annotation/log.dart'
    show DebugLog, ErrorLog, FatalLog, InfoLog, Log, TraceLog, WarningLog;
export 'package:fiber_log/src/context/log_device_source.dart';
export 'package:fiber_log/src/context/log_navigator_observer.dart';
export 'package:fiber_log/src/context_providers/log_context_data.dart';
export 'package:fiber_log/src/context_providers/log_context_provider.dart';
export 'package:fiber_log/src/context_providers/log_data_key.dart';
export 'package:fiber_log/src/device/log_app_reading.dart';
export 'package:fiber_log/src/device/log_battery_reading.dart';
export 'package:fiber_log/src/device/log_cpu_architecture.dart';
export 'package:fiber_log/src/device/log_cpu_reading.dart';
export 'package:fiber_log/src/device/log_hardware_reading.dart';
export 'package:fiber_log/src/device/log_memory_reading.dart';
export 'package:fiber_log/src/device/log_network_kind.dart';
export 'package:fiber_log/src/device/log_network_reading.dart';
export 'package:fiber_log/src/device/log_storage_reading.dart';
export 'package:fiber_log/src/device/log_thermal_state.dart';
export 'package:fiber_log/src/error/log_error_code.dart';
export 'package:fiber_log/src/error/log_exception.dart';
export 'package:fiber_log/src/log_options.dart';
export 'package:fiber_log/src/logan.dart' show Logan;
export 'package:fiber_log/src/model/build_mode.dart';
export 'package:fiber_log/src/model/log_app.dart';
export 'package:fiber_log/src/model/log_context.dart';
export 'package:fiber_log/src/model/log_device.dart';
export 'package:fiber_log/src/model/log_entry.dart';
export 'package:fiber_log/src/model/log_error.dart';
export 'package:fiber_log/src/model/log_platform.dart';
export 'package:fiber_log/src/model/log_run.dart';
export 'package:fiber_log/src/model/log_severity.dart';
export 'package:fiber_log/src/model/log_tag.dart';
export 'package:fiber_log/src/read/deletable_log_selection.dart';
export 'package:fiber_log/src/read/log_book.dart';
export 'package:fiber_log/src/read/log_observable.dart';
export 'package:fiber_log/src/read/log_selection.dart';
export 'package:fiber_log/src/read/page/log_cursor.dart';
export 'package:fiber_log/src/read/page/log_page.dart';
export 'package:fiber_log/src/read/page/log_page_request.dart';
export 'package:fiber_log/src/read/query/log_order.dart';
export 'package:fiber_log/src/read/query/log_query.dart';
export 'package:fiber_log/src/read/summary/log_run_summary.dart';
export 'package:fiber_log/src/read/summary/log_statistics.dart';
export 'package:fiber_log/src/storage/value/log_id.dart';
export 'package:fiber_log/src/storage/value/run_ending.dart';
export 'package:fiber_log/src/storage/value/run_id.dart';
export 'package:fiber_log/src/uncaught/uncaught_error.dart';
export 'package:fiber_log/src/uncaught/uncaught_error_listener.dart';
export 'package:fiber_log/src/uncaught/uncaught_error_source.dart';
export 'package:fiber_log/src/write/log_group_writer.dart';
export 'package:fiber_log/src/write/log_writer.dart';
