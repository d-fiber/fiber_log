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
import 'package:fiber_log/src/context_providers/context_collector.dart';
import 'package:flutter_test/flutter_test.dart';

final class _Provider implements LogContextProvider {
  final String name;
  final LogContextData? Function() describing;
  int calls = 0;

  _Provider({required this.name, required this.describing});

  @override
  LogDataKey get key => LogDataKey(name);

  @override
  LogContextData? describe() {
    calls++;
    return describing();
  }
}

void main() {
  test('each provider adds what it knows under its key', () {
    // Arrange
    final collector = ContextCollector([
      _Provider(name: 'cart', describing: () => const LogContextData({'items': 2})),
      _Provider(name: 'user', describing: () => const LogContextData({'isSignedIn': true})),
    ]);

    // Act
    final data = collector.addTo({'attempt': 1});

    // Assert
    expect(data, {
      'attempt': 1,
      'cart': {'items': 2},
      'user': {'isSignedIn': true},
    });
  });

  test('the data the app gave under the key of a provider is kept and the '
      'provider is not asked', () {
    // Arrange
    final provider = _Provider(name: 'cart', describing: () => const LogContextData({'a': 1}));
    final collector = ContextCollector([provider]);

    // Act
    final data = collector.addTo({'cart': 'given'});

    // Assert
    expect(data, {'cart': 'given'});
    expect(provider.calls, 0);
  });

  test('a provider that throws or gives nothing is left out', () {
    // Arrange
    final collector = ContextCollector([
      _Provider(name: 'broken', describing: () => throw StateError('gone')),
      _Provider(name: 'empty', describing: () => null),
    ]);
    final given = {'attempt': 1};

    // Act
    final data = collector.addTo(given);

    // Assert
    expect(data, same(given));
  });

  test('a provider whose value cannot be written is left out', () {
    // Arrange
    final loop = <String, Object?>{};
    loop['self'] = loop;
    final collector = ContextCollector([_Provider(name: 'loop', describing: () => LogContextData(loop))]);

    // Act
    final data = collector.addTo(null);

    // Assert
    expect(data, isNull);
  });

  test('no provider leaves the data as given, the same map', () {
    // Arrange
    final collector = ContextCollector([]);
    final given = {'attempt': 1};

    // Act
    final data = collector.addTo(given);

    // Assert
    expect(data, same(given));
  });

  test('a provider listed twice is asked once', () {
    // Arrange
    final provider = _Provider(name: 'cart', describing: () => const LogContextData({'items': 2}));
    final collector = ContextCollector([provider, provider]);

    // Act
    final data = collector.addTo(null);

    // Assert
    expect(provider.calls, 1);
    expect(data, {
      'cart': {'items': 2},
    });
  });
}
