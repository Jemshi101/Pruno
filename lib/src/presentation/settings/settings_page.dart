import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pruno/src/application/legacy/providers.dart';
import 'package:pruno/src/application/legacy/relocate_providers.dart';
import 'package:pruno/src/data/automation/auto_tasks.dart';
import 'package:pruno/src/data/cleanup/rule_loader.dart';
import 'package:pruno/src/data/settings/settings_store.dart';
import 'package:pruno/src/utils/extensions.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  AutomationSettings? _draft;
  bool _saving = false;
  bool _running = false;

  @override
  Widget build(BuildContext context) {
    final saved = ref.watch(automationProvider);
    final elevated = ref.watch(elevatedProvider).value ?? false;
    final text = Theme.of(context).textTheme;
    final s = _draft ?? saved.value;
    if (s == null) return const Center(child: CircularProgressIndicator());
    void edit(AutomationSettings v) => setState(() => _draft = v);
    final dirty = _draft != null;

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text('Settings', style: text.headlineSmall),
        const SizedBox(height: 24),
        Text('Scheduled cleanup', style: text.titleLarge),
        const SizedBox(height: 4),
        Text(
          'Runs in the background without opening a window. It only cleans temp files, crash dumps, '
          'browser caches and similar items that are always safe, never project folders, the Recycle Bin '
          'or system commands.',
          style: text.bodySmall,
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Clean automatically'),
          value: s.autoClean,
          onChanged: (v) => edit(s.copyWith(autoClean: v)),
        ),
        if (s.autoClean) ...[
          Row(children: [
            const Text('Every'),
            const SizedBox(width: 12),
            SegmentedButton<CleanFrequency>(
              segments: const [
                ButtonSegment(value: CleanFrequency.daily, label: Text('Day')),
                ButtonSegment(value: CleanFrequency.weekly, label: Text('Sunday')),
              ],
              selected: {s.frequency},
              onSelectionChanged: (v) => edit(s.copyWith(frequency: v.first)),
            ),
            const SizedBox(width: 16),
            const Text('at'),
            const SizedBox(width: 12),
            DropdownButton<int>(
              value: s.hour,
              items: [
                for (var h = 0; h < 24; h++)
                  DropdownMenuItem(value: h, child: Text('${h.toString().padLeft(2, '0')}:00')),
              ],
              onChanged: (v) => edit(s.copyWith(hour: v)),
            ),
          ]),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Also clean package caches'),
            subtitle: const Text('npm, Yarn and pip caches, and Gradle/Maven files unused for months. '
                'They download again when needed.'),
            value: s.includeDevCaches,
            onChanged: (v) => edit(s.copyWith(includeDevCaches: v)),
          ),
          if (!elevated)
            Text(
              'Tip: open Pruno as administrator before saving so the schedule can also clean '
              'Windows temp files and update downloads.',
              style: text.bodySmall,
            ),
        ],
        const SizedBox(height: 24),
        Text('Low disk space alert', style: text.titleLarge),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Notify me when the system drive is low on space'),
          subtitle: const Text('Checked every hour; at most one alert every 12 hours.'),
          value: s.lowSpaceAlert,
          onChanged: (v) => edit(s.copyWith(lowSpaceAlert: v)),
        ),
        if (s.lowSpaceAlert)
          Row(children: [
            const Text('Below'),
            Expanded(
              child: Slider(
                value: s.thresholdGb.toDouble(),
                min: 5,
                max: 100,
                divisions: 19,
                label: '${s.thresholdGb} GB',
                onChanged: (v) => edit(s.copyWith(thresholdGb: v.round())),
              ),
            ),
            SizedBox(width: 60, child: Text('${s.thresholdGb} GB')),
          ]),
        const SizedBox(height: 24),
        Text('Rarely used folders', style: text.titleLarge),
        Row(children: [
          const Expanded(child: Text('A folder counts as rarely used after')),
          DropdownButton<int>(
            value: s.coldDays,
            items: [
              for (final d in const [30, 60, 90, 180, 365]) DropdownMenuItem(value: d, child: Text('$d days')),
            ],
            onChanged: (v) => edit(s.copyWith(coldDays: v)),
          ),
        ]),
        const SizedBox(height: 24),
        const _ExclusionsSection(),
        const SizedBox(height: 24),
        Row(children: [
          FilledButton(
            onPressed: !dirty || _saving ? null : () => _save(s),
            child: Text(_saving ? 'Saving…' : 'Save'),
          ),
          const SizedBox(width: 12),
          if (dirty) TextButton(onPressed: () => setState(() => _draft = null), child: const Text('Discard')),
          const Spacer(),
          OutlinedButton.icon(
            onPressed: _running ? null : _runNow,
            icon: const Icon(Icons.play_arrow),
            label: Text(_running ? 'Running…' : 'Run scheduled cleanup now'),
          ),
        ]),
      ],
    );
  }

  Future<void> _save(AutomationSettings s) async {
    setState(() => _saving = true);
    final error = await ref.read(automationProvider.notifier).save(s);
    if (!mounted) return;
    setState(() {
      _saving = false;
      _draft = null;
    });
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(error == null ? 'Saved' : 'Saved, but scheduling failed: $error'),
    ));
  }

  /// Runs exactly what the scheduled task runs, inside the app.
  Future<void> _runNow() async {
    setState(() => _running = true);
    try {
      final platform = ref.read(platformServiceProvider);
      final rules = parseRules(await rootBundle.loadString(platform.rulesAsset));
      final report = await AutoTasks(
        platform: platform,
        store: ref.read(settingsStoreProvider),
        log: ref.read(activityLogProvider.notifier).add,
      ).runAutoClean(rules);
      ref.invalidate(drivesProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Scheduled cleanup freed ${formatBytes(report.freedBytes)}')),
        );
      }
    } finally {
      if (mounted) setState(() => _running = false);
    }
  }
}

class _ExclusionsSection extends ConsumerWidget {
  const _ExclusionsSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(exclusionsProvider).value ?? const [];
    final text = Theme.of(context).textTheme;
    final notifier = ref.read(exclusionsProvider.notifier);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(child: Text('Exclusions', style: text.titleLarge)),
        TextButton.icon(
          onPressed: () async {
            final dir = await getDirectoryPath();
            if (dir != null) await notifier.add(dir);
          },
          icon: const Icon(Icons.add),
          label: const Text('Add folder'),
        ),
      ]),
      Text(
        'Pruno never cleans, moves or offers to delete these folders or anything inside them. '
        'Changes apply immediately.',
        style: text.bodySmall,
      ),
      if (list.isEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text('No exclusions.', style: text.bodySmall),
        ),
      for (final path in list)
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.block),
          title: Text(path, overflow: TextOverflow.ellipsis),
          trailing: IconButton(
            tooltip: 'Remove',
            icon: const Icon(Icons.close),
            onPressed: () => notifier.remove(path),
          ),
        ),
    ]);
  }
}
