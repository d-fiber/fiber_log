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

import 'package:fiber_log/src/write/entry_draft.dart';
import 'package:meta/meta.dart';

/// The entries written before Logan is initialized, kept for the run it
/// starts, the oldest dropped past [limit].
@internal
final class PendingEntries {
  /// How many entries are kept.
  final int limit;
  final List<EntryDraft> _entries = [];
  int _first = 0;

  /// An empty buffer of at most [limit] entries.
  PendingEntries(this.limit);

  /// Keeps [entry], dropping the oldest one when [limit] is reached.
  void add(EntryDraft entry) {
    if (_entries.length < limit) {
      _entries.add(entry);
      return;
    }
    _entries[_first] = entry;
    _first = (_first + 1) % limit;
  }

  /// The entries kept, the oldest first, and empties the buffer.
  List<EntryDraft> drain() {
    final drained = [..._entries.skip(_first), ..._entries.take(_first)];
    _entries.clear();
    _first = 0;
    return drained;
  }
}
