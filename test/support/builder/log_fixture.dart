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

import 'dart:convert';
import 'dart:io';

import 'package:analyzer/dart/analysis/analysis_context.dart';
import 'package:analyzer/dart/analysis/analysis_context_collection.dart';
import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer/diagnostic/diagnostic.dart';
import 'package:fiber_log/src/builder/log_library_writer.dart';
import 'package:fiber_log/src/builder/read/log_group_names.dart';
import 'package:path/path.dart' as p;
import 'package:source_gen/source_gen.dart';

/// What the builder did with a file: the part it wrote, or the message of
/// its refusal, and the errors of the library once the part is written.
final class LogBuildOutcome {
  /// The `.g.dart` written, or null.
  final String? part;

  /// The message of the refusal of the builder, or null.
  final String? refusal;

  /// The errors and the warnings of the library and of its part.
  final List<String> problems;

  const LogBuildOutcome({required this.part, required this.refusal, required this.problems});

  @override
  String toString() => refusal ?? '${problems.join('\n')}\n$part';
}

/// A package `app` in a temporary folder, which depends on `fiber_log`,
/// to run the builder on a group written by a test.
final class LogFixture {
  /// The folder of the package.
  final String root;
  final AnalysisContext _context;
  var _files = 0;

  LogFixture._({required this.root, required this._context});

  /// A new package, to [dispose] after the tests.
  factory LogFixture.create() {
    final root = Directory.systemTemp.createTempSync('log_fixture').resolveSymbolicLinksSync();
    final config = File('.dart_tool/package_config.json').absolute;
    final json = jsonDecode(config.readAsStringSync()) as Map<String, Object?>;
    final packages = <Map<String, Object?>>[
      for (final package in json['packages']! as List<Object?>)
        <String, Object?>{
          ...package! as Map<String, Object?>,
          'rootUri': '${config.uri.resolve('${(package as Map<String, Object?>)['rootUri']}')}',
        },
      <String, Object?>{'name': 'app', 'rootUri': '../', 'packageUri': 'lib/'},
    ];
    File(p.join(root, '.dart_tool', 'package_config.json'))
      ..createSync(recursive: true)
      ..writeAsStringSync(jsonEncode(<String, Object?>{'configVersion': 2, 'packages': packages}));
    File(p.join(root, 'pubspec.yaml')).writeAsStringSync('name: app\n');
    final flutter = packages.firstWhere((package) => package['name'] == 'flutter');
    final sdk = p.join(p.fromUri(Uri.parse('${flutter['rootUri']}')), '..', '..', 'bin', 'cache', 'dart-sdk');
    final collection = AnalysisContextCollection(includedPaths: <String>[root], sdkPath: p.normalize(sdk));
    return LogFixture._(root: root, context: collection.contextFor(root));
  }

  /// Deletes the package.
  void dispose() => Directory(root).deleteSync(recursive: true);

  /// The `.g.dart` the builder writes for [body], below the import of
  /// `fiber_log` and the part, or the message of its refusal.
  Future<String> build(String body, {bool isPartWritten = true}) async {
    final outcome = await compile(body, isPartWritten: isPartWritten, isWritingPart: false);
    return outcome.part ?? outcome.refusal ?? 'no part';
  }

  /// Runs the builder on [body], below [logImport], [imports] and the part
  /// [part], or the part the builder expects when [part] is null, then
  /// writes the part and collects the errors of the library. [others] are
  /// the groups of the other files of the package. The library is
  /// `lib/<folder>/<name>.dart`, with a new name when [name] is null.
  Future<LogBuildOutcome> compile(
    String body, {
    String? name,
    String folder = 'src',
    bool isPartWritten = true,
    String? part,
    bool isWritingPart = true,
    String logImport = "import 'package:fiber_log/write.dart';",
    String imports = '',
    List<LogGroupDeclaration> others = const <LogGroupDeclaration>[],
  }) async {
    final library = name ?? 'logs${_files++}';
    final relativePath = p.posix.join('lib', folder, '$library.dart');
    final path = p.joinAll(<String>[root, ...p.posix.split(relativePath)]);
    final relativePartPath = logPartPath(relativePath)!;
    final partUri = part ?? p.posix.relative(relativePartPath, from: p.posix.dirname(relativePath));
    _write(
      path: path,
      source:
          '$logImport\n$imports\n'
          "${isPartWritten ? "part '$partUri';\n\n" : ''}$body\n",
    );
    await _context.applyPendingFileChanges();
    final result = await _context.currentSession.getResolvedLibrary(path);
    if (result is! ResolvedLibraryResult) {
      return LogBuildOutcome(part: null, refusal: '$result', problems: const []);
    }
    final String? written;
    try {
      written = logPartOf(library: result.element, path: relativePath, others: others);
    } on InvalidGenerationSourceError catch (error) {
      return LogBuildOutcome(part: null, refusal: error.message, problems: const []);
    }
    if (!isWritingPart || written == null) {
      return LogBuildOutcome(part: written, refusal: null, problems: const []);
    }
    final partPath = p.joinAll(<String>[root, ...p.posix.split(relativePartPath)]);
    _write(path: partPath, source: written);
    await _context.applyPendingFileChanges();
    final problems = <String>[
      for (final file in <String>[path, partPath])
        for (final diagnostic in await _diagnosticsOf(file))
          if (diagnostic.severity != Severity.info) '${p.basename(file)}: ${diagnostic.message}',
    ];
    return LogBuildOutcome(part: written, refusal: null, problems: problems);
  }

  void _write({required String path, required String source}) {
    File(path)
      ..createSync(recursive: true)
      ..writeAsStringSync(source);
    _context.changeFile(path);
  }

  Future<List<Diagnostic>> _diagnosticsOf(String path) async {
    final result = await _context.currentSession.getErrors(path);
    return result is ErrorsResult ? result.diagnostics : const <Diagnostic>[];
  }
}
