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

import 'package:fiber_log/fiber_log.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the readings of the device compare by their values', () {
    // Arrange
    final readings = <Object>[
      const LogAppReading(name: 'Notes', packageName: 'com.example.notes', version: '1.0.0', buildNumber: '1'),
      const LogHardwareReading(osName: 'android', osVersion: '15', manufacturer: 'Acme', model: 'One'),
      const LogBatteryReading(level: 50, isCharging: true, isPowerSaving: false),
      const LogStorageReading(totalBytes: 100, freeBytes: 40),
      const LogNetworkReading(kind: LogNetworkKind.none, isOnline: false),
      const LogMemoryReading(totalBytes: 100, availableBytes: 60),
      const LogCpuReading(architecture: LogCpuArchitecture.arm64, cores: 8),
    ];
    final copies = <Object>[
      LogAppReading(name: 'Notes', packageName: 'com.example.notes', version: '1.0.0', buildNumber: '1'.trim()),
      LogHardwareReading(osName: 'android', osVersion: '15', manufacturer: 'Acme', model: 'One'.trim()),
      LogBatteryReading(level: int.parse('50'), isCharging: true, isPowerSaving: false),
      LogStorageReading(totalBytes: int.parse('100'), freeBytes: 40),
      LogNetworkReading(kind: LogNetworkKind.values.first, isOnline: false),
      LogMemoryReading(totalBytes: int.parse('100'), availableBytes: 60),
      LogCpuReading(architecture: LogCpuArchitecture.values.byName('arm64'), cores: 8),
    ];

    // Act
    final isEach = [for (var index = 0; index < readings.length; index++) readings[index] == copies[index]];

    // Assert
    expect(isEach, everyElement(isTrue));
    expect({...readings, ...copies}, hasLength(readings.length));
  });

  test('the platform of the app follows the target platform', () {
    // Arrange
    final platforms = <LogPlatform>[];

    // Act
    for (final target in TargetPlatform.values) {
      debugDefaultTargetPlatformOverride = target;
      platforms.add(LogPlatform.current);
    }
    debugDefaultTargetPlatformOverride = null;

    // Assert
    expect(platforms.map((platform) => platform.name), TargetPlatform.values.map((target) => target.name).toList());
  });

  test('a run reads back from its JSON', () {
    // Arrange
    final run = LogRun.fromJson(const {
      'id': 'run-1',
      'startedAt': '2026-01-02T10:00:00.000Z',
      'endedAt': '2026-01-02T10:05:00.000Z',
      'ending': 'crashed',
      'previousRunId': 'run-0',
      'app': <String, Object?>{},
      'device': <String, Object?>{},
    });

    // Act
    final again = LogRun.fromJson(run.toJson());

    // Assert
    expect(again.id, const RunId('run-1'));
    expect(again.previousRunId, const RunId('run-0'));
    expect(again.ending, RunEnding.crashed);
    expect(again.duration, const Duration(minutes: 5));
  });
}
