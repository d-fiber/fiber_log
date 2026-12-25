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

import 'dart:ui';

import 'package:fiber_log/fiber_log.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/scenario_log.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FlutterExceptionHandler? flutterHandler;
  late ErrorCallback? platformHandler;

  setUp(() {
    flutterHandler = FlutterError.onError;
    platformHandler = WidgetsBinding.instance.platformDispatcher.onError;
  });

  tearDown(() async {
    Logan.uncaughtListeners.clear();
    await Logan.dispose();
    FlutterError.onError = flutterHandler;
    WidgetsBinding.instance.platformDispatcher.onError = platformHandler;
  });

  test('a Flutter error is written, then handed to the handler before '
      'Logan', () async {
    // Arrange
    final seen = <Object>[];
    FlutterError.onError = (details) => seen.add(details.exception);
    await startLog();

    // Act
    FlutterError.onError!(FlutterErrorDetails(exception: StateError('layout')));

    // Assert
    expect(currentEntries().single.tag, LogTag.uncaught);
    expect(seen, hasLength(1));
  });

  test('a handler installed after Logan stays in place when Logan is '
      'disposed', () async {
    // Arrange
    await startLog();
    final seen = <Object>[];
    final log = FlutterError.onError!;
    void reporter(FlutterErrorDetails details) {
      seen.add(details.exception);
      log(details);
    }

    FlutterError.onError = reporter;

    // Act
    await Logan.dispose();

    // Assert
    expect(FlutterError.onError, reporter);
  });

  test('a handler of Logan kept by a later handler writes nothing once Logan '
      'is disposed, so the next run gets each error once', () async {
    // Arrange
    await startLog();
    final log = FlutterError.onError!;
    void reporter(FlutterErrorDetails details) => log(details);
    FlutterError.onError = reporter;
    await Logan.dispose();
    await startLog();

    // Act
    FlutterError.onError!(FlutterErrorDetails(exception: StateError('once')));

    // Assert
    expect(currentMessages(), ['Uncaught Flutter error.']);
  });

  test('a handler before Logan that logs the error writes it once more, '
      'without a loop', () async {
    // Arrange
    FlutterError.onError = (details) => Logan.warning(message: 'Seen by the reporter.', error: details.exception);
    await startLog();

    // Act
    FlutterError.onError!(FlutterErrorDetails(exception: StateError('twice')));

    // Assert
    expect(currentMessages(), ['Uncaught Flutter error.', 'Seen by the reporter.']);
  });

  test('an uncaught error whose toString throws is still written and still '
      'handed on', () async {
    // Arrange
    final seen = <Object>[];
    FlutterError.onError = (details) => seen.add(details.exception);
    await startLog();

    // Act
    FlutterError.onError!(FlutterErrorDetails(exception: _ThrowingError()));

    // Assert
    expect(currentEntries().single.error!.type, '_ThrowingError');
    expect(seen, hasLength(1));
  });

  test('an uncaught Flutter error with a context says where it '
      'happened', () async {
    // Arrange
    await startLog();

    // Act
    FlutterError.onError!(
      FlutterErrorDetails(exception: StateError('paint'), context: ErrorDescription('while painting the cart')),
    );

    // Assert
    expect(currentMessages(), ['Uncaught Flutter error while painting the cart.']);
  });

  test('the handlers are given back after dispose', () async {
    // Arrange
    final before = FlutterError.onError;
    final beforePlatform = WidgetsBinding.instance.platformDispatcher.onError;
    await startLog();

    // Act
    await Logan.dispose();

    // Assert
    expect(FlutterError.onError, before);
    expect(WidgetsBinding.instance.platformDispatcher.onError, beforePlatform);
  });
  test('a listener is told of a Flutter error before Logan writes it', () async {
    // Arrange
    await startLog();
    final listener = _RecordingListener();
    Logan.uncaughtListeners.add(listener.call);
    final error = StateError('layout');

    // Act
    FlutterError.onError!(FlutterErrorDetails(exception: error, context: ErrorDescription('while laying out')));

    // Assert
    final seen = listener.errors.single;
    expect(seen.error, same(error));
    expect(seen.source, UncaughtErrorSource.flutter);
    expect(seen.message, 'Uncaught Flutter error while laying out.');
    expect(listener.entriesWhenTold, [0]);
    expect(currentEntries().single.tag, LogTag.uncaught);
  });

  test('a listener that throws stops neither the next listener nor the entry', () async {
    // Arrange
    await startLog();
    final listener = _RecordingListener();
    Logan.uncaughtListeners
      ..add(_throwingListener)
      ..add(listener.call);

    // Act
    FlutterError.onError!(FlutterErrorDetails(exception: StateError('paint')));

    // Assert
    expect(listener.errors, hasLength(1));
    expect(currentEntries(), hasLength(1));
  });

  test('a listener removed is told nothing more', () async {
    // Arrange
    await startLog();
    final listener = _RecordingListener();
    Logan.uncaughtListeners.add(listener.call);
    Logan.uncaughtListeners.remove(listener.call);

    // Act
    FlutterError.onError!(FlutterErrorDetails(exception: StateError('paint')));

    // Assert
    expect(listener.errors, isEmpty);
  });

  test('a Flutter error whose context cannot be described is written and still reaches the handler set before '
      'Logan', () async {
    // Arrange
    final handled = <FlutterErrorDetails>[];
    FlutterError.onError = handled.add;
    await startLog();
    final details = FlutterErrorDetails(
      exception: StateError('boom'),
      context: DiagnosticsProperty<Object>('while', _ThrowingError()),
    );

    // Act
    FlutterError.onError!(details);

    // Assert
    expect(handled.length == 1 && identical(handled.single, details), isTrue);
    expect(currentEntries().single.message, 'Uncaught Flutter error.');
  });
}

final class _RecordingListener {
  final List<UncaughtError> errors = [];
  final List<int> entriesWhenTold = [];

  void call(UncaughtError error) {
    errors.add(error);
    entriesWhenTold.add(currentEntries().length);
  }
}

void _throwingListener(UncaughtError error) => throw StateError('the listener is broken');

final class _ThrowingError extends Error {
  @override
  String toString() => throw StateError('toString is broken');
}
