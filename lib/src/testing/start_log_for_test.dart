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
import 'package:fiber_log/src/context/log_device_source.dart';
import 'package:fiber_log/src/log_options.dart';
import 'package:fiber_log/src/logan.dart';
import 'package:meta/meta.dart';
import 'package:sqlite3/common.dart';

/// Starts [Logan] for a test, like `Logan.initialize()` but on the given
/// [database] and [device].
///
/// Give an in-memory [database] so each test starts empty. [device] reports
/// nothing unless the test gives its own, and [options] print nothing to the
/// console unless the test asks.
///
/// ```dart
/// setUp(
///   () => startLogForTest(database: sqlite3.openInMemory()),
/// );
/// tearDown(Logan.dispose);
/// ```
///
/// It throws what `Logan.initialize()` throws.
@visibleForTesting
Future<void> startLogForTest({
  LogOptions options = const LogOptions(isPrintingToConsole: false),
  CommonDatabase? database,
  LogDeviceSource device = const LogDeviceSource.none(),
}) => Logan.initializeWith(options: options, database: database, device: device, keys: const DatabaseKeyStore.secure());
