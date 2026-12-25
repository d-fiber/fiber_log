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

import 'dart:ui';

import 'package:meta/meta.dart';

/// The view the runs and the contexts describe: the one of the app on a
/// phone, the first window of a desktop app.
@internal
extension FirstViewExtension on PlatformDispatcher {
  /// The view of the app on a phone, else the first window of a desktop
  /// app, `null` before the engine gave any.
  FlutterView? get firstView => implicitView ?? views.firstOrNull;

  /// The size of [firstView] in logical pixels, `null` without one or
  /// while the view has no pixel ratio yet: it changes with the rotation,
  /// a split screen or a resized window.
  Size? get firstViewSize {
    final view = firstView;
    if (view == null) return null;
    final ratio = view.devicePixelRatio;
    if (!(ratio > 0)) return null;
    final size = view.physicalSize / ratio;
    return size.isFinite ? size : null;
  }

  /// The pixel ratio of [firstView], `null` without one or while it is not
  /// a positive number.
  double? get firstViewPixelRatio => switch (firstView?.devicePixelRatio) {
    final ratio? when ratio > 0 && ratio.isFinite => ratio,
    _ => null,
  };
}
