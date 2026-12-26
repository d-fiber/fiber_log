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

import 'package:fiber_log/src/device/log_network_kind.dart';
import 'package:fiber_log/src/device/log_thermal_state.dart';
import 'package:fiber_log/src/model/json_fields.dart';
import 'package:fiber_parity/fiber_parity.dart';
import 'package:flutter/widgets.dart';

/// Where the app was when an entry was written: its screen, its state, the
/// network, the battery, the memory, the heat and the display.
///
/// The entries written between two changes share the same context, which
/// is stored only once.
@immutable
final class LogContext with Parity {
  /// The state of the app: in the foreground, in the background...
  final AppLifecycleState? lifecycle;

  /// The screen on top, as named by its route, when a
  /// `LogNavigatorObserver` watches the navigator.
  final String? route;

  /// The kind of network the device used.
  final LogNetworkKind? network;

  /// Whether the internet answered.
  final bool? isOnline;

  /// The battery, from 0 to 100.
  final int? batteryLevel;

  /// Whether the device was charging or full on its charger.
  final bool? isCharging;

  /// Whether power saving was on.
  final bool? isPowerSaving;

  /// The memory still available, rounded to 100 MiB.
  final int? memoryAvailableBytes;

  /// How hot the phone was.
  final LogThermalState? thermal;

  /// The width of the first view, in logical pixels: it changes with the
  /// rotation, a split screen or a resized window.
  final double? viewWidth;

  /// The height of the first view, in logical pixels.
  final double? viewHeight;

  /// The preferred language of the device: `fr-FR`.
  final String? locale;

  /// Whether the system asked for a dark theme.
  final bool? isDarkMode;

  /// The text size asked by the user, `1` by default.
  final double? textScale;

  /// A context described by what is known of it, the rest `null`.
  const LogContext({
    this.lifecycle,
    this.route,
    this.network,
    this.isOnline,
    this.batteryLevel,
    this.isCharging,
    this.isPowerSaving,
    this.memoryAvailableBytes,
    this.thermal,
    this.viewWidth,
    this.viewHeight,
    this.locale,
    this.isDarkMode,
    this.textScale,
  });

  /// The context read back from [json], as written by [toJson].
  factory LogContext.fromJson(Map<String, Object?> json) {
    final fields = JsonFields(json);
    return LogContext(
      lifecycle: AppLifecycleState.values.named(fields.string('lifecycle')),
      route: fields.string('route'),
      network: LogNetworkKind.values.named(fields.string('network')),
      isOnline: fields.boolean('isOnline'),
      batteryLevel: fields.integer('batteryLevel'),
      isCharging: fields.boolean('isCharging'),
      isPowerSaving: fields.boolean('isPowerSaving'),
      memoryAvailableBytes: fields.integer('memoryAvailableBytes'),
      thermal: LogThermalState.values.named(fields.string('thermal')),
      viewWidth: fields.decimal('viewWidth'),
      viewHeight: fields.decimal('viewHeight'),
      locale: fields.string('locale'),
      isDarkMode: fields.boolean('isDarkMode'),
      textScale: fields.decimal('textScale'),
    );
  }

  /// The context as JSON, without the values that are not known.
  Map<String, Object?> toJson() => withoutNulls({
    'lifecycle': lifecycle?.name,
    'route': route,
    'network': network?.name,
    'isOnline': isOnline,
    'batteryLevel': batteryLevel,
    'isCharging': isCharging,
    'isPowerSaving': isPowerSaving,
    'memoryAvailableBytes': memoryAvailableBytes,
    'thermal': thermal?.name,
    'viewWidth': viewWidth,
    'viewHeight': viewHeight,
    'locale': locale,
    'isDarkMode': isDarkMode,
    'textScale': textScale,
  });

  /// This context with each value given replaced by what its function
  /// returns, `null` included, and the others kept.
  ///
  /// ```dart
  /// context.copyWith(route: () => '/cart', isOnline: () => null);
  /// ```
  LogContext copyWith({
    ValueGetter<AppLifecycleState?>? lifecycle,
    ValueGetter<String?>? route,
    ValueGetter<LogNetworkKind?>? network,
    ValueGetter<bool?>? isOnline,
    ValueGetter<int?>? batteryLevel,
    ValueGetter<bool?>? isCharging,
    ValueGetter<bool?>? isPowerSaving,
    ValueGetter<int?>? memoryAvailableBytes,
    ValueGetter<LogThermalState?>? thermal,
    ValueGetter<double?>? viewWidth,
    ValueGetter<double?>? viewHeight,
    ValueGetter<String?>? locale,
    ValueGetter<bool?>? isDarkMode,
    ValueGetter<double?>? textScale,
  }) => LogContext(
    lifecycle: lifecycle == null ? this.lifecycle : lifecycle(),
    route: route == null ? this.route : route(),
    network: network == null ? this.network : network(),
    isOnline: isOnline == null ? this.isOnline : isOnline(),
    batteryLevel: batteryLevel == null ? this.batteryLevel : batteryLevel(),
    isCharging: isCharging == null ? this.isCharging : isCharging(),
    isPowerSaving: isPowerSaving == null ? this.isPowerSaving : isPowerSaving(),
    memoryAvailableBytes: memoryAvailableBytes == null ? this.memoryAvailableBytes : memoryAvailableBytes(),
    thermal: thermal == null ? this.thermal : thermal(),
    viewWidth: viewWidth == null ? this.viewWidth : viewWidth(),
    viewHeight: viewHeight == null ? this.viewHeight : viewHeight(),
    locale: locale == null ? this.locale : locale(),
    isDarkMode: isDarkMode == null ? this.isDarkMode : isDarkMode(),
    textScale: textScale == null ? this.textScale : textScale(),
  );

  @override
  void props(ParityProps props) => props
    ..value(name: 'lifecycle', value: lifecycle)
    ..value(name: 'route', value: route)
    ..value(name: 'network', value: network)
    ..value(name: 'isOnline', value: isOnline)
    ..value(name: 'batteryLevel', value: batteryLevel)
    ..value(name: 'isCharging', value: isCharging)
    ..value(name: 'isPowerSaving', value: isPowerSaving)
    ..value(name: 'memoryAvailableBytes', value: memoryAvailableBytes)
    ..value(name: 'thermal', value: thermal)
    ..value(name: 'viewWidth', value: viewWidth)
    ..value(name: 'viewHeight', value: viewHeight)
    ..value(name: 'locale', value: locale)
    ..value(name: 'isDarkMode', value: isDarkMode)
    ..value(name: 'textScale', value: textScale);
}
