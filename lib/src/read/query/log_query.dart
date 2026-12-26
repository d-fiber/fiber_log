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

import 'package:fiber_log/src/model/log_severity.dart';
import 'package:fiber_log/src/model/log_tag.dart';
import 'package:fiber_log/src/read/query/log_order.dart';
import 'package:fiber_log/src/storage/value/run_id.dart';
import 'package:fiber_parity/fiber_parity.dart';
import 'package:meta/meta.dart';

/// Which entries a read of `Logan.logs` gives, and in which order.
///
/// Every filter left out matches every entry, and the filters given all
/// have to match. A list given empty matches no entry, and a value
/// listed twice matches as if listed once. Two queries are equal when
/// their filters are, their lists holding the same values in the same
/// order.
///
/// ```dart
/// final problems = Logan.logs.where(
///   LogQuery(
///     runs: [Logan.run!.id],
///     minSeverity: LogSeverity.warning,
///     tags: const [AppTags.payment],
///     text: 'refused',
///     limit: 100,
///   ),
/// );
/// ```
///
/// A time names an instant, so a local [DateTime] and a UTC one of the same
/// instant select the same entries. The time of an entry is the clock of
/// the device when it was written, which can go back: [order] follows the
/// order the entries were written in, not their time.
@immutable
final class LogQuery with Parity {
  /// The runs the entries belong to, every run when `null`.
  final List<RunId>? runs;

  /// The earliest time of an entry, included, without limit when `null`.
  final DateTime? from;

  /// The time the entries are before, excluded, without limit when `null`.
  final DateTime? to;

  /// The least serious severity of an entry, every severity when `null`.
  final LogSeverity? minSeverity;

  /// The severities an entry has one of, every severity when `null`.
  final List<LogSeverity>? severities;

  /// The tags an entry has one of, every entry, untagged ones included,
  /// when `null`.
  final List<LogTag>? tags;

  /// The screen an entry was written on, as its `LogContext.route`, every
  /// screen when `null`.
  final String? route;

  /// A text the message of an entry contains, ignoring case, letters
  /// outside ASCII included, every message when `null`.
  ///
  /// It is matched literally, with no wildcard.
  final String? text;

  /// Whether an entry carries an error: `true` for the entries with one,
  /// `false` for the entries without, every entry when `null`.
  final bool? isFailed;

  /// The order of the entries.
  final LogOrder order;

  /// The most entries a read gives, 0 or more, all of them when `null`.
  ///
  /// `count`, `exists`, `statistics` and `page` do not read it.
  final int? limit;

  /// How many entries a read skips first, 0 or more.
  ///
  /// The entries written meanwhile move the entries an offset skips:
  /// `page` reads a long list without repeating nor skipping one.
  final int offset;

  /// A query of the entries that match every filter given, in [order].
  const LogQuery({
    this.runs,
    this.from,
    this.to,
    this.minSeverity,
    this.severities,
    this.tags,
    this.route,
    this.text,
    this.isFailed,
    this.order = LogOrder.newestFirst,
    this.limit,
    this.offset = 0,
  });

  @override
  void props(ParityProps props) => props
    ..value(name: 'runs', value: runs)
    ..value(name: 'from', value: from)
    ..value(name: 'to', value: to)
    ..value(name: 'minSeverity', value: minSeverity)
    ..value(name: 'severities', value: severities)
    ..value(name: 'tags', value: tags)
    ..value(name: 'route', value: route)
    ..value(name: 'text', value: text)
    ..value(name: 'isFailed', value: isFailed)
    ..value(name: 'order', value: order)
    ..value(name: 'limit', value: limit)
    ..value(name: 'offset', value: offset);
}
