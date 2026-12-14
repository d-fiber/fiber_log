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

import 'package:fiber_log/src/model/build_mode.dart';
import 'package:fiber_log/src/model/json_fields.dart';

/// The app a run belongs to: which build of it, compiled how.
final class LogApp {
  /// The name shown under the icon.
  final String? name;

  /// The id of the app in its store: `com.example.app`.
  final String? packageName;

  /// The version shown to the user: `1.4.0`.
  final String? version;

  /// The number of the build: `42`.
  final String? buildNumber;

  /// How the app was compiled.
  final BuildMode buildMode;

  /// An app whose name and version are not known yet, or that the platform
  /// could not describe.
  const LogApp({required this.buildMode, this.name, this.packageName, this.version, this.buildNumber});

  /// The app read back from [json], as written by [toJson].
  factory LogApp.fromJson(Map<String, Object?> json) {
    final fields = JsonFields(json);
    return LogApp(
      name: fields.string('name'),
      packageName: fields.string('packageName'),
      version: fields.string('version'),
      buildNumber: fields.string('buildNumber'),
      buildMode: BuildMode.values.named(fields.string('buildMode')) ?? BuildMode.release,
    );
  }

  /// The app as JSON, without the values that are not known.
  Map<String, Object?> toJson() => withoutNulls({
    'name': name,
    'packageName': packageName,
    'version': version,
    'buildNumber': buildNumber,
    'buildMode': buildMode.name,
  });
}
