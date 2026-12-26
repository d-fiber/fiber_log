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

import 'dart:developer' as developer;

import 'package:fiber_log/src/context_providers/log_context_provider.dart';
import 'package:fiber_log/src/model/log_severity.dart';
import 'package:fiber_log/src/write/entry_data.dart';
import 'package:meta/meta.dart';

/// Gathers what each of [providers] knows into the `data` of an error or
/// fatal entry, under the key of each provider.
///
/// A provider that throws, or gives a value that cannot be written, is
/// printed and left out, so that the entry is still written. An entry a
/// provider writes while it is asked gets no context, so that a provider
/// that logs cannot loop.
@internal
final class ContextCollector {
  /// The providers asked, read again for each entry.
  final List<LogContextProvider> providers;
  bool _isCollecting = false;

  /// A collector asking [providers], the list an app adds to and removes
  /// from. A provider listed twice is asked once.
  ContextCollector(this.providers);

  /// [data] with what each provider gives added under its key, [data]
  /// itself when no provider adds anything.
  ///
  /// The value [data] already holds under the key of a provider is kept,
  /// and that provider is not asked.
  Map<String, Object?>? addTo(Map<String, Object?>? data) {
    if (providers.isEmpty || _isCollecting) return data;
    _isCollecting = true;
    try {
      Map<String, Object?>? withContext;
      for (final provider in providers.toSet()) {
        final key = provider.key.value;
        if (data?.containsKey(key) ?? false) continue;
        if (_describe(provider) case final context?) {
          (withContext ??= {...?data})[key] = context;
        }
      }
      return withContext ?? data;
    } finally {
      _isCollecting = false;
    }
  }

  /// The JSON [provider] gives, `null` when it gives none, throws or gives
  /// a value that cannot be written.
  static Map<String, Object?>? _describe(LogContextProvider provider) {
    try {
      final context = provider.describe()?.json;
      if (context != null) {
        encodeEntryData(context);
      }
      return context;
    } on Object catch (failure, failureStack) {
      developer.log(
        'The context ${provider.key.value} could not be read.',
        name: 'log',
        level: LogSeverity.warning.level,
        error: failure,
        stackTrace: failureStack,
      );
      return null;
    }
  }
}
