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

import 'package:fiber_log/src/context_providers/log_context_data.dart';
import 'package:fiber_log/src/context_providers/log_data_key.dart';

/// Adds what another part of the app knows to the `data` of each error
/// and fatal entry, read at the moment the entry is written, such as the
/// last screens and taps the user made before the error.
///
/// An app adds a provider to `Logan.contextProviders` and removes it when
/// it no longer applies. Logan stays free of the package that knows the
/// context: the code that holds both writes the provider.
///
/// ```dart
/// final class CartContext implements LogContextProvider {
///   @override
///   LogDataKey get key => const LogDataKey('cart');
///
///   @override
///   LogContextData describe() => LogContextData({'items': cart.length});
/// }
///
/// Logan.contextProviders.add(CartContext());
/// ```
///
/// What it gives is written as the rest of the `data`: it must not hold a
/// password, a token, or a personal detail.
abstract interface class LogContextProvider {
  /// The name under which what [describe] gives is added to the `data` of
  /// the entry. The data the app gave under the same name is kept instead.
  LogDataKey get key;

  /// What it knows now, or `null` to add nothing.
  ///
  /// It runs on each error and fatal entry, so it stays cheap. When it
  /// throws, or gives a [LogContextData] that cannot be written, the entry
  /// is written without it. An entry it writes itself,
  /// through `Logan.error` for example, gets no context, so that it cannot
  /// loop.
  LogContextData? describe();
}
