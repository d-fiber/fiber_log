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

import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/scope.dart';
import 'package:fiber_log/src/builder/read/log_group_names.dart';
import 'package:fiber_log/src/builder/read/log_group_reader.dart';
import 'package:fiber_log/src/builder/spec/log_group_spec.dart';
import 'package:fiber_log/src/builder/write/log_part_writer.dart';
import 'package:path/path.dart' as p;
import 'package:source_gen/source_gen.dart';

/// The folder, under `lib/` and under `test/`, that holds the parts the
/// builder writes, in the same tree as the files they belong to.
const String logPartsFolder = 'gen/log';

/// The path of the part of the file [path], both relative to the root of
/// the package, in the tree of the file below `src/features/`, or else
/// below `src/`: `lib/src/features/tasks/tasks_provider.dart` gives
/// `lib/gen/log/tasks/tasks_provider.g.dart`, `lib/src/tasks/task_logs.dart`
/// gives `lib/gen/log/tasks/task_logs.g.dart`, and `lib/task_logs.dart`
/// gives `lib/gen/log/task_logs.g.dart`. Null when [path] is neither in
/// `lib/` nor in `test/`.
String? logPartPath(String path) {
  final parts = p.posix.split(path);
  if (parts.length < 2 || !(parts.first == 'lib' || parts.first == 'test')) {
    return null;
  }
  final folders = parts.sublist(1, parts.length - 1);
  final isSrc = folders.isNotEmpty && folders.first == 'src';
  final isFeatures = isSrc && folders.length > 1 && folders[1] == 'features';
  return p.posix.joinAll(<String>[
    parts.first,
    ...p.posix.split(logPartsFolder),
    ...folders.skip(isFeatures ? 2 : (isSrc ? 1 : 0)),
    '${p.posix.basenameWithoutExtension(parts.last)}.g.dart',
  ]);
}

/// The part of [library], the file [path] relative to the root of its
/// package, written at [logPartPath], or null when it holds no
/// `@LogMessages` group. [others] are the groups of the other files of the
/// package, which no group of [library] may share a getter or a tag with.
///
/// It throws an [InvalidGenerationSourceError] when a group cannot be
/// written, or when the library does not declare the part where the
/// builder writes it.
String? logPartOf({
  required LibraryElement library,
  required String path,
  List<LogGroupDeclaration> others = const <LogGroupDeclaration>[],
}) {
  final fileName = p.posix.basename(path);
  final partPath = logPartPath(path);
  if (partPath == null) return null;
  final partUri = p.posix.relative(partPath, from: p.posix.dirname(path));
  final partOf = p.posix.relative(path, from: p.posix.dirname(partPath));
  final groups = <LogGroupSpec>[];
  final declared = <LogGroupDeclaration>[...others];
  String? prefix;
  for (final element in <InterfaceElement>[
    ...library.classes,
    ...library.enums,
    ...library.mixins,
    ...library.extensionTypes,
  ]) {
    final annotation = logGroupAnnotationOf(element);
    if (annotation == null) continue;
    prefix ??= _writerPrefix(library: library, element: element);
    _checkPart(library: library, element: element, fileName: fileName, partUri: partUri);
    final group = readLogGroup(element: element, annotation: annotation);
    _checkUnique(group: group, declared: declared, element: element);
    declared.add(LogGroupDeclaration(className: group.className, tag: group.tag, getter: group.getter, path: path));
    groups.add(group);
  }
  return groups.isEmpty ? null : writeLogPart(fileName: fileName, partOf: partOf, prefix: prefix!, groups: groups);
}

/// The prefix the library names `LogGroups` and `LogGroupWriter` with, such
/// as `log.`, or empty, or a refusal when it does not see them.
String _writerPrefix({required LibraryElement library, required Element element}) {
  final fragment = library.firstFragment;
  if (_seesWriter(fragment.scope)) return '';
  for (final prefix in fragment.prefixes) {
    if (_seesWriter(prefix.scope)) return '${prefix.name}.';
  }
  throw InvalidGenerationSourceError(
    '${p.posix.basename(library.uri.path)} does not see LogGroups and '
    'LogGroupWriter, which its part needs: import '
    'package:fiber_log/write.dart, or the library that exports them, '
    'without show or hide.',
    element: element,
  );
}

bool _seesWriter(Scope scope) =>
    _isOfLog(element: scope.lookup('LogGroups').getter, name: 'LogGroups') &&
    _isOfLog(element: scope.lookup('LogGroupWriter').getter, name: 'LogGroupWriter');

bool _isOfLog({required Element? element, required String name}) =>
    element != null && element.name == name && '${element.library?.uri}'.startsWith('package:fiber_log/');

void _checkUnique({
  required LogGroupSpec group,
  required List<LogGroupDeclaration> declared,
  required Element element,
}) {
  for (final other in declared) {
    if (other.getter == group.getter) {
      throw InvalidGenerationSourceError(
        '${group.className} and ${other.className} (${other.path}) are both '
        'log.${group.getter}: give one of them another name in its '
        '@LogMessages.',
        element: element,
      );
    }
    if (other.tag == group.tag) {
      throw InvalidGenerationSourceError(
        '${group.className} and ${other.className} (${other.path}) both '
        "write the tag '${group.tag}': keep the messages of one tag in one "
        'group.',
        element: element,
      );
    }
  }
}

/// Refuses [library], the file [fileName] that holds the group [element],
/// when it does not declare its part at [partUri], with the line to write.
void _checkPart({
  required LibraryElement library,
  required InterfaceElement element,
  required String fileName,
  required String partUri,
}) {
  final expected = library.uri.resolve(partUri);
  final declared = <String>[
    for (final part in library.firstFragment.partIncludes)
      if (part.uri case DirectiveUriWithRelativeUriString(:final relativeUriString)) relativeUriString,
  ];
  if (declared.any((uri) => library.uri.resolve(uri) == expected)) return;
  final misplaced = declared.where((uri) => uri.contains('$logPartsFolder/')).firstOrNull;
  if (misplaced != null) {
    throw InvalidGenerationSourceError(
      "$fileName declares part '$misplaced', where the builder does not "
      "write the code of its log messages: replace it with part '$partUri';.",
      element: element,
    );
  }
  throw InvalidGenerationSourceError(
    '$fileName holds the @LogMessages group ${element.name}: add part '
    "'$partUri'; below its imports.",
    element: element,
  );
}
