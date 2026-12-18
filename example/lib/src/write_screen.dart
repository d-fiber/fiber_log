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

import 'package:fiber_log/fiber_log.dart';
import 'package:log_example/src/logs_screen.dart';
import 'package:material_ui/material_ui.dart';

final class WriteScreen extends StatelessWidget {
  static const String route = '/';

  static const LogTag tag = LogTag('example');

  const WriteScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Write entries')),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        OutlinedButton(
          onPressed: () => Logan.trace(message: 'Trace pressed.', tag: tag, data: {'step': 1}),
          child: const Text('trace'),
        ),
        OutlinedButton(
          onPressed: () => Logan.debug(message: 'Debug pressed.', tag: tag, data: {'cache': 'hit'}),
          child: const Text('debug'),
        ),
        OutlinedButton(
          onPressed: () => Logan.info(message: 'Info pressed.', tag: tag, data: {'items': 3}),
          child: const Text('info'),
        ),
        OutlinedButton(
          onPressed: () => Logan.warning(message: 'Warning pressed.', tag: tag, data: {'retry': 2}),
          child: const Text('warning'),
        ),
        const OutlinedButton(onPressed: _writeError, child: Text('error')),
        OutlinedButton(
          onPressed: () => Logan.fatal(message: 'Fatal pressed.', tag: tag, data: {'last': true}),
          child: const Text('fatal'),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: () => Navigator.of(context).pushNamed(LogsScreen.route),
          child: const Text('Read the logs'),
        ),
      ],
    ),
  );

  static void _writeError() {
    const input = 'abc';
    try {
      int.parse(input);
    } on FormatException catch (error, stackTrace) {
      Logan.error(
        message: 'The input is not a number.',
        error: error,
        stackTrace: stackTrace,
        tag: tag,
        data: {'input': input},
      );
    }
  }
}
