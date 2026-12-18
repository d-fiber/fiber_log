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

import 'package:fiber_log/src/logan.dart';
import 'package:fiber_log/src/model/log_tag.dart';
import 'package:flutter/widgets.dart';

/// Writes each change of screen of a [Navigator] to the current run, and
/// gives each entry the screen it was written on.
///
/// A [Navigator] needs its own observer, so a nested navigator gets a new
/// one:
///
/// ```dart
/// MaterialApp(navigatorObservers: [LogNavigatorObserver()]);
/// Navigator(observers: [LogNavigatorObserver()]);
/// ```
///
/// A screen is named by its `RouteSettings.name`, or by the type of its
/// route when it has none.
final class LogNavigatorObserver extends NavigatorObserver {
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      Logan.changeRoute(route: _nameOf(route), message: 'Opened ${_nameOf(route)}.');

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      Logan.changeRoute(route: _nameOrNull(previousRoute), message: 'Closed ${_nameOf(route)}.');

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (previousRoute != null && previousRoute.isCurrent) {
      Logan.setRoute(_nameOf(previousRoute));
    }
    Logan.info(message: 'Removed ${_nameOf(route)}.', tag: LogTag.route);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    if (newRoute != null && newRoute.isCurrent) {
      Logan.setRoute(_nameOf(newRoute));
    }
    Logan.info(message: 'Replaced ${_nameOrNull(oldRoute)} with ${_nameOrNull(newRoute)}.', tag: LogTag.route);
  }

  @override
  void didChangeTop(Route<dynamic> topRoute, Route<dynamic>? previousTopRoute) => Logan.setRoute(_nameOf(topRoute));

  static String? _nameOrNull(Route<dynamic>? route) => route == null ? null : _nameOf(route);

  static String _nameOf(Route<dynamic> route) => route.settings.name ?? route.runtimeType.toString();
}
