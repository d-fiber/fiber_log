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

import 'package:fiber_log/src/error/log_exception_of.dart';
import 'package:fiber_log/src/error/log_operation.dart';
import 'package:fiber_log/src/feed/log_change.dart';
import 'package:fiber_log/src/feed/log_feed.dart';
import 'package:fiber_log/src/feed/log_feed_listener.dart';
import 'package:fiber_log/src/model/log_entry.dart';
import 'package:fiber_log/src/read/query/log_order.dart';
import 'package:fiber_log/src/read/query/log_query.dart';
import 'package:fiber_log/src/storage/value/log_id.dart';
import 'package:fiber_log/src/store/reading/log_filter.dart';
import 'package:fiber_log/src/store/reading/log_reader.dart';
import 'package:meta/meta.dart';

/// The stream of `Logan.logs.tail`: each entry that matches its query,
/// written after it is listened to, the oldest first.
///
/// It listens to its feed only while it is listened to: a subscription
/// that is cancelled leaves nothing behind, and the end of the session
/// closes the stream. A read that fails is added to the stream as a
/// `LogException`, and the stream goes on.
@internal
final class EntriesTail implements LogFeedListener {
  final LogReader _reader;
  final LogFeed _feed;
  final LogQuery _query;
  late final StreamController<LogEntry> _controller;
  LogId _last = const LogId(0);

  /// A tail of the entries of [_query], read through [_reader] whenever
  /// [_feed] tells of a change.
  EntriesTail({required this._reader, required this._feed, required this._query}) {
    _controller = StreamController<LogEntry>(onListen: _listen, onCancel: _cancel);
  }

  /// The stream, which can be listened to once.
  Stream<LogEntry> get stream => _controller.stream;

  @override
  void changed(LogChange change) => _guard(() => _readNewEntries(change));

  @override
  void close() => unawaited(_controller.close());

  void _listen() {
    if (_feed.isClosed) {
      close();
      return;
    }
    _feed.add(this);
    _guard(() => _last = _reader.lastId() ?? const LogId(0));
  }

  void _cancel() => _feed.remove(this);

  void _readNewEntries(LogChange change) {
    var last = _last;
    if (change.keptUpTo case final kept? when kept.value < last.value) {
      last = kept;
    }
    final entries = _reader.entries(
      filter: LogFilter(query: _query, newerThan: last),
      limit: null,
      offset: 0,
    );
    _last = _reader.lastId() ?? const LogId(0);
    final oldestFirst = _query.order == LogOrder.oldestFirst ? entries : entries.reversed;
    oldestFirst.forEach(_controller.add);
  }

  void _guard(void Function() read) {
    try {
      read();
    } on Object catch (failure, failureStack) {
      _controller.addError(
        logExceptionOf(error: failure, stackTrace: failureStack, during: LogOperation.read),
        failureStack,
      );
    }
  }
}
