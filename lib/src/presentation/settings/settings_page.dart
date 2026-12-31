import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pruno/generated/l10n.dart';
import 'package:pruno/src/application/bloc/settings/settings_bloc.dart';
import 'package:pruno/src/application/bloc/settings/settings_event.dart';
import 'package:pruno/src/application/bloc/settings/settings_state.dart';
import 'package:pruno/src/core/app_constants.dart';
import 'package:pruno/src/data/settings/settings_store.dart';
import 'package:pruno/src/presentation/core/base_state.dart';
import 'package:pruno/src/presentation/core/theme/text_styles.dart';
import 'package:pruno/src/utils/platform_words.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsState();
}

class _SettingsState extends BaseState<SettingsPage> {
  static const _kColdDayChoices = [30, 60, 90, 180, 365];

  SettingsBloc get _bloc => context.read<SettingsBloc>();

  void _edit(AutomationSettings value) => _bloc.add(EditAutomation(value));

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SettingsBloc, SettingsState>(
      builder: (context, state) {
        final settings = state.current;
        if (settings == null) {
          return const Center(child: CircularProgressIndicator());
        }
        return ListView(
          padding: const EdgeInsets.all(Units.kXLPadding),
          children: [
            Text(
              S.of(context).titleSettings,
              style: TextStyles.headline(context),
            ),
            _getScheduledCleanup(context, state, settings),
            _getLowSpaceAlert(context, settings),
            _getColdFolders(context, settings),
            _getProjectFolders(context, state.projectFolders),
            _getExclusions(context, state.exclusions),
            _getActions(context, state),
          ],
        );
      },
    );
  }

  Widget _getScheduledCleanup(
    BuildContext context,
    SettingsState state,
    AutomationSettings s,
  ) {
    final l = S.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: Units.kXLPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l.titleScheduledCleanup, style: TextStyles.titleLarge(context)),
          Padding(
            padding: const EdgeInsets.only(top: Units.kXSPadding),
            child: Text(
              l.messageScheduledCleanup(PlatformWords.bin),
              style: TextStyles.bodySmall(context),
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l.labelCleanAutomatically),
            value: s.autoClean,
            onChanged: (v) => _edit(s.copyWith(autoClean: v)),
          ),
          if (s.autoClean) ..._getScheduleOptions(context, state, s),
        ],
      ),
    );
  }

  List<Widget> _getScheduleOptions(
    BuildContext context,
    SettingsState state,
    AutomationSettings s,
  ) {
    final l = S.of(context);
    return [
      _getSchedule(context, s),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(l.labelAlsoCleanPackageCaches),
        subtitle: Text(l.messagePackageCaches),
        value: s.includeDevCaches,
        onChanged: (v) => _edit(s.copyWith(includeDevCaches: v)),
      ),
      if (!state.isElevated)
        Text(l.messageAdminTip, style: TextStyles.bodySmall(context)),
    ];
  }

  Widget _getSchedule(BuildContext context, AutomationSettings s) {
    final l = S.of(context);
    return Row(
      children: [
        Text(l.labelEvery),
        Padding(
          padding: const EdgeInsets.only(left: Units.kMPadding),
          child: SegmentedButton<CleanFrequency>(
            segments: [
              ButtonSegment(
                value: CleanFrequency.daily,
                label: Text(l.labelDay),
              ),
              ButtonSegment(
                value: CleanFrequency.weekly,
                label: Text(l.labelSunday),
              ),
            ],
            selected: {s.frequency},
            onSelectionChanged: (v) => _edit(s.copyWith(frequency: v.first)),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(left: Units.kStandardPadding),
          child: Text(l.labelAt),
        ),
        Padding(
          padding: const EdgeInsets.only(left: Units.kMPadding),
          child: DropdownButton<int>(
            value: s.hour,
            items: [
              for (var h = 0; h < 24; h++)
                DropdownMenuItem(
                  value: h,
                  child: Text('${h.toString().padLeft(2, '0')}:00'),
                ),
            ],
            onChanged: (v) => _edit(s.copyWith(hour: v)),
          ),
        ),
      ],
    );
  }

  Widget _getLowSpaceAlert(BuildContext context, AutomationSettings s) {
    final l = S.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: Units.kXLPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l.titleLowSpaceAlert, style: TextStyles.titleLarge(context)),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l.labelNotifyLowSpace),
            subtitle: Text(l.messageLowSpaceCheck),
            value: s.lowSpaceAlert,
            onChanged: (v) => _edit(s.copyWith(lowSpaceAlert: v)),
          ),
          if (s.lowSpaceAlert) _getThreshold(context, s),
        ],
      ),
    );
  }

  Widget _getThreshold(BuildContext context, AutomationSettings s) {
    final l = S.of(context);
    return Row(
      children: [
        Text(l.labelBelow),
        Expanded(
          child: Slider(
            value: s.thresholdGb.toDouble(),
            min: 5,
            max: 100,
            divisions: 19,
            label: l.labelGb(s.thresholdGb),
            onChanged: (v) => _edit(s.copyWith(thresholdGb: v.round())),
          ),
        ),
        SizedBox(
          width: Units.kThresholdLabelWidth,
          child: Text(l.labelGb(s.thresholdGb)),
        ),
      ],
    );
  }

  Widget _getColdFolders(BuildContext context, AutomationSettings s) {
    final l = S.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: Units.kXLPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l.titleColdFolders, style: TextStyles.titleLarge(context)),
          Row(
            children: [
              Expanded(child: Text(l.labelColdAfter)),
              DropdownButton<int>(
                value: s.coldDays,
                items: [
                  for (final d in _kColdDayChoices)
                    DropdownMenuItem(value: d, child: Text(l.labelDays(d))),
                ],
                onChanged: (v) => _edit(s.copyWith(coldDays: v)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _getProjectFolders(BuildContext context, List<String> folders) {
    final l = S.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: Units.kXLPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l.titleProjectFolders,
                  style: TextStyles.titleLarge(context),
                ),
              ),
              TextButton.icon(
                onPressed: _addProjectFolder,
                icon: const Icon(Icons.add),
                label: Text(l.btnAddFolder),
              ),
            ],
          ),
          Text(l.messageProjectFolders, style: TextStyles.bodySmall(context)),
          if (folders.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: Units.kSPadding),
              child: Text(
                l.messageNoProjectFolders,
                style: TextStyles.bodySmall(context),
              ),
            ),
          for (final path in folders) _getProjectFolderTile(context, path),
        ],
      ),
    );
  }

  Future<void> _addProjectFolder() async {
    final dir = await getDirectoryPath();
    if (dir != null) _bloc.add(AddProjectFolder(dir));
  }

  Widget _getProjectFolderTile(BuildContext context, String path) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.folder_copy_outlined),
      title: Text(path, overflow: TextOverflow.ellipsis),
      trailing: IconButton(
        tooltip: S.of(context).btnRemove,
        icon: const Icon(Icons.close),
        onPressed: () => _bloc.add(RemoveProjectFolder(path)),
      ),
    );
  }

  Widget _getExclusions(BuildContext context, List<String> exclusions) {
    final l = S.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: Units.kXLPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l.titleExclusions,
                  style: TextStyles.titleLarge(context),
                ),
              ),
              TextButton.icon(
                onPressed: _addExclusion,
                icon: const Icon(Icons.add),
                label: Text(l.btnAddFolder),
              ),
            ],
          ),
          Text(l.messageExclusions, style: TextStyles.bodySmall(context)),
          if (exclusions.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: Units.kSPadding),
              child: Text(
                l.messageNoExclusions,
                style: TextStyles.bodySmall(context),
              ),
            ),
          for (final path in exclusions) _getExclusionTile(context, path),
        ],
      ),
    );
  }

  Future<void> _addExclusion() async {
    final dir = await getDirectoryPath();
    if (dir != null) _bloc.add(AddExclusion(dir));
  }

  Widget _getExclusionTile(BuildContext context, String path) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.block),
      title: Text(path, overflow: TextOverflow.ellipsis),
      trailing: IconButton(
        tooltip: S.of(context).btnRemove,
        icon: const Icon(Icons.close),
        onPressed: () => _bloc.add(RemoveExclusion(path)),
      ),
    );
  }

  Widget _getActions(BuildContext context, SettingsState state) {
    final l = S.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: Units.kXLPadding),
      child: Row(
        children: [
          FilledButton(
            onPressed: !state.isDirty || state.saving
                ? null
                : () => _bloc.add(SaveAutomation()),
            child: Text(state.saving ? l.labelSaving : l.btnSave),
          ),
          if (state.isDirty)
            Padding(
              padding: const EdgeInsets.only(left: Units.kMPadding),
              child: TextButton(
                onPressed: () => _bloc.add(DiscardAutomation()),
                child: Text(l.btnDiscard),
              ),
            ),
          const Spacer(),
          OutlinedButton.icon(
            onPressed: state.runningNow
                ? null
                : () => _bloc.add(RunScheduledCleanupNow()),
            icon: const Icon(Icons.play_arrow),
            label: Text(
              state.runningNow ? l.labelRunning : l.btnRunScheduledNow,
            ),
          ),
        ],
      ),
    );
  }
}
