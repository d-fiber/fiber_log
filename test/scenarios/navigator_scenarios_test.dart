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

import 'dart:async';

import 'package:fiber_log/fiber_log.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/scenario_log.dart';

void main() {
  testWidgets('push and pop give the route on top', (tester) async {
    // Arrange
    await startLog();
    addTearDown(Logan.dispose);
    final navigator = await _pumpApp(tester);

    // Act
    navigator.currentState!.pushNamed('/cart');
    await tester.pumpAndSettle();
    final onCart = _routeNow();
    navigator.currentState!.pop();
    await tester.pumpAndSettle();

    // Assert
    expect(onCart, '/cart');
    expect(_routeNow(), '/');
    expect(currentMessages(), containsAllInOrder(['Opened /.', 'Opened /cart.', 'Closed /cart.']));
  });

  testWidgets('pushReplacement gives the new route', (tester) async {
    // Arrange
    await startLog();
    addTearDown(Logan.dispose);
    final navigator = await _pumpApp(tester);

    // Act
    navigator.currentState!.pushReplacementNamed('/cart');
    await tester.pumpAndSettle();

    // Assert
    expect(_routeNow(), '/cart');
    expect(currentMessages(), contains('Replaced / with /cart.'));
  });

  testWidgets('pushAndRemoveUntil gives the new route, not a removed one', (tester) async {
    // Arrange
    await startLog();
    addTearDown(Logan.dispose);
    final navigator = await _pumpApp(tester);
    navigator.currentState!.pushNamed('/cart');
    await tester.pumpAndSettle();
    navigator.currentState!.pushNamed('/pay');
    await tester.pumpAndSettle();

    // Act
    navigator.currentState!.pushNamedAndRemoveUntil('/done', (route) => false);
    await tester.pumpAndSettle();

    // Assert
    expect(_routeNow(), '/done');
    expect(currentMessages(), containsAll(['Removed /pay.', 'Removed /cart.']));
  });

  testWidgets('removing a route under the top keeps the route on top', (tester) async {
    // Arrange
    await startLog();
    addTearDown(Logan.dispose);
    final navigator = await _pumpApp(tester);
    navigator.currentState!.pushNamed('/cart');
    await tester.pumpAndSettle();
    navigator.currentState!.pushNamed('/pay');
    await tester.pumpAndSettle();
    final cart = _routeNamed(tester: tester, name: '/cart');

    // Act
    navigator.currentState!.removeRoute(cart);
    await tester.pumpAndSettle();

    // Assert
    expect(_routeNow(), '/pay');
    expect(currentMessages(), contains('Removed /cart.'));
  });

  testWidgets('replacing a route under the top keeps the route on top', (tester) async {
    // Arrange
    await startLog();
    addTearDown(Logan.dispose);
    final navigator = await _pumpApp(tester);
    navigator.currentState!.pushNamed('/cart');
    await tester.pumpAndSettle();
    navigator.currentState!.pushNamed('/pay');
    await tester.pumpAndSettle();
    final cart = _routeNamed(tester: tester, name: '/cart');

    // Act
    navigator.currentState!.replace(oldRoute: cart, newRoute: _page('/wishlist'));
    await tester.pumpAndSettle();

    // Assert
    expect(_routeNow(), '/pay');
    expect(currentMessages(), contains('Replaced /cart with /wishlist.'));
  });

  testWidgets('a dialog is the route on top until it closes', (tester) async {
    // Arrange
    await startLog();
    addTearDown(Logan.dispose);
    final navigator = await _pumpApp(tester);

    // Act
    unawaited(showDialog<void>(context: navigator.currentContext!, builder: (context) => const Text('Sure?')));
    await tester.pumpAndSettle();
    final onDialog = _routeNow();
    navigator.currentState!.pop();
    await tester.pumpAndSettle();

    // Assert
    expect(onDialog, startsWith('DialogRoute'));
    expect(_routeNow(), '/');
  });

  testWidgets('a route without a name is named by its type', (tester) async {
    // Arrange
    await startLog();
    addTearDown(Logan.dispose);
    final navigator = await _pumpApp(tester);

    // Act
    navigator.currentState!.push(MaterialPageRoute<void>(builder: (context) => const Text('Unnamed')));
    await tester.pumpAndSettle();

    // Assert
    expect(_routeNow(), 'MaterialPageRoute<void>');
  });

  testWidgets('a nested navigator with its own observer gives its own route, '
      'and the outer one takes over when it closes', (tester) async {
    // Arrange
    await startLog();
    addTearDown(Logan.dispose);
    final outer = await _pumpApp(tester);
    final inner = GlobalKey<NavigatorState>();
    outer.currentState!.push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: '/shop'),
        builder: (context) => Navigator(
          key: inner,
          observers: [LogNavigatorObserver()],
          onGenerateRoute: (settings) => _page('/shop/home'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Act
    inner.currentState!.push(_page('/shop/item'));
    await tester.pumpAndSettle();
    final inShop = _routeNow();
    outer.currentState!.pop();
    await tester.pumpAndSettle();

    // Assert
    expect(inShop, '/shop/item');
    expect(_routeNow(), '/');
  });

  testWidgets('an observer used while Logan is not initialized throws '
      'nothing', (tester) async {
    // Arrange
    final navigator = GlobalKey<NavigatorState>();

    // Act
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigator,
        navigatorObservers: [LogNavigatorObserver()],
        onGenerateRoute: (settings) => _page(settings.name!),
      ),
    );
    navigator.currentState!.pushNamed('/cart');
    await tester.pumpAndSettle();

    // Assert
    expect(tester.takeException(), isNull);
    await startLog();
    addTearDown(Logan.dispose);
    expect(currentMessages(), ['Opened /.', 'Opened /cart.']);
  });
}

Future<GlobalKey<NavigatorState>> _pumpApp(WidgetTester tester) async {
  final navigator = GlobalKey<NavigatorState>();
  await tester.pumpWidget(
    MaterialApp(
      navigatorKey: navigator,
      navigatorObservers: [LogNavigatorObserver()],
      onGenerateRoute: (settings) => _page(settings.name!),
    ),
  );
  return navigator;
}

MaterialPageRoute<void> _page(String name) => MaterialPageRoute<void>(
  settings: RouteSettings(name: name),
  builder: (context) => Text(name),
);

Route<Object?> _routeNamed({required WidgetTester tester, required String name}) =>
    ModalRoute.of(tester.element(find.text(name, skipOffstage: false)))!;

String? _routeNow() {
  Logan.info(message: 'Probe.');
  return currentEntries().last.context.route;
}
