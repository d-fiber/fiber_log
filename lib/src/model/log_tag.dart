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

/// What part of the app wrote an entry: `payment`, `sync`.
///
/// An app declares its own tags once, so that a typo cannot split the
/// entries of one part:
///
/// ```dart
/// abstract final class AppTags {
///   static const LogTag payment = LogTag('payment');
/// }
///
/// Logan.info(message: 'Cart paid.', tag: AppTags.payment);
/// ```
extension type const LogTag(String name) implements Object {
  /// An error nothing caught, from Flutter or from the rest of the app.
  static const LogTag uncaught = LogTag('uncaught');

  /// A change of state of the app: in the foreground, in the background.
  static const LogTag lifecycle = LogTag('lifecycle');

  /// A change of screen, seen by a `LogNavigatorObserver`.
  static const LogTag route = LogTag('route');

  /// A change of network.
  static const LogTag network = LogTag('network');

  /// A change of charger, of power saving, or a drop of the battery.
  static const LogTag battery = LogTag('battery');

  /// A request of the system to free memory.
  static const LogTag memory = LogTag('memory');

  /// A change of the heat of the phone.
  static const LogTag thermal = LogTag('thermal');

  /// A change of the language of the device.
  static const LogTag locale = LogTag('locale');
}
