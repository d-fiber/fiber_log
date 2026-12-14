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

import 'package:fiber_log/src/model/log_entry.dart';
import 'package:fiber_log/src/read/page/log_cursor.dart';
import 'package:fiber_log/src/read/page/log_page_request.dart';
import 'package:meta/meta.dart';

/// One page of entries, with the request of the page that follows it.
@immutable
final class LogPage {
  /// The entries of the page, in the order of its query.
  final List<LogEntry> entries;

  /// The request of the next page, `null` when this page is the last one.
  final LogPageRequest? next;

  /// A page of [entries], followed by the page [next] asks for, `null` on
  /// the last page.
  const LogPage({required this.entries, this.next});

  /// Whether another page follows this one.
  bool get isMoreAvailable => next != null;

  /// Where this page ended, `null` when it is the last one.
  LogCursor? get nextCursor => next?.after;
}
