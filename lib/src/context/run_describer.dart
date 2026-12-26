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

import 'package:fiber_log/src/context/first_view.dart';
import 'package:fiber_log/src/context/log_device_source.dart';
import 'package:fiber_log/src/device/log_cpu_reading.dart';
import 'package:fiber_log/src/device/log_hardware_reading.dart';
import 'package:fiber_log/src/device/log_memory_reading.dart';
import 'package:fiber_log/src/device/log_storage_reading.dart';
import 'package:fiber_log/src/model/build_mode.dart';
import 'package:fiber_log/src/model/log_app.dart';
import 'package:fiber_log/src/model/log_device.dart';
import 'package:fiber_log/src/model/log_platform.dart';
import 'package:flutter/widgets.dart';
import 'package:meta/meta.dart';

/// Describes the app and the device of a run once, when it starts: what
/// Flutter knows at once, then what the platform gives from [source].
///
/// A run never waits for the platform: each value it does not give in
/// [readTimeout], or fails to give, stays unknown.
@internal
final class RunDescriber {
  /// How long a read of the platform may take before the run goes on
  /// without it.
  static const Duration readTimeout = Duration(seconds: 3);

  /// Where the app and the device are read.
  final LogDeviceSource source;

  /// A describer reading the platform from [source].
  const RunDescriber(this.source);

  /// The device as Flutter sees it, without waiting for the platform.
  LogDevice describeDisplay() => _deviceOf();

  /// The app as the platform describes it.
  Future<LogApp> describeApp() async {
    final app = await _read(source.app);
    return LogApp(
      name: app?.name,
      packageName: app?.packageName,
      version: app?.version,
      buildNumber: app?.buildNumber,
      buildMode: BuildMode.current,
    );
  }

  /// The device as the platform and Flutter describe it.
  Future<LogDevice> describeDevice() async {
    final hardware = _read(source.hardware);
    final cpu = _read(source.cpu);
    final memory = _read(source.memory);
    final storage = _read(source.storage);
    final timeZone = _read(source.timeZone);
    return _deviceOf(
      hardware: await hardware,
      cpu: await cpu,
      memory: await memory,
      storage: await storage,
      timeZone: await timeZone,
    );
  }

  LogDevice _deviceOf({
    LogHardwareReading? hardware,
    LogCpuReading? cpu,
    LogMemoryReading? memory,
    LogStorageReading? storage,
    String? timeZone,
  }) {
    final dispatcher = WidgetsBinding.instance.platformDispatcher;
    final size = dispatcher.firstViewSize;
    final features = dispatcher.accessibilityFeatures;
    return LogDevice(
      platform: LogPlatform.current,
      osName: hardware?.osName,
      osVersion: hardware?.osVersion,
      manufacturer: hardware?.manufacturer,
      model: hardware?.model,
      cpuArchitecture: cpu?.architecture,
      cpuCores: cpu?.cores,
      memoryTotalBytes: memory?.totalBytes,
      storageTotalBytes: storage?.totalBytes,
      storageFreeBytes: storage?.freeBytes,
      timeZone: timeZone,
      locales: dispatcher.locales.map((locale) => locale.toLanguageTag()).toList(),
      screenWidth: size?.width,
      screenHeight: size?.height,
      pixelRatio: dispatcher.firstViewPixelRatio,
      isScreenReaderOn: features.accessibleNavigation,
      isBoldText: features.boldText,
      isHighContrast: features.highContrast,
      isReduceMotion: features.disableAnimations,
    );
  }

  /// What [read] gives, `null` when it fails, even by throwing before it
  /// returns a future, or takes longer than [readTimeout].
  static Future<T?> _read<T extends Object>(Future<T?> Function() read) =>
      Future<T?>.sync(read).timeout(readTimeout, onTimeout: () => null).catchError((Object _) => null);
}
