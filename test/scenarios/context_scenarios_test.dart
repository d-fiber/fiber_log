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
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

import '../support/fake_device_source.dart';
import '../support/scenario_log.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();

  late FakeDeviceSource device;

  setUp(() => device = FakeDeviceSource());

  tearDown(() async {
    await Logan.dispose();
    await device.close();
  });

  test('the first reading of the battery writes nothing, a drop under a low '
      'level writes once', () async {
    // Arrange
    await startLog(device: device);

    // Act
    for (final level in [25, 15, 12, 4, 3]) {
      device.batteries.add(_battery(level));
    }

    // Assert
    expect(currentMessages(), ['The battery is at 15%.', 'The battery is at 4%.']);
    expect(currentEntries().last.context.batteryLevel, 4);
  });

  test('plugging the charger and turning power saving on are written', () async {
    // Arrange
    await startLog(device: device);
    device.batteries.add(_battery(50));

    // Act
    device.batteries.add(const LogBatteryReading(level: 50, isCharging: true, isPowerSaving: true));

    // Assert
    expect(currentMessages(), ['The device is charging.', 'Power saving is on.']);
  });

  test('the first reading of the heat writes nothing, a hot device writes a '
      'warning', () async {
    // Arrange
    await startLog(device: device);
    device.thermals.add(LogThermalState.nominal);

    // Act
    device.thermals
      ..add(LogThermalState.nominal)
      ..add(LogThermalState.serious);

    // Assert
    final entry = currentEntries().single;
    expect(entry.severity, LogSeverity.warning);
    expect(entry.message, 'The device is serious.');
  });

  test('an error of a device stream is ignored and the stream goes on', () async {
    // Arrange
    await startLog(device: device);
    device.networks.add(const LogNetworkReading(kind: LogNetworkKind.wifi, isOnline: true));

    // Act
    device.networks
      ..addError(StateError('no permission'))
      ..add(const LogNetworkReading(kind: LogNetworkKind.wifi, isOnline: false));

    // Assert
    expect(currentMessages(), ['The network is wifi, offline.']);
  });

  test('the same state of the app twice writes one entry', () async {
    // Arrange
    await startLog(device: device);

    // Act
    binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);

    // Assert
    expect(currentMessages(), ['The app is inactive.', 'The app is resumed.']);
  });

  test('a request of the system to free memory is a warning', () async {
    // Arrange
    await startLog(device: device);

    // Act
    binding.handleMemoryPressure();

    // Assert
    final entry = currentEntries().single;
    expect(entry.tag, LogTag.memory);
    expect(entry.severity, LogSeverity.warning);
  });

  test('a change of the available memory changes the context without an '
      'entry', () async {
    // Arrange
    await startLog(device: device);

    // Act
    device.memories.add(const LogMemoryReading(totalBytes: 4000, availableBytes: 1000));
    Logan.info(message: 'After.');

    // Assert
    expect(currentMessages(), ['After.']);
    expect(currentEntries().single.context.memoryAvailableBytes, 1000);
  });

  test('a thousand entries in the same context share one context row', () async {
    // Arrange
    final database = sqlite3.openInMemory();
    await startLog(database: database, device: device);

    // Act
    for (var index = 0; index < 1000; index++) {
      Logan.info(message: '$index');
    }

    // Assert
    final rows = database.select('SELECT count(*) AS count FROM logan_contexts');
    expect(rows.first['count'], 1);
  });

  test('going back to an earlier context adds a row, so the entries keep the '
      'context they were written in', () async {
    // Arrange
    await startLog(device: device);

    // Act
    Logan.setRoute('/a');
    Logan.info(message: 'On a.');
    Logan.setRoute('/b');
    Logan.info(message: 'On b.');
    Logan.setRoute('/a');
    Logan.info(message: 'On a again.');

    // Assert
    expect(currentEntries().map((entry) => entry.context.route), ['/a', '/b', '/a']);
  });

  test('the same display read again keeps the context row of the entries', () async {
    // Arrange
    final database = sqlite3.openInMemory();
    await startLog(database: database, device: device);
    Logan.info(message: 'Before.');

    // Act
    binding.handleMetricsChanged();
    Logan.info(message: 'After.');

    // Assert
    final rows = database.select('SELECT count(*) AS count FROM logan_contexts');
    expect(rows.first['count'], 1);
  });

  group('a view without a pixel ratio', () {
    setUp(() {
      binding.platformDispatcher.implicitView!
        ..physicalSize = Size.zero
        ..devicePixelRatio = 0;
    });

    tearDown(() {
      binding.platformDispatcher.implicitView!
        ..resetDevicePixelRatio()
        ..resetPhysicalSize();
    });

    test('at launch still starts the run, without a size', () async {
      // Arrange
      await startLog(device: device);

      // Act
      Logan.info(message: 'Started.');

      // Assert
      expect(currentMessages(), ['Started.']);
      expect(Logan.run!.device.screenWidth, isNull);
      expect(Logan.run!.device.pixelRatio, isNull);
    });

    test('during the run loses no entry, and the context has no size', () async {
      // Arrange
      binding.platformDispatcher.implicitView!
        ..resetDevicePixelRatio()
        ..resetPhysicalSize();
      await startLog(device: device);
      binding.platformDispatcher.implicitView!
        ..physicalSize = Size.zero
        ..devicePixelRatio = 0;

      // Act
      binding.handleMetricsChanged();
      Logan.info(message: 'Still written.');

      // Assert
      final entry = currentEntries().single;
      expect(entry.message, 'Still written.');
      expect(entry.context.viewWidth, isNull);
    });
  });
}

LogBatteryReading _battery(int level) => LogBatteryReading(level: level, isCharging: false, isPowerSaving: false);
