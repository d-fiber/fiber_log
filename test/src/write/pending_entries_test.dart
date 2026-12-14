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
import 'package:fiber_log/src/write/entry_draft.dart';
import 'package:fiber_log/src/write/pending_entries.dart';
import 'package:flutter_test/flutter_test.dart';

EntryDraft _draft(String message) =>
    EntryDraft(severity: LogSeverity.info, message: message, time: DateTime.utc(2026, 11, 27), elapsed: Duration.zero);

void main() {
  test('past its limit, the oldest entries are dropped', () {
    // Arrange
    final pending = PendingEntries(3);

    // Act
    for (final message in ['a', 'b', 'c', 'd', 'e']) {
      pending.add(_draft(message));
    }

    // Assert
    expect(pending.drain().map((draft) => draft.message), ['c', 'd', 'e']);
  });

  test('drain empties the buffer', () {
    // Arrange
    final pending = PendingEntries(3)..add(_draft('a'));
    pending.drain();

    // Act
    final drained = pending.drain();

    // Assert
    expect(drained, isEmpty);
  });
}
