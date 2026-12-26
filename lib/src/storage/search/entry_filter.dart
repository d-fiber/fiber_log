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

import 'package:fiber_log/gen/database/tables.g.dart';
import 'package:fiber_log/src/storage/value/context_id.dart';
import 'package:fiber_log/src/storage/value/log_id.dart';
import 'package:fiber_log/src/storage/value/run_id.dart';
import 'package:fiber_log/src/storage/value/severity_rank.dart';
import 'package:meta/meta.dart';

/// Which entries a read of `EntryDao` keeps, and in which order.
///
/// Every condition left out keeps every entry, so `const EntryFilter()`
/// reads them all, the latest first. The conditions given all apply
/// together.
///
/// Two of them need a read before the query itself: the contexts of
/// [route], read from their JSON, and the messages that hold a [text] with
/// letters outside ASCII, which the database cannot lower, so they are
/// folded in Dart.
///
/// ```dart
/// final errors = storage.entries.read(
///   const EntryFilter(minSeverity: SeverityRank(4), tags: ['network']),
///   limit: 50,
/// );
/// ```
@immutable
final class EntryFilter {
  /// The runs the entries were written in, every run when `null`.
  final List<RunId>? runs;

  /// The first time kept, included, no bound when `null`.
  final DateTime? from;

  /// The time the entries end before, excluded, no bound when `null`.
  final DateTime? to;

  /// The lowest severity kept, every severity when `null`.
  final SeverityRank? minSeverity;

  /// The severities kept, every severity when `null`.
  final List<SeverityRank>? severities;

  /// The tags kept, every tag when `null`. An entry with no tag is kept by
  /// no list of tags.
  final List<String>? tags;

  /// The screen the entries were written on, as their context records it,
  /// every screen when `null`.
  final String? route;

  /// A text the message holds, ignoring case, every message when `null` or
  /// empty.
  final String? text;

  /// `true` keeps the entries with an error, `false` the ones without, and
  /// `null` both.
  final bool? isFailed;

  /// The entry the read starts after, in the order of [isNewestFirst]: the
  /// last entry of the page before.
  final LogId? after;

  /// The entry the kept ones were written after, whatever the order.
  final LogId? newerThan;

  /// Whether the entries come the latest written first, `true` by default.
  final bool isNewestFirst;

  /// A filter keeping the entries that meet every condition given.
  const EntryFilter({
    this.runs,
    this.from,
    this.to,
    this.minSeverity,
    this.severities,
    this.tags,
    this.route,
    this.text,
    this.isFailed,
    this.after,
    this.newerThan,
    this.isNewestFirst = true,
  });

  /// The [text] lowered by [fold] when it holds a character outside ASCII,
  /// which the search reads in Dart; `null` otherwise.
  String? get foldedText => switch (text) {
    final text? when text.isNotEmpty && !_isAscii(text) => fold(text),
    _ => null,
  };

  /// Whether [writeTo] writes a condition when it is given the entries
  /// found by [foldedText].
  bool get isFiltering => (text?.isNotEmpty ?? false) || isFilteringBesideFoldedText;

  /// Whether [writeTo] writes a condition when it is not given the entries
  /// found by [foldedText], as while the search looks for them.
  bool get isFilteringBesideFoldedText =>
      runs != null ||
      from != null ||
      to != null ||
      minSeverity != null ||
      severities != null ||
      tags != null ||
      route != null ||
      foldedText == null && (text?.isNotEmpty ?? false) ||
      isFailed != null ||
      after != null ||
      newerThan != null;

  /// Writes the conditions of this filter to [entries]: those of the
  /// entries in [routeContexts], the contexts of [route], and in [found], the
  /// entries whose message holds [foldedText], when they are given.
  ///
  /// The text outside ASCII adds no condition when [found] is `null`, as
  /// when the search looks for it among the entries of the other
  /// conditions. Returns [entries].
  @internal
  EntryRowWhere writeTo({required EntryRowWhere entries, List<ContextId>? routeContexts, List<LogId>? found}) {
    if (runs case final runs?) {
      entries.runId.isIn(runs);
    }
    if (from case final from?) {
      entries.time.gte(from);
    }
    if (to case final to?) {
      entries.time.lt(to);
    }
    if (minSeverity case final minSeverity?) {
      entries.severity.gte(minSeverity);
    }
    if (severities case final severities?) {
      entries.severity.isIn(severities);
    }
    if (tags case final tags?) {
      entries.tag.isIn(tags);
    }
    if (routeContexts != null) {
      entries.contextId.isIn(routeContexts);
    }
    if (text case final text? when text.isNotEmpty && _isAscii(text)) {
      entries.message.containsIgnoringCase(text);
    }
    if (found != null) {
      entries.id.isIn(found);
    }
    if (isFailed case final isFailed?) {
      isFailed ? entries.error.isNotNull() : entries.error.isNull();
    }
    if (after case final after?) {
      isNewestFirst ? entries.id.lt(after) : entries.id.gt(after);
    }
    if (newerThan case final newerThan?) {
      entries.id.gt(newerThan);
    }
    return entries;
  }

  /// [text] in lower case, accented letters included: how the search
  /// compares a message with a text outside ASCII.
  ///
  /// ```dart
  /// EntryFilter.fold('ÉTÉ'); // 'été'
  /// ```
  static String fold(String text) => text.toLowerCase();

  static bool _isAscii(String text) => text.codeUnits.every((unit) => unit < 0x80);
}
