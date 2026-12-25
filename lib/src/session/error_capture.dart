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

import 'package:fiber_log/src/uncaught/uncaught_error.dart';
import 'package:fiber_log/src/uncaught/uncaught_error_source.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Called for each error nothing caught.
@internal
typedef UncaughtErrorCallback = void Function(UncaughtError error);

/// Writes the errors nothing caught, from Flutter and from the rest of the
/// app, then hands them to the handlers that were there before, so that
/// they are still printed and still reach another reporter.
@internal
final class ErrorCapture {
  final UncaughtErrorCallback _onError;
  FlutterExceptionHandler? _previousFlutter;
  ErrorCallback? _previousPlatform;
  bool _isInstalled = false;

  /// A capture reporting each uncaught error to [_onError].
  ErrorCapture(this._onError);

  /// Starts catching the uncaught errors.
  void install() {
    if (_isInstalled) return;
    _isInstalled = true;
    _previousFlutter = FlutterError.onError;
    FlutterError.onError = _onFlutterError;
    final dispatcher = WidgetsBinding.instance.platformDispatcher;
    _previousPlatform = dispatcher.onError;
    dispatcher.onError = _onPlatformError;
  }

  /// Gives the handlers back as they were before [install].
  ///
  /// A handler installed after this capture, which may call it, is left in
  /// place rather than dropped: the handlers of this capture then only
  /// hand each error on, so that it is neither lost nor written twice by
  /// a later capture.
  void uninstall() {
    if (!_isInstalled) return;
    _isInstalled = false;
    if (FlutterError.onError == _onFlutterError) {
      FlutterError.onError = _previousFlutter;
    }
    final dispatcher = WidgetsBinding.instance.platformDispatcher;
    if (dispatcher.onError == _onPlatformError) {
      dispatcher.onError = _previousPlatform;
    }
  }

  void _onFlutterError(FlutterErrorDetails details) {
    try {
      if (_isInstalled) {
        final context = _describe(details.context);
        _onError(
          UncaughtError(
            error: details.exception,
            stackTrace: details.stack,
            source: UncaughtErrorSource.flutter,
            message: context == null ? 'Uncaught Flutter error.' : 'Uncaught Flutter error $context.',
          ),
        );
      }
    } finally {
      _previousFlutter?.call(details);
    }
  }

  static String? _describe(DiagnosticsNode? context) {
    try {
      return context?.toDescription();
    } on Object {
      return null;
    }
  }

  bool _onPlatformError(Object error, StackTrace stackTrace) {
    if (_isInstalled) {
      _onError(
        UncaughtError(
          error: error,
          stackTrace: stackTrace,
          source: UncaughtErrorSource.platform,
          message: 'Uncaught error.',
        ),
      );
    }
    return _previousPlatform?.call(error, stackTrace) ?? false;
  }
}
