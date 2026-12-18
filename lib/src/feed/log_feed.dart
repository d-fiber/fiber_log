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
import 'package:fiber_log/src/storage/value/log_id.dart';
import 'package:meta/meta.dart';

/// Tells its listeners that entries were written or deleted, once per
/// burst: the changes made in one turn of the event loop reach them in one
/// microtask, so that a loop writing a thousand entries reads them once.
///
/// It does nothing while no one listens, so writing costs nothing more
/// without a stream of `Logan.logs`.
@internal
final class LogFeed {
  final Set<LogFeedListener> _listeners = {};
  LogChange? _pending;
  bool _isClosed = false;

  /// Whether the session of this feed ended: a stream listened to after
  /// that closes at once.
  bool get isClosed => _isClosed;

  /// How many streams listen, so that a test sees that a cancelled
  /// subscription leaves nothing behind.
  @visibleForTesting
  int get listenerCount => _listeners.length;

  /// Adds [listener], until [remove] or [close].
  void add(LogFeedListener listener) => _listeners.add(listener);

  /// Removes [listener], which hears nothing more.
  void remove(LogFeedListener listener) => _listeners.remove(listener);

  /// Tells that an entry was written.
  void written() => _mark(const LogChange());

  /// Tells that entries were deleted, leaving [keptUpTo] the last entry,
  /// `LogId(0)` when none is left.
  void deleted(LogId keptUpTo) => _mark(LogChange(keptUpTo: keptUpTo));

  /// Tells that a run was described or deleted without an entry deleted.
  void runsChanged() => _mark(const LogChange(isChangingRuns: true));

  /// Closes every listener, and tells nothing more.
  void close() {
    _isClosed = true;
    _pending = null;
    final listeners = [..._listeners];
    _listeners.clear();
    for (final listener in listeners) {
      listener.close();
    }
  }

  void _mark(LogChange change) {
    if (_isClosed || _listeners.isEmpty) return;
    final pending = _pending;
    if (pending == null) {
      scheduleMicrotask(_flush);
    }
    _pending = pending?.then(change) ?? change;
  }

  void _flush() {
    final change = _pending;
    _pending = null;
    if (change == null || _isClosed) return;
    for (final listener in [..._listeners]) {
      listener.changed(change);
    }
  }
}
