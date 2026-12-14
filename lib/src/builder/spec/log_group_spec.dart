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

/// The severity of a message, by the annotation that gives it.
enum LogMessageLevel {
  /// `@TraceLog`.
  trace(annotation: 'TraceLog'),

  /// `@DebugLog`.
  debug(annotation: 'DebugLog'),

  /// `@InfoLog`.
  info(annotation: 'InfoLog'),

  /// `@WarningLog`.
  warning(annotation: 'WarningLog'),

  /// `@ErrorLog`.
  error(annotation: 'ErrorLog'),

  /// `@FatalLog`.
  fatal(annotation: 'FatalLog');

  /// The name of the annotation, such as `InfoLog`.
  final String annotation;

  const LogMessageLevel({required this.annotation});

  /// Whether a message of this severity may take an error and its stack
  /// trace, as the methods of the writer of the same name do.
  bool get isTakingError => index >= LogMessageLevel.warning.index;

  /// The method of `LogGroupWriter` that writes a message of this severity,
  /// such as `writeInfo` for `@InfoLog`.
  String get writeMethod => 'write${annotation.substring(0, annotation.length - 'Log'.length)}';

  /// The methods of `LogGroupWriter`, which the class generated for a group
  /// extends, so that no message can take their names.
  static List<String> get writeMethods => <String>[for (final level in values) level.writeMethod];

  /// The level of the annotation named [name], or null.
  static LogMessageLevel? ofAnnotation(String name) {
    for (final level in values) {
      if (level.annotation == name) return level;
    }
    return null;
  }

  /// The annotations of the levels, as a message names them:
  /// `@TraceLog, @DebugLog, ... or @FatalLog`.
  static String get annotations {
    final names = <String>[for (final level in values) '@${level.annotation}'];
    return '${names.take(names.length - 1).join(', ')} or ${names.last}';
  }
}

/// What a parameter of a message is for.
enum LogParameterRole {
  /// A value kept in the data of the entry.
  data,

  /// The error of the entry, `Object? error`.
  error,

  /// The stack trace of the error, `StackTrace? stackTrace`.
  stackTrace,
}

/// How the text of a message shows a value of its data.
enum LogValueShape {
  /// By its `toString()`.
  plain,

  /// By its name, as an enum.
  enumValue,

  /// Its values by their `toString()`, joined by commas.
  list,

  /// Its values by their names, joined by commas.
  enumList,

  /// Its values, which may be null, by their names, joined by commas.
  nullableEnumList,
}

/// A named parameter of a message.
final class LogParameterSpec {
  /// The name of the parameter, and its key in the data.
  final String name;

  /// What the parameter is for.
  final LogParameterRole role;

  /// How the text shows it.
  final LogValueShape shape;

  /// Whether its type allows null.
  final bool isNullable;

  /// Whether it is `required`.
  final bool isRequired;

  /// The code of its default value, or null.
  final String? defaultCode;

  /// The parameter [name] of a message, for [role].
  const LogParameterSpec({
    required this.name,
    required this.role,
    required this.shape,
    required this.isNullable,
    required this.isRequired,
    required this.defaultCode,
  });
}

/// A method of a group: its severity, its text and its parameters.
final class LogMessageSpec {
  /// The name of the method.
  final String name;

  /// The severity of its entries.
  final LogMessageLevel level;

  /// The text, with its `{name}` placeholders.
  final String template;

  /// Its parameters, in their order.
  final List<LogParameterSpec> parameters;

  /// The method [name], of [level], that writes [template].
  const LogMessageSpec({required this.name, required this.level, required this.template, required this.parameters});

  /// The parameter of [role], or null.
  LogParameterSpec? parameterOf(LogParameterRole role) {
    for (final parameter in parameters) {
      if (parameter.role == role) return parameter;
    }
    return null;
  }
}

/// A class annotated with `@LogMessages`.
final class LogGroupSpec {
  /// The name of the class.
  final String className;

  /// The tag of its entries.
  final String tag;

  /// The getter of the group on the writer.
  final String getter;

  /// Its methods.
  final List<LogMessageSpec> messages;

  /// The group [className], of [tag], reached by [getter].
  const LogGroupSpec({required this.className, required this.tag, required this.getter, required this.messages});
}

/// A placeholder of a text: `{` and a name of Dart, then `}`.
final RegExp logPlaceholder = RegExp(r'\{([A-Za-z_][A-Za-z0-9_]*)\}');
