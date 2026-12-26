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

import 'package:fiber_log/fiber_log.dart';
import 'package:fiber_log/src/session/current_session.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/scenario_log.dart';

const LogTag _followed = LogTag('followed');

const LogTag _elsewhere = LogTag('elsewhere');

/// A read of the count of the entries tagged [_followed] that counts how
/// many times it reads the database.
final class _CountingRead {
  int reads = 0;
  late final LogObservable<int> read = LogObservable<int>.internal(
    read: () {
      reads++;
      return Logan.logs.tag(_followed).count.value;
    },
    relevantTo: () => const LogQuery(tags: {_followed}),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(Logan.dispose);

  group('several listeners of one stream', () {
    test('each get the result on listen and each change', () async {
      // Arrange
      await startLog();
      final stream = Logan.logs.count.stream;
      final first = <int>[];
      final second = <int>[];
      final firstSubscription = stream.listen(first.add);
      final secondSubscription = stream.listen(second.add);
      await settle();

      // Act
      Logan.info(message: 'Seen by both.');
      await settle();

      // Assert
      expect(first, [0, 1]);
      expect(second, [0, 1]);
      await firstSubscription.cancel();
      await secondSubscription.cancel();
    });

    test('a listener that cancels leaves the other one going', () async {
      // Arrange
      await startLog();
      final stream = Logan.logs.count.stream;
      final kept = <int>[];
      final cancelled = <int>[];
      final keptSubscription = stream.listen(kept.add);
      final cancelledSubscription = stream.listen(cancelled.add);
      await settle();

      // Act
      await cancelledSubscription.cancel();
      Logan.info(message: 'Seen by one.');
      await settle();

      // Assert
      expect(kept, [0, 1]);
      expect(cancelled, [0]);
      expect(requireCurrentSession().store.feed.listenerCount, 1);
      await keptSubscription.cancel();
      expect(requireCurrentSession().store.feed.listenerCount, 0);
    });

    test('all end with dispose', () async {
      // Arrange
      await startLog();
      final stream = Logan.logs.count.stream;
      final first = Completer<void>();
      final second = Completer<void>();
      stream
        ..listen(null, onDone: first.complete)
        ..listen(null, onDone: second.complete);
      await settle();

      // Act
      await Logan.dispose();

      // Assert
      await expectLater(Future.wait([first.future, second.future]), completes);
    });
  });

  group('a read of a query', () {
    test('is not read again for entries that do not match it', () async {
      // Arrange
      await startLog();
      await Logan.described;
      final counting = _CountingRead();
      final counts = <int>[];
      final subscription = counting.read.stream.listen(counts.add);
      await settle();
      final readsOnListen = counting.reads;

      // Act
      for (var index = 0; index < 10; index++) {
        Logan.info(message: 'Elsewhere $index.', tag: _elsewhere);
        await settle();
      }

      // Assert
      expect(readsOnListen, 1);
      expect(counting.reads, 1);
      expect(counts, [0]);
      await subscription.cancel();
    });

    test('is read again once per burst of entries that match it', () async {
      // Arrange
      await startLog();
      await Logan.described;
      final counting = _CountingRead();
      final counts = <int>[];
      final subscription = counting.read.stream.listen(counts.add);
      await settle();

      // Act
      Logan.info(message: 'Elsewhere.', tag: _elsewhere);
      Logan.info(message: 'Watched.', tag: _followed);
      Logan.info(message: 'Watched again.', tag: _followed);
      await settle();
      Logan.info(message: 'Elsewhere again.', tag: _elsewhere);
      await settle();

      // Assert
      expect(counting.reads, 2);
      expect(counts, [0, 2]);
      await subscription.cancel();
    });

    test('is read again after a deletion, whatever it deleted', () async {
      // Arrange
      await startLog();
      await Logan.described;
      Logan.info(message: 'Watched.', tag: _followed);
      final counting = _CountingRead();
      final counts = <int>[];
      final subscription = counting.read.stream.listen(counts.add);
      await settle();

      // Act
      Logan.logs.all.delete();
      await settle();

      // Assert
      expect(counting.reads, 2);
      expect(counts, [1, 0]);
      await subscription.cancel();
    });
  });

  test('value and stream fail with the same LogException', () async {
    // Arrange
    await startLog();
    final read = Logan.logs.latest(-1);
    Object? thrown;

    // Act
    try {
      read.value;
    } on LogException catch (failure) {
      thrown = failure;
    }

    // Assert
    expect(thrown, isLogException(LogErrorCode.invalidQuery));
    await expectLater(read.stream, emitsError(isLogException(LogErrorCode.invalidQuery)));
  });
}
