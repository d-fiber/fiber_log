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

/// The writing of the logs, and nothing else: an app writes entries to the
/// current run without seeing how the logs are started, read, sent or
/// cleared.
///
/// The code that starts Log and may read its logs imports
/// `package:fiber_log/fiber_log.dart`. The rest of the app imports this
/// library, so that it can write an entry but never open, read or delete
/// the logs of the user:
///
/// ```dart
/// abstract final class AppTags {
///   static const LogTag payment = LogTag('payment');
/// }
///
/// log.info(message: 'Cart paid.', tag: AppTags.payment);
/// const LogWriter payments = LogWriter(AppTags.payment);
/// payments.warning(message: 'Card refused.', data: {'attempt': 2});
/// ```
///
/// `LogNavigatorObserver` is here too: it writes the changes of screen and
/// reads nothing.
library;

export 'package:fiber_log/src/annotation/log_messages.dart'
    show DebugLog, ErrorLog, FatalLog, InfoLog, LogMessages, TraceLog, WarningLog;
export 'package:fiber_log/src/context/log_navigator_observer.dart';
export 'package:fiber_log/src/model/log_tag.dart';
export 'package:fiber_log/src/write/log.dart';
export 'package:fiber_log/src/write/log_group_writer.dart';
export 'package:fiber_log/src/write/log_writer.dart';
