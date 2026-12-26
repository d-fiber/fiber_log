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

import 'package:fiber_log/src/read/page/log_cursor.dart';
import 'package:fiber_log/src/read/query/log_query.dart';
import 'package:fiber_parity/fiber_parity.dart';
import 'package:meta/meta.dart';

/// A request for one page of the entries [query] matches: [size] entries
/// after the cursor [after], or from the start without one.
///
/// ```dart
/// LogPageRequest? request = const LogPageRequest(size: 100);
/// while (request != null) {
///   final page = Logan.logs.page(request);
///   show(page.entries);
///   request = page.next;
/// }
/// ```
@immutable
final class LogPageRequest with Parity {
  /// How many entries a page holds when the request does not say.
  static const int defaultSize = 50;

  /// The entries the pages go through, in the order of its
  /// [LogQuery.order]. Its [LogQuery.limit] and [LogQuery.offset] are not
  /// read: the pages give every entry it matches.
  final LogQuery query;

  /// How many entries the page holds at most, 1 or more.
  final int size;

  /// The end of the previous page, `null` for the first page.
  final LogCursor? after;

  /// The first page of [size] entries of [query] when [after] is left out,
  /// the page that follows [after] otherwise.
  const LogPageRequest({this.query = const LogQuery(), this.size = defaultSize, this.after});

  @override
  void props(ParityProps props) => props
    ..value(name: 'query', value: query)
    ..value(name: 'size', value: size)
    ..value(name: 'after', value: after);
}
