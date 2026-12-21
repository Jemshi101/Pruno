import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pruno/src/application/legacy/providers.dart';

class ActivityScreen extends ConsumerWidget {
  const ActivityScreen({super.key});

  String _time(DateTime t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}:${t.second.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entries = ref.watch(activityLogProvider);
    final text = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(child: Text('Activity', style: text.headlineSmall)),
            OutlinedButton.icon(
              onPressed: () async {
                final f = await ref.read(activityLogProvider.notifier).logFile();
                if (!await f.exists()) await f.create(recursive: true);
                await ref.read(platformServiceProvider).reveal(f.path);
              },
              icon: const Icon(Icons.description_outlined),
              label: const Text('Open log file'),
            ),
          ]),
          const SizedBox(height: 4),
          Text('Every scan and cleanup is recorded here and in the log file.', style: text.bodyMedium),
          const SizedBox(height: 16),
          Expanded(
            child: entries.isEmpty
                ? const Center(child: Text('No activity yet.'))
                : ListView.builder(
                    itemCount: entries.length,
                    itemBuilder: (_, i) {
                      final e = entries[entries.length - 1 - i];
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(
                              width: 72,
                              child: Text(_time(e.time),
                                  style: text.bodySmall?.copyWith(fontFamily: 'monospace')),
                            ),
                            Expanded(child: SelectableText(e.message, style: text.bodySmall)),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
