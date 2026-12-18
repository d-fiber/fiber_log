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

import 'package:build/build.dart';
import 'package:fiber_log/src/builder/log_library_writer.dart';
import 'package:fiber_log/src/builder/read/log_group_names.dart';
import 'package:glob/glob.dart';

/// An `@Log(` annotation, prefixed or not, which a file of groups holds and
/// an `@InfoLog(` does not match.
final RegExp _groupAnnotation = RegExp(r'@(?:\w+\.)?Log\(');

/// Writes the part of each file of `lib/` and `test/` that holds a
/// `@Log` group under `gen/log/`, in the tree of the file below
/// `src/features/`, or else below `src/` (see [logPartPath]):
/// `lib/src/tasks/task_logs.dart` gets `lib/gen/log/tasks/task_logs.g.dart`,
/// so that all the generated code of a package lives in `lib/gen/`, apart
/// from the code written by hand.
///
/// A file matches several of its build extensions, the first of which
/// gives its part, so it declares a few outputs it never writes. Two files
/// whose parts would have the same path, such as
/// `lib/src/features/tasks/tasks.dart` and `lib/src/tasks/tasks.dart`, stop
/// the build before it starts: build_runner refuses two inputs that declare
/// one output.
final class LogBuilder implements Builder {
  /// The builder of the log messages of a package.
  const LogBuilder();

  @override
  Map<String, List<String>> get buildExtensions => const <String, List<String>>{
    '^lib/src/features/{{}}.dart': <String>['lib/$logPartsFolder/{{}}.g.dart'],
    '^lib/src/{{}}.dart': <String>['lib/$logPartsFolder/{{}}.g.dart'],
    '^lib/{{}}.dart': <String>['lib/$logPartsFolder/{{}}.g.dart'],
    '^test/src/features/{{}}.dart': <String>['test/$logPartsFolder/{{}}.g.dart'],
    '^test/src/{{}}.dart': <String>['test/$logPartsFolder/{{}}.g.dart'],
    '^test/{{}}.dart': <String>['test/$logPartsFolder/{{}}.g.dart'],
  };

  @override
  Future<void> build(BuildStep buildStep) async {
    final input = buildStep.inputId;
    if (input.path.endsWith('.g.dart')) return;
    final source = await buildStep.readAsString(input);
    if (!_groupAnnotation.hasMatch(source) || !await buildStep.resolver.isLibrary(input)) {
      return;
    }
    final library = await buildStep.resolver.libraryFor(input);
    final part = logPartOf(library: library, path: input.path, others: await _othersOf(buildStep));
    final partPath = logPartPath(input.path);
    if (part == null || partPath == null) return;
    await buildStep.writeAsString(AssetId(input.package, partPath), part);
  }

  /// The groups of the other files of the folder of the input, `lib/` or
  /// `test/`.
  static Future<List<LogGroupDeclaration>> _othersOf(BuildStep buildStep) async {
    final input = buildStep.inputId;
    final folder = input.pathSegments.first;
    final others = <LogGroupDeclaration>[];
    await for (final asset in buildStep.findAssets(Glob('$folder/**.dart'))) {
      if (asset == input || asset.path.endsWith('.g.dart')) continue;
      final source = await buildStep.readAsString(asset);
      if (!_groupAnnotation.hasMatch(source)) continue;
      others.addAll(LogGroupDeclaration.readAll(source: source, path: asset.path));
    }
    return others;
  }
}
