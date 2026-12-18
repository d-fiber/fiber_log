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

import 'dart:async';

import 'package:fiber_log/src/feed/log_change.dart';
import 'package:fiber_log/src/feed/log_feed_listener.dart';
import 'package:fiber_log/src/read/query/log_query.dart';
import 'package:fiber_log/src/session/current_session.dart';
import 'package:fiber_log/src/storage/value/log_id.dart';
import 'package:fiber_log/src/store/reading/log_filter.dart';
import 'package:fiber_log/src/store/reading/log_reader.dart';
import 'package:meta/meta.dart';

/// The changes of the logs that can change a read of `Logan.logs`: an
/// event once per burst of writes, prunings or deletions, until
/// `Logan.dispose()` ends the stream.
///
/// When [relevantTo] is given, new entries notify the read only when one
/// of them matches its query, so a write elsewhere never reads it again.
///
/// Each listener follows the logs on its own. Listened to before
/// `Logan.initialize()` or after `Logan.dispose()`, the stream ends at
/// once.
@internal
Stream<void> readChanges([LogQuery Function()? relevantTo]) => Stream<void>.multi((controller) {
  final session = currentSession;
  if (session == null || session.store.feed.isClosed) {
    controller.closeSync();
    return;
  }
  final feed = session.store.feed;
  final listener = _ReadChangesListener(controller: controller, reader: session.reader, relevantTo: relevantTo?.call());
  feed.add(listener);
  controller.onCancel = () => feed.remove(listener);
});

/// What tells one listener of [readChanges] of the changes that concern
/// its read.
final class _ReadChangesListener implements LogFeedListener {
  final MultiStreamController<void> _controller;
  final LogReader _reader;
  final LogQuery? _relevantTo;
  LogId? _seenUpTo;

  _ReadChangesListener({required this._controller, required LogReader reader, required LogQuery? relevantTo})
    : _reader = reader,
      _relevantTo = relevantTo,
      _seenUpTo = relevantTo == null ? null : _lastIdOf(reader);

  @override
  void changed(LogChange change) {
    if (_concernsRead(change)) {
      _controller.addSync(null);
    }
  }

  @override
  void close() => _controller.closeSync();

  bool _concernsRead(LogChange change) {
    final relevantTo = _relevantTo;
    if (relevantTo == null) return true;
    try {
      final isConcerningRead =
          change.isChangingMoreThanNewEntries || _reader.exists(LogFilter(query: relevantTo, newerThan: _seenUpTo));
      _seenUpTo = _reader.lastId();
      return isConcerningRead;
    } on Object {
      // The read fails the same way and adds the LogException to its
      // stream, so a lookup that fails only asks for that read.
      return true;
    }
  }

  static LogId? _lastIdOf(LogReader reader) {
    try {
      return reader.lastId();
    } on Object {
      // Without the last id, the first lookup looks at every entry of the
      // query, as for logs without entries.
      return null;
    }
  }
}
