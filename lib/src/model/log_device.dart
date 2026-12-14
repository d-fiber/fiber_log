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

import 'package:fiber_log/src/device/log_cpu_architecture.dart';
import 'package:fiber_log/src/model/json_fields.dart';
import 'package:fiber_log/src/model/log_platform.dart';

/// The device a run happened on, as it was when the run started: what to
/// set up on a simulator or a test phone to see the same thing.
///
/// It never holds what identifies the person or the device itself: no
/// device id, no device name, no account, no address, no location.
final class LogDevice {
  /// The platform Flutter runs on.
  final LogPlatform platform;

  /// The name of the system: `Android`, `iOS`, `macOS`.
  final String? osName;

  /// The version of the system: `17.4`, `14`.
  final String? osVersion;

  /// The maker of the device: `Apple`, `samsung`.
  final String? manufacturer;

  /// The model of the device: `iPhone15,2`, `SM-S911B`.
  final String? model;

  /// The architecture of the processor, on a desktop.
  final LogCpuArchitecture? cpuArchitecture;

  /// The number of cores of the processor, on a desktop.
  final int? cpuCores;

  /// The memory of the device, rounded to 100 MiB.
  final int? memoryTotalBytes;

  /// The storage of the device, rounded to 100 MiB.
  final int? storageTotalBytes;

  /// The free storage when the run started, rounded to 100 MiB.
  final int? storageFreeBytes;

  /// The IANA time zone: `Europe/Paris`.
  final String? timeZone;

  /// The languages of the device, the preferred first: `fr-FR`, `en-US`.
  final List<String> locales;

  /// The width of the first view, in logical pixels.
  final double? screenWidth;

  /// The height of the first view, in logical pixels.
  final double? screenHeight;

  /// The physical pixels per logical pixel of the first view.
  final double? pixelRatio;

  /// Whether a screen reader (TalkBack, VoiceOver) was on.
  final bool? isScreenReaderOn;

  /// Whether bold text was asked.
  final bool? isBoldText;

  /// Whether high contrast was asked.
  final bool? isHighContrast;

  /// Whether reduced motion was asked.
  final bool? isReduceMotion;

  /// A device described by what is known of it, the rest `null`.
  const LogDevice({
    required this.platform,
    this.osName,
    this.osVersion,
    this.manufacturer,
    this.model,
    this.cpuArchitecture,
    this.cpuCores,
    this.memoryTotalBytes,
    this.storageTotalBytes,
    this.storageFreeBytes,
    this.timeZone,
    this.locales = const [],
    this.screenWidth,
    this.screenHeight,
    this.pixelRatio,
    this.isScreenReaderOn,
    this.isBoldText,
    this.isHighContrast,
    this.isReduceMotion,
  });

  /// The device read back from [json], as written by [toJson].
  factory LogDevice.fromJson(Map<String, Object?> json) {
    final fields = JsonFields(json);
    return LogDevice(
      platform: LogPlatform.values.named(fields.string('platform')) ?? LogPlatform.android,
      osName: fields.string('osName'),
      osVersion: fields.string('osVersion'),
      manufacturer: fields.string('manufacturer'),
      model: fields.string('model'),
      cpuArchitecture: LogCpuArchitecture.values.named(fields.string('cpuArchitecture')),
      cpuCores: fields.integer('cpuCores'),
      memoryTotalBytes: fields.integer('memoryTotalBytes'),
      storageTotalBytes: fields.integer('storageTotalBytes'),
      storageFreeBytes: fields.integer('storageFreeBytes'),
      timeZone: fields.string('timeZone'),
      locales: fields.strings('locales'),
      screenWidth: fields.decimal('screenWidth'),
      screenHeight: fields.decimal('screenHeight'),
      pixelRatio: fields.decimal('pixelRatio'),
      isScreenReaderOn: fields.boolean('isScreenReaderOn'),
      isBoldText: fields.boolean('isBoldText'),
      isHighContrast: fields.boolean('isHighContrast'),
      isReduceMotion: fields.boolean('isReduceMotion'),
    );
  }

  /// The device as JSON, without the values that are not known.
  Map<String, Object?> toJson() => withoutNulls({
    'platform': platform.name,
    'osName': osName,
    'osVersion': osVersion,
    'manufacturer': manufacturer,
    'model': model,
    'cpuArchitecture': cpuArchitecture?.name,
    'cpuCores': cpuCores,
    'memoryTotalBytes': memoryTotalBytes,
    'storageTotalBytes': storageTotalBytes,
    'storageFreeBytes': storageFreeBytes,
    'timeZone': timeZone,
    'locales': locales,
    'screenWidth': screenWidth,
    'screenHeight': screenHeight,
    'pixelRatio': pixelRatio,
    'isScreenReaderOn': isScreenReaderOn,
    'isBoldText': isBoldText,
    'isHighContrast': isHighContrast,
    'isReduceMotion': isReduceMotion,
  });
}
