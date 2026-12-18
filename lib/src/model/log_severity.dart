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

/// How serious an entry is, from the least to the most serious.
///
/// The order of the values is the order of seriousness, so a run can be
/// read from a severity up, as in
/// `Logan.logs.atLeast(LogSeverity.warning)`.
enum LogSeverity {
  /// The path the code took, step by step, to follow a bug closely.
  trace(300),

  /// What a developer needs while writing the code.
  debug(500),

  /// What the app did: a screen opened, the network came back.
  info(800),

  /// Something unexpected the app recovered from.
  warning(900),

  /// Something that failed: a request, a parse, an uncaught exception.
  error(1000),

  /// Something the app cannot go on after.
  fatal(1200);

  /// The level of `dart:developer` that matches this severity, so that a
  /// log of `dart:developer` filters it like its own logs.
  final int level;

  const LogSeverity(this.level);

  /// Whether this severity is [other] or more serious.
  bool isAtLeast(LogSeverity other) => index >= other.index;
}
