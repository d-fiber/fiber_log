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

import 'package:fiber_log/fiber_log.dart';
import 'package:fiber_log/src/feed/log_change.dart';
import 'package:fiber_log/src/feed/log_feed.dart';
import 'package:fiber_log/src/feed/log_feed_listener.dart';
import 'package:flutter_test/flutter_test.dart';

final class _Listener implements LogFeedListener {
  final List<LogChange> changes = [];
  int closes = 0;

  @override
  void changed(LogChange change) => changes.add(change);

  @override
  void close() => closes++;
}

void main() {
  test('a burst of writes reaches a listener once, in a microtask', () async {
    // Arrange
    final feed = LogFeed();
    final listener = _Listener();
    feed.add(listener);

    // Act
    for (var index = 0; index < 10; index++) {
      feed.written();
    }
    final before = listener.changes.length;
    await Future<void>.delayed(Duration.zero);

    // Assert
    expect(before, 0);
    expect(listener.changes, hasLength(1));
    expect(listener.changes.single.isDeleting, isFalse);
  });

  test('deletions in a burst keep the lowest id left', () async {
    // Arrange
    final feed = LogFeed();
    final listener = _Listener();
    feed.add(listener);

    // Act
    feed
      ..deleted(const LogId(9))
      ..written()
      ..deleted(const LogId(4))
      ..deleted(const LogId(6));
    await Future<void>.delayed(Duration.zero);

    // Assert
    expect(listener.changes.single.keptUpTo, const LogId(4));
  });

  test('a removed listener hears nothing more', () async {
    // Arrange
    final feed = LogFeed();
    final listener = _Listener();
    feed
      ..add(listener)
      ..remove(listener);

    // Act
    feed.written();
    await Future<void>.delayed(Duration.zero);

    // Assert
    expect(listener.changes, isEmpty);
  });

  test('close closes every listener and drops the pending change', () async {
    // Arrange
    final feed = LogFeed();
    final listener = _Listener();
    feed
      ..add(listener)
      ..written();

    // Act
    feed.close();
    await Future<void>.delayed(Duration.zero);

    // Assert
    expect(feed.isClosed, isTrue);
    expect(listener.closes, 1);
    expect(listener.changes, isEmpty);
  });
}
