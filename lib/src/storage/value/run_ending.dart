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

/// How a run ended, deduced at the next launch from its last entry.
///
/// The system stops an app without warning it: a swipe in the app
/// switcher, a lack of memory or a native crash leave no time to write
/// anything. So the next launch reads where the run was when it stopped,
/// and stores it in the `ending` column of the run by its name.
///
/// ```dart
/// runs.end(run: id, ending: RunEnding.closed, endedAt: DateTime.now());
/// ```
enum RunEnding {
  /// The run is the current one.
  running,

  /// The app called `Logan.dispose()`.
  closed,

  /// The last entry was a fatal one.
  crashed,

  /// The app was in the background when it stopped: most often the user or
  /// the system closed it.
  stoppedInBackground,

  /// The app was in the foreground when it stopped, with no fatal entry:
  /// most often a native crash or a freeze the system ended.
  stoppedInForeground,
}
