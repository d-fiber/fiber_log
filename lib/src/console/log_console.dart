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

import 'package:fiber_log/src/console/console_entry_format.dart';
import 'package:fiber_log/src/write/entry_draft.dart';
import 'package:flutter/foundation.dart';

/// The console of a debug build, where each entry is also printed as it is
/// written, as `LogOptions.isPrintingToConsole` asks.
@internal
final class LogConsole {
  final ConsoleEntryFormat _format;

  /// Whether the entries are printed, set by `Logan.initialize()` from its
  /// options.
  bool isEnabled = kDebugMode;

  /// The console of this platform, printing in a debug build only until
  /// [isEnabled] says otherwise.
  LogConsole() : _format = ConsoleEntryFormat.forPlatform();

  /// Prints [draft], written on the screen [route], when [isEnabled].
  void show({required EntryDraft draft, required String? route}) {
    if (isEnabled) {
      debugPrint(_format.format(draft: draft, route: route));
    }
  }
}
