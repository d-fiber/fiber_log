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

import 'package:fiber_log/src/console/ansi_style.dart';
import 'package:fiber_log/src/model/log_severity.dart';
import 'package:fiber_log/src/write/entry_draft.dart';
import 'package:flutter/foundation.dart';

/// How an entry is printed to the console of a debug build: one line with
/// its time, its severity, its tag, its screen and its message, then its
/// data and its error on the lines below, indented and faint.
///
/// ```text
/// 09:05:04.118 ERROR [sync] /settings  The sync failed.
///   data: {"attempt":2}
///   error: FormatException: unexpected character
///     #0      SyncService.pull (package:app/sync_service.dart:42:7)
///     ... 12 more frames
/// ```
///
/// With [isStyled], each part has its color, through ANSI escape codes.
/// Without, the text is plain, for a console that would show the codes.
@internal
@immutable
final class ConsoleEntryFormat {
  /// How many frames of a stack trace are printed: the others are counted.
  static const int maxFrames = 8;

  /// How many characters of the data are printed: the others are counted.
  static const int maxDataLength = 500;
  static const String _indent = '  ';

  /// Whether the text is in color.
  final bool isStyled;

  /// A format in color when [isStyled].
  const ConsoleEntryFormat(this.isStyled);

  /// The format for the console of this platform: in color where the
  /// console of the IDE renders ANSI escape codes, plain on iOS and macOS,
  /// whose Xcode console shows them, and on the web, where a browser may.
  factory ConsoleEntryFormat.forPlatform() => ConsoleEntryFormat(
    !kIsWeb &&
        switch (defaultTargetPlatform) {
          TargetPlatform.android || TargetPlatform.fuchsia || TargetPlatform.linux || TargetPlatform.windows => true,
          TargetPlatform.iOS || TargetPlatform.macOS => false,
        },
  );

  /// [draft] as printed to the console, written on the screen [route],
  /// `null` when no screen is known, its time read in the time zone of the
  /// device.
  String format({required EntryDraft draft, String? route}) {
    final severity = draft.severity;
    final messageLines = _linesOf(draft.message);
    final header = [
      _paint(text: _timeOf(draft.time.toLocal()), styles: const [AnsiStyle.dim]),
      _paint(text: severity.label, styles: severity.styles),
      if (draft.tag case final tag?) _paint(text: '[${_escaped(tag.name)}]', styles: const [AnsiStyle.bold]),
      if (route != null) _paint(text: _escaped(route), styles: const [AnsiStyle.grey]),
    ].join(' ');
    final lines = [
      ..._indented(['$header  ${messageLines.first}', ...messageLines.skip(1)]),
      if (draft.data case final data?) _faint('data: ${_escaped(_shortened(data))}'),
      if (draft.error case final error?) ...[
        ..._indented(_linesOf('error: ${error.type}: ${error.description}')).map(_faint),
        if (error.stackTrace case final stackTrace?)
          for (final frame in _framesOf(stackTrace)) _faint('$_indent${_escaped(frame)}'),
      ],
    ];
    return lines.join('\n');
  }

  /// [lines] with every line after the first indented, so that no line of
  /// a field starts as an entry of its own.
  static List<String> _indented(List<String> lines) => [lines.first, for (final line in lines.skip(1)) '$_indent$line'];

  /// The lines of [text], each with its control characters escaped.
  static List<String> _linesOf(String text) => [for (final line in text.split('\n')) _escaped(line)];

  /// [text] with each control character but the tab written as `\u{..}`,
  /// so that a carriage return, a newline or an ANSI escape from a message,
  /// a tag, a route or an error cannot forge an entry or move the cursor.
  static String _escaped(String text) {
    if (!text.codeUnits.any(_isControl)) return text;
    final escaped = StringBuffer();
    for (final unit in text.codeUnits) {
      escaped.write(_isControl(unit) ? '\\u{${unit.toRadixString(16)}}' : String.fromCharCode(unit));
    }
    return escaped.toString();
  }

  static bool _isControl(int unit) => (unit < 0x20 && unit != 0x09) || (unit >= 0x7F && unit <= 0x9F);

  String _paint({required String text, required List<AnsiStyle> styles}) =>
      isStyled ? AnsiStyle.paint(text: text, styles: styles) : text;

  String _faint(String line) => '$_indent${_paint(text: line, styles: const [AnsiStyle.dim])}';

  static String _timeOf(DateTime time) =>
      '${_two(time.hour)}:${_two(time.minute)}:${_two(time.second)}.'
      '${time.millisecond.toString().padLeft(3, '0')}';

  static String _two(int value) => value.toString().padLeft(2, '0');

  static String _shortened(String data) {
    if (data.length <= maxDataLength) return data;
    final end = _isHighSurrogate(data.codeUnitAt(maxDataLength - 1)) ? maxDataLength - 1 : maxDataLength;
    return '${data.substring(0, end)}... ${data.length - end} more characters';
  }

  static bool _isHighSurrogate(int codeUnit) => codeUnit >= 0xD800 && codeUnit <= 0xDBFF;

  static List<String> _framesOf(String stackTrace) {
    final frames = [
      for (final line in stackTrace.split('\n'))
        if (line.trim().isNotEmpty) line.trimRight(),
    ];
    if (frames.length <= maxFrames) return frames;
    return [...frames.take(maxFrames), '... ${frames.length - maxFrames} more frames'];
  }
}

/// How a severity shows in the console: a label of five characters, so
/// that the messages line up, and the color that makes it stand out.
extension on LogSeverity {
  String get label => switch (this) {
    LogSeverity.trace => 'TRACE',
    LogSeverity.debug => 'DEBUG',
    LogSeverity.info => 'INFO ',
    LogSeverity.warning => 'WARN ',
    LogSeverity.error => 'ERROR',
    LogSeverity.fatal => 'FATAL',
  };

  List<AnsiStyle> get styles => switch (this) {
    LogSeverity.trace => const [AnsiStyle.grey],
    LogSeverity.debug => const [AnsiStyle.cyan],
    LogSeverity.info => const [AnsiStyle.green],
    LogSeverity.warning => const [AnsiStyle.yellow],
    LogSeverity.error => const [AnsiStyle.bold, AnsiStyle.red],
    LogSeverity.fatal => const [AnsiStyle.bold, AnsiStyle.white, AnsiStyle.onRed],
  };
}
