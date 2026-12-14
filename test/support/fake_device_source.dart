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

import 'package:fiber_log/fiber_log.dart';

/// A device whose description is fixed and whose changes the test pushes.
base class FakeDeviceSource implements LogDeviceSource {
  /// The changes of the network the test pushes.
  final StreamController<LogNetworkReading> networks = StreamController<LogNetworkReading>.broadcast(sync: true);

  /// The changes of the battery the test pushes.
  final StreamController<LogBatteryReading> batteries = StreamController<LogBatteryReading>.broadcast(sync: true);

  /// The changes of the memory the test pushes.
  final StreamController<LogMemoryReading> memories = StreamController<LogMemoryReading>.broadcast(sync: true);

  /// The changes of the heat the test pushes.
  final StreamController<LogThermalState> thermals = StreamController<LogThermalState>.broadcast(sync: true);

  /// Closes the streams the test pushes to.
  Future<void> close() async {
    await networks.close();
    await batteries.close();
    await memories.close();
    await thermals.close();
  }

  @override
  Future<LogAppReading?> app() async =>
      const LogAppReading(name: 'Shop', packageName: 'com.example.shop', version: '1.4.0', buildNumber: '42');

  @override
  Future<LogHardwareReading?> hardware() async =>
      const LogHardwareReading(manufacturer: 'Apple', model: 'iPhone15,2', osName: 'iOS', osVersion: '17.4');

  @override
  Future<LogCpuReading?> cpu() async => null;

  @override
  Future<LogMemoryReading?> memory() async => null;

  @override
  Future<LogStorageReading?> storage() async => null;

  @override
  Future<String?> timeZone() async => null;

  @override
  Stream<LogNetworkReading> get network => networks.stream;

  @override
  Stream<LogBatteryReading> get battery => batteries.stream;

  @override
  Stream<LogMemoryReading> get memoryChanges => memories.stream;

  @override
  Stream<LogThermalState> get thermal => thermals.stream;
}
