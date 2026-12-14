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
import 'package:flutter_test/flutter_test.dart';

/// The names the device values were stored under before log owned its
/// types, when they were the enums of daemon: the logs already kept on a
/// device hold exactly these.
const List<String> _storedNetworkKinds = ['none', 'wifi', 'cellular', 'ethernet', 'other'];

const List<String> _storedThermalStates = ['unknown', 'nominal', 'fair', 'serious', 'critical'];

const List<String> _storedCpuArchitectures = ['arm64', 'x64', 'x86', 'arm', 'other'];

void main() {
  test('the network kinds keep the names they were stored under', () {
    // Arrange
    const kinds = LogNetworkKind.values;

    // Act
    final names = [for (final kind in kinds) kind.name];

    // Assert
    expect(names, _storedNetworkKinds);
  });

  test('the thermal states keep the names they were stored under', () {
    // Arrange
    const states = LogThermalState.values;

    // Act
    final names = [for (final state in states) state.name];

    // Assert
    expect(names, _storedThermalStates);
  });

  test('the processor architectures keep the names they were stored under', () {
    // Arrange
    const architectures = LogCpuArchitecture.values;

    // Act
    final names = [for (final architecture in architectures) architecture.name];

    // Assert
    expect(names, _storedCpuArchitectures);
  });

  test('a context writes the network and the heat as before', () {
    // Arrange
    const context = LogContext(network: LogNetworkKind.cellular, isOnline: true, thermal: LogThermalState.serious);

    // Act
    final json = context.toJson();

    // Assert
    expect(json, {'network': 'cellular', 'isOnline': true, 'thermal': 'serious'});
  });

  test('a context stored before reads back each network and heat', () {
    // Arrange
    final stored = [
      for (final network in _storedNetworkKinds)
        for (final thermal in _storedThermalStates) <String, Object?>{'network': network, 'thermal': thermal},
    ];

    // Act
    final read = [for (final json in stored) LogContext.fromJson(json)];

    // Assert
    expect(
      [for (final context in read) '${context.network?.name}/${context.thermal?.name}'],
      [for (final json in stored) '${json['network']}/${json['thermal']}'],
    );
  });

  test('a device writes its processor as before and reads it back', () {
    // Arrange
    final stored = [
      for (final architecture in _storedCpuArchitectures)
        <String, Object?>{'platform': 'macOS', 'cpuArchitecture': architecture},
    ];

    // Act
    final written = [for (final json in stored) LogDevice.fromJson(json).toJson()];

    // Assert
    expect(written, [
      for (final json in stored) {...json, 'locales': <String>[]},
    ]);
  });
}
