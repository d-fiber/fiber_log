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
import 'package:fiber_log/src/device/log_battery_reading.dart';
import 'package:fiber_log/src/device/log_memory_reading.dart';
import 'package:fiber_log/src/device/log_network_reading.dart';
import 'package:fiber_log/src/device/log_thermal_state.dart';
import 'package:fiber_log/src/model/log_context.dart';
import 'package:fiber_log/src/model/log_severity.dart';
import 'package:fiber_log/src/model/log_tag.dart';
import 'package:flutter/widgets.dart';
import 'package:meta/meta.dart';

/// Called for each change worth an entry of its own: the app went to the
/// background, the network dropped, the memory ran short.
@internal
typedef ContextChange = void Function(LogSeverity severity, LogTag tag, String message);

/// Follows where the app is, so that each entry carries it: its state, its
/// screen, the network, the battery, the memory, the heat and the display.
///
/// The display, the state and the language come from Flutter, the rest
/// from the streams of [source]. A change worth an entry of its own, such
/// as the network going offline, is reported to [onChange].
@internal
final class ContextTracker with WidgetsBindingObserver {
  /// The battery levels under which a drop is worth an entry.
  static const List<int> lowBatteryLevels = [20, 10, 5];

  /// Where the changes of the device come from.
  final LogDeviceSource source;

  /// What hears of the changes worth an entry.
  final ContextChange onChange;
  final List<StreamSubscription<Object>> _subscriptions = [];
  LogContext _context = const LogContext();

  /// A tracker following the device through [source], reporting to
  /// [onChange] the changes worth an entry.
  ContextTracker({required this.source, required this.onChange});

  /// Where the app is now.
  LogContext get context => _context;

  /// Starts following the app and the device.
  void start() {
    final binding = WidgetsBinding.instance..addObserver(this);
    final lifecycle = binding.lifecycleState ?? AppLifecycleState.resumed;
    _context = _context.copyWith(lifecycle: () => lifecycle).withDisplay();
    _subscriptions.addAll([
      source.network.listen(_onNetwork, onError: _ignore),
      source.battery.listen(_onBattery, onError: _ignore),
      source.memoryChanges.listen(_onMemory, onError: _ignore),
      source.thermal.listen(_onThermal, onError: _ignore),
    ]);
  }

  /// Stops following the app and the device.
  ///
  /// The subscriptions are cancelled without waiting for them: in a widget
  /// test, waiting would resume `Logan.dispose()` outside the fake zone and
  /// never complete.
  void stop() {
    WidgetsBinding.instance.removeObserver(this);
    for (final subscription in _subscriptions) {
      subscription.cancel().ignore();
    }
    _subscriptions.clear();
  }

  /// Sets the screen on top to [route].
  void setRoute(String? route) => _context = _context.copyWith(route: () => route);

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == _context.lifecycle) return;
    _context = _context.copyWith(lifecycle: () => state);
    onChange(LogSeverity.info, LogTag.lifecycle, 'The app is ${state.name}.');
  }

  @override
  void didChangeMetrics() => _context = _context.withDisplay();

  @override
  void didChangeTextScaleFactor() => _context = _context.withDisplay();

  @override
  void didChangePlatformBrightness() => _context = _context.withDisplay();

  @override
  void didChangeLocales(List<Locale>? locales) {
    _context = _context.withDisplay();
    onChange(LogSeverity.info, LogTag.locale, 'The language of the device is now ${_context.locale}.');
  }

  @override
  void didHaveMemoryPressure() =>
      onChange(LogSeverity.warning, LogTag.memory, 'The system asked the app to free memory.');

  void _onNetwork(LogNetworkReading network) {
    final before = _context;
    _context = _context.copyWith(network: () => network.kind, isOnline: () => network.isOnline);
    if (before.isOnline == null || (before.network == network.kind && before.isOnline == network.isOnline)) {
      return;
    }
    final kind = network.kind;
    final reach = network.isOnline ? 'online' : 'offline';
    onChange(LogSeverity.info, LogTag.network, 'The network is ${kind == null ? reach : '${kind.name}, $reach'}.');
  }

  void _onBattery(LogBatteryReading battery) {
    final before = _context;
    _context = _context.copyWith(
      batteryLevel: () => battery.level,
      isCharging: () => battery.isCharging,
      isPowerSaving: () => battery.isPowerSaving,
    );
    if (before.isCharging == null) return;
    if (before.isCharging != battery.isCharging) {
      onChange(
        LogSeverity.info,
        LogTag.battery,
        battery.isCharging ? 'The device is charging.' : 'The device is on battery.',
      );
    }
    if (before.isPowerSaving != battery.isPowerSaving) {
      onChange(LogSeverity.info, LogTag.battery, 'Power saving is ${battery.isPowerSaving ? 'on' : 'off'}.');
    }
    if (_lowLevelCrossed(from: before.batteryLevel, to: battery.level) case final level?) {
      onChange(LogSeverity.info, LogTag.battery, 'The battery is at $level%.');
    }
  }

  void _onMemory(LogMemoryReading memory) =>
      _context = _context.copyWith(memoryAvailableBytes: () => memory.availableBytes);

  void _onThermal(LogThermalState thermal) {
    final before = _context.thermal;
    _context = _context.copyWith(thermal: () => thermal);
    if (before == null || before == thermal) return;
    onChange(thermal.isHot ? LogSeverity.warning : LogSeverity.info, LogTag.thermal, 'The device is ${thermal.name}.');
  }

  /// The level [to] when the battery went from [from] to it across one of
  /// [lowBatteryLevels], `null` otherwise or when either is unknown.
  static int? _lowLevelCrossed({required int? from, required int? to}) {
    if (from == null || to == null) return null;
    final isCrossingLowLevel = lowBatteryLevels.any((low) => from > low && to <= low);
    return isCrossingLowLevel ? to : null;
  }

  static void _ignore(Object error) {}
}

/// The display of the device read into a context, from the first view of
/// the app and the settings of the system.
extension on LogContext {
  /// This context with the display as Flutter sees it now: the size of the
  /// first view, the preferred language, the theme and the text size.
  LogContext withDisplay() {
    final dispatcher = WidgetsBinding.instance.platformDispatcher;
    final size = dispatcher.firstViewSize;
    return copyWith(
      viewWidth: () => size?.width,
      viewHeight: () => size?.height,
      locale: () => dispatcher.locale.toLanguageTag(),
      isDarkMode: () => dispatcher.platformBrightness == Brightness.dark,
      textScale: () => dispatcher.textScaleFactor,
    );
  }
}
