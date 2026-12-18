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

import 'package:fiber_log/src/device/log_app_reading.dart';
import 'package:fiber_log/src/device/log_battery_reading.dart';
import 'package:fiber_log/src/device/log_cpu_reading.dart';
import 'package:fiber_log/src/device/log_hardware_reading.dart';
import 'package:fiber_log/src/device/log_memory_reading.dart';
import 'package:fiber_log/src/device/log_network_reading.dart';
import 'package:fiber_log/src/device/log_storage_reading.dart';
import 'package:fiber_log/src/device/log_thermal_state.dart';

/// Where Logan reads the device: its description once per run, and the
/// changes of its network, battery, memory and heat while the run lasts.
///
/// Logan does not read the device itself, so that it runs anywhere,
/// a test included, without native code. The app gives it the real
/// device through `Logan.initialize`. A test gives [LogDeviceSource.none], or a fake
/// of its own, to `startLogForTest` of `package:fiber_log/testing.dart`.
///
/// Each read may return `null`, fail or take time: the run never waits
/// more than a few seconds for one, and keeps what it could not read
/// unknown.
///
/// ```dart
/// await Logan.initialize(device: const LogDeviceSource.none());
/// ```
abstract interface class LogDeviceSource {
  /// A device that reports nothing, for a test that does not look at the
  /// device: the runs and the entries keep only what Flutter knows.
  const factory LogDeviceSource.none() = _NoDeviceSource;

  /// The app: name, id, version, build.
  Future<LogAppReading?> app();

  /// The maker, the model and the system.
  Future<LogHardwareReading?> hardware();

  /// The processor, on a desktop.
  Future<LogCpuReading?> cpu();

  /// The memory: total and available.
  Future<LogMemoryReading?> memory();

  /// The storage: total and free.
  Future<LogStorageReading?> storage();

  /// The IANA time zone, such as `Europe/Paris`.
  Future<String?> timeZone();

  /// Each change of the network, starting with the current one.
  Stream<LogNetworkReading> get network;

  /// Each change of the battery, starting with the current one.
  Stream<LogBatteryReading> get battery;

  /// Each change of the memory, starting with the current one.
  Stream<LogMemoryReading> get memoryChanges;

  /// Each change of the heat of the phone, starting with the current one.
  Stream<LogThermalState> get thermal;
}

final class _NoDeviceSource implements LogDeviceSource {
  const _NoDeviceSource();

  @override
  Future<LogAppReading?> app() async => null;

  @override
  Future<LogHardwareReading?> hardware() async => null;

  @override
  Future<LogCpuReading?> cpu() async => null;

  @override
  Future<LogMemoryReading?> memory() async => null;

  @override
  Future<LogStorageReading?> storage() async => null;

  @override
  Future<String?> timeZone() async => null;

  @override
  Stream<LogNetworkReading> get network => const Stream.empty();

  @override
  Stream<LogBatteryReading> get battery => const Stream.empty();

  @override
  Stream<LogMemoryReading> get memoryChanges => const Stream.empty();

  @override
  Stream<LogThermalState> get thermal => const Stream.empty();
}
