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

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';

/// The members a writer already has, which no group may be named after.
const List<String> logWriterMembers = <String>[
  'trace',
  'debug',
  'info',
  'warning',
  'error',
  'fatal',
  'tag',
  'hashCode',
  'runtimeType',
  'toString',
  'noSuchMethod',
];

const List<String> _reservedWords = <String>[
  'assert',
  'break',
  'case',
  'catch',
  'class',
  'const',
  'continue',
  'default',
  'do',
  'else',
  'enum',
  'extends',
  'false',
  'final',
  'finally',
  'for',
  'if',
  'in',
  'is',
  'new',
  'null',
  'rethrow',
  'return',
  'super',
  'switch',
  'this',
  'throw',
  'true',
  'try',
  'var',
  'void',
  'while',
  'with',
];

/// Whether [name] can name a getter: a name of Dart that is not reserved.
bool isGetterName(String name) =>
    RegExp(r'^[A-Za-z_$][A-Za-z0-9_$]*$').hasMatch(name) && !_reservedWords.contains(name);

/// [tag] in lowerCamelCase, the getter of a group: `tasks` gives `tasks`,
/// `task_sync` gives `taskSync`. The `name` of a group, when it has one,
/// gives its getter the same way.
String getterOfTag(String tag) {
  final words = tag.split(RegExp('[^A-Za-z0-9]+')).where((word) => word.isNotEmpty).toList();
  if (words.isEmpty) return '';
  final first = words.first;
  return <String>[
    first[0].toLowerCase() + first.substring(1),
    for (final word in words.skip(1)) word[0].toUpperCase() + word.substring(1),
  ].join();
}

/// The tags and the names `@Log` accepts: lowercase letters and digits, in
/// words joined by one underscore, starting with a letter.
final RegExp logNameFormat = RegExp(r'^[a-z][a-z0-9]*(?:_[a-z0-9]+)*$');

/// Whether [text] is a tag or a name `@Log` accepts: `task_sync` is one,
/// `taskSync` and `task-sync` are not.
bool isLogName(String text) => logNameFormat.hasMatch(text);

/// [text] in snake_case, as `@Log` wants it: `taskSync`, `TaskSync` and
/// `task-sync` give `task_sync`.
String snakeCaseOf(String text) => text
    .replaceAllMapped(RegExp('([a-z0-9])([A-Z])'), (match) => '${match[1]}_${match[2]}')
    .split(RegExp('[^A-Za-z0-9]+'))
    .where((word) => word.isNotEmpty)
    .map((word) => word.toLowerCase())
    .join('_');

/// A group declared in another file of the package, read from its source,
/// to refuse two groups with one getter or one tag.
final class LogGroupDeclaration {
  /// The name of the class.
  final String className;

  /// The tag of the group.
  final String tag;

  /// The getter of the group.
  final String getter;

  /// The file, relative to the root of the package.
  final String path;

  /// The group [className] of [path], written with [tag] and reached by
  /// [getter].
  const LogGroupDeclaration({required this.className, required this.tag, required this.getter, required this.path});

  /// The groups of [source], the file [path], whose tag and name are
  /// literals. A file that does not parse gives what it can.
  static List<LogGroupDeclaration> readAll({required String source, required String path}) {
    final unit = parseString(content: source, throwIfDiagnostics: false).unit;
    return <LogGroupDeclaration>[
      for (final declaration in unit.declarations)
        if (declaration is ClassDeclaration)
          for (final annotation in declaration.metadata)
            if (_isLog(annotation))
              ?_declarationOf(className: declaration.namePart.typeName.lexeme, annotation: annotation, path: path),
    ];
  }

  static bool _isLog(Annotation annotation) => switch (annotation.name) {
    PrefixedIdentifier(:final identifier) => identifier.name == 'Log',
    final Identifier name => name.name == 'Log',
  };

  static LogGroupDeclaration? _declarationOf({
    required String className,
    required Annotation annotation,
    required String path,
  }) {
    String? tag;
    String? name;
    var isNamed = false;
    for (final argument in <Argument>[...?annotation.arguments?.arguments]) {
      if (argument is! NamedArgument) continue;
      final expression = argument.argumentExpression;
      final value = expression is StringLiteral ? expression.stringValue : null;
      switch (argument.name.lexeme) {
        case 'tag':
          tag = value;
        case 'name':
          name = value;
          isNamed = true;
      }
    }
    if (tag == null || (isNamed && name == null)) return null;
    return LogGroupDeclaration(className: className, tag: tag, getter: getterOfTag(name ?? tag), path: path);
  }
}
