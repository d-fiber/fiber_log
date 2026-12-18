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

import '../support/scenario_log.dart';

/// A provider that gives [value] under [key], counting its calls.
final class _Provider implements LogContextProvider {
  @override
  final LogDataKey key;
  final LogContextData? value;
  int calls = 0;

  _Provider({required this.key, required this.value});

  @override
  LogContextData? describe() {
    calls++;
    return value;
  }
}

/// A provider that throws.
final class _Failing implements LogContextProvider {
  @override
  LogDataKey get key => const LogDataKey('failing');

  @override
  LogContextData? describe() => throw StateError('broken');
}

/// A provider that gives a map holding itself, which cannot be written.
final class _Circular implements LogContextProvider {
  @override
  LogDataKey get key => const LogDataKey('circular');

  @override
  LogContextData describe() {
    final json = <String, Object?>{};
    json['self'] = json;
    return LogContextData(json);
  }
}

/// A provider that logs an error while it describes.
final class _Logging implements LogContextProvider {
  @override
  LogDataKey get key => const LogDataKey('logging');

  @override
  LogContextData? describe() {
    Logan.error(message: 'inner');
    return const LogContextData({'ok': true});
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() async {
    Logan.contextProviders.clear();
    await Logan.dispose();
  });

  test('an error entry gets the context of each provider', () async {
    // Arrange
    await startLog();
    Logan.contextProviders
      ..add(_Provider(key: const LogDataKey('trail'), value: const LogContextData({'screens': 2})))
      ..add(_Provider(key: const LogDataKey('cart'), value: const LogContextData({'items': 3})));

    // Act
    Logan.error(message: 'failed', data: {'code': 7});

    // Assert
    expect(currentEntries().single.data, {
      'code': 7,
      'trail': {'screens': 2},
      'cart': {'items': 3},
    });
  });

  test('a fatal entry gets the context too', () async {
    // Arrange
    await startLog();
    Logan.contextProviders.add(_Provider(key: const LogDataKey('trail'), value: const LogContextData({'screens': 1})));

    // Act
    Logan.fatal(message: 'crashed');

    // Assert
    expect(currentEntries().single.data, {
      'trail': {'screens': 1},
    });
  });

  test('the entries below an error never read the providers', () async {
    // Arrange
    await startLog();
    final provider = _Provider(key: const LogDataKey('trail'), value: const LogContextData({'a': 1}));
    Logan.contextProviders.add(provider);

    // Act
    Logan.trace(message: 't');
    Logan.debug(message: 'd');
    Logan.info(message: 'i');
    Logan.warning(message: 'w');

    // Assert
    expect(provider.calls, 0);
    expect(currentEntries().map((entry) => entry.data), everyElement(isNull));
  });

  test('the data the app gave under the same key is kept', () async {
    // Arrange
    await startLog();
    Logan.contextProviders.add(
      _Provider(key: const LogDataKey('trail'), value: const LogContextData({'from': 'provider'})),
    );

    // Act
    Logan.error(message: 'failed', data: {'trail': 'app'});

    // Assert
    expect(currentEntries().single.data, {'trail': 'app'});
  });

  test('a provider that gives nothing adds nothing', () async {
    // Arrange
    await startLog();
    Logan.contextProviders.add(_Provider(key: const LogDataKey('trail'), value: null));

    // Act
    Logan.error(message: 'failed');

    // Assert
    expect(currentEntries().single.data, isNull);
  });

  test('a provider that throws leaves the entry written', () async {
    // Arrange
    await startLog();
    Logan.contextProviders
      ..add(_Failing())
      ..add(_Provider(key: const LogDataKey('trail'), value: const LogContextData({'a': 1})));

    // Act
    Logan.error(message: 'failed');

    // Assert
    expect(currentEntries().single.data, {
      'trail': {'a': 1},
    });
  });

  test('a provider whose JSON cannot be written leaves the entry written', () async {
    // Arrange
    await startLog();
    Logan.contextProviders
      ..add(_Circular())
      ..add(_Provider(key: const LogDataKey('trail'), value: const LogContextData({'a': 1})));

    // Act
    Logan.error(message: 'failed');

    // Assert
    expect(currentEntries().single.data, {
      'trail': {'a': 1},
    });
  });

  test('a value JSON cannot hold is written as the rest of the data', () async {
    // Arrange
    await startLog();
    Logan.contextProviders.add(
      _Provider(
        key: const LogDataKey('trail'),
        value: const LogContextData({'severity': LogSeverity.info, 'wait': Duration(seconds: 2)}),
      ),
    );

    // Act
    Logan.error(message: 'failed');

    // Assert
    expect(currentEntries().single.data, {
      'trail': {'severity': 'info', 'wait': 2000000},
    });
  });

  test('an entry a provider writes gets no context and cannot loop', () async {
    // Arrange
    await startLog();
    Logan.contextProviders.add(_Logging());

    // Act
    Logan.error(message: 'outer');

    // Assert
    final entries = currentEntries();
    expect(messagesOf(entries), unorderedEquals(['inner', 'outer']));
    expect(entries.firstWhere((entry) => entry.message == 'inner').data, isNull);
    expect(entries.firstWhere((entry) => entry.message == 'outer').data, {
      'logging': {'ok': true},
    });
  });

  test('an error written before initialize gets the context of then', () async {
    // Arrange
    Logan.contextProviders.add(_Provider(key: const LogDataKey('trail'), value: const LogContextData({'early': true})));
    Logan.error(message: 'early');

    // Act
    await startLog();

    // Assert
    expect(currentEntries().single.data, {
      'trail': {'early': true},
    });
  });

  test('a removed provider adds nothing more', () async {
    // Arrange
    await startLog();
    final provider = _Provider(key: const LogDataKey('trail'), value: const LogContextData({'a': 1}));
    Logan.contextProviders.add(provider);
    Logan.contextProviders.remove(provider);

    // Act
    Logan.error(message: 'failed');

    // Assert
    expect(currentEntries().single.data, isNull);
    expect(provider.calls, 0);
  });
}
