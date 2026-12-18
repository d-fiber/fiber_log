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
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

final class LogsScreen extends StatefulWidget {
  static const String route = '/logs';

  static const int shownEntries = 50;

  const LogsScreen({super.key});

  @override
  State<LogsScreen> createState() => _LogsScreenState();
}

final class _LogsScreenState extends State<LogsScreen> {
  late final Stream<List<LogEntry>> _entries = Logan.logs
      .where(LogQuery(runs: {Logan.run!.id}, limit: LogsScreen.shownEntries))
      .stream;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Latest entries'),
      actions: [
        IconButton(onPressed: () => _showJson(context), tooltip: 'Share', icon: const Icon(Icons.ios_share)),
        IconButton(onPressed: Logan.logs.clear, tooltip: 'Clear', icon: const Icon(Icons.delete_sweep)),
      ],
    ),
    body: StreamBuilder<List<LogEntry>>(
      stream: _entries,
      builder: (context, snapshot) {
        final entries = snapshot.data ?? const <LogEntry>[];
        return ListView(
          children: [
            ListTile(
              title: Text(
                '${Logan.logs.atLeast(LogSeverity.error).count.value} '
                'errors kept',
              ),
            ),
            for (final entry in entries)
              ListTile(
                title: Text(entry.message),
                subtitle: Text(
                  [entry.severity.name, ?entry.tag?.name, ?entry.context.route, ?entry.error?.type].join(' · '),
                ),
              ),
          ],
        );
      },
    ),
  );

  static Future<void> _showJson(BuildContext context) {
    final run = Logan.run!;
    final query = LogQuery(runs: {run.id, ?run.previousRunId});
    final json = Logan.logs.toJson(query);
    final messenger = ScaffoldMessenger.of(context);
    return showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${json.length} characters of JSON'),
        content: SingleChildScrollView(child: SelectableText(json)),
        actions: [
          if (!kIsWeb)
            TextButton(
              onPressed: () async {
                final path = await Logan.logs.writeFile(query);
                messenger.showSnackBar(SnackBar(content: Text(path)));
              },
              child: const Text('Save to a file'),
            ),
        ],
      ),
    );
  }
}
