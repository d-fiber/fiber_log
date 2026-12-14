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

import 'package:meta/meta.dart';

/// A style of the text printed to a console that renders ANSI escape
/// codes, such as the debug console of VS Code or the run console of
/// Android Studio.
@internal
enum AnsiStyle {
  /// Bold text.
  bold(1),

  /// Faint text, for what comes second.
  dim(2),

  /// Red text.
  red(31),

  /// Green text.
  green(32),

  /// Yellow text.
  yellow(33),

  /// Cyan text.
  cyan(36),

  /// White text.
  white(37),

  /// Grey text.
  grey(90),

  /// A red background.
  onRed(41);

  /// The number of the style in its escape code.
  final int code;
  static const String _escape = '\x1B[';
  static const String _reset = '${_escape}0m';

  const AnsiStyle(this.code);

  /// [text] in [styles], followed by the code that resets every style, so
  /// that a style never bleeds into the text after it. [text] is returned
  /// as it is when [styles] is empty or [text] is.
  static String paint({required String text, required List<AnsiStyle> styles}) {
    if (styles.isEmpty || text.isEmpty) return text;
    final codes = styles.map((style) => style.code).join(';');
    return '$_escape${codes}m$text$_reset';
  }
}
