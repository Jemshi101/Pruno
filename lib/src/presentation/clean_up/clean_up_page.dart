import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pruno/generated/l10n.dart';
import 'package:pruno/src/application/bloc/clean_up/clean_up_bloc.dart';
import 'package:pruno/src/application/bloc/clean_up/clean_up_event.dart';
import 'package:pruno/src/application/bloc/clean_up/clean_up_state.dart';
import 'package:pruno/src/application/bloc/drives/drives_bloc.dart';
import 'package:pruno/src/application/bloc/home/home_bloc.dart';
import 'package:pruno/src/application/bloc/home/home_event.dart';
import 'package:pruno/src/application/bloc/home/home_state.dart';
import 'package:pruno/src/core/app_constants.dart';
import 'package:pruno/src/data/model/models.dart';
import 'package:pruno/src/presentation/core/base_state.dart';
import 'package:pruno/src/presentation/core/theme/text_styles.dart';
import 'package:pruno/src/presentation/widgets/chips.dart';
import 'package:pruno/src/presentation/widgets/dialog/app_dialog.dart';
import 'package:pruno/src/utils/extensions.dart';

class CleanUpPage extends StatefulWidget {
  const CleanUpPage({super.key});

  @override
  State<CleanUpPage> createState() => _CleanUpState();
}

class _CleanUpState extends BaseState<CleanUpPage> {
  CleanUpBloc? _bloc;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_bloc != null) return;
    _bloc = BlocProvider.of<CleanUpBloc>(context);
    addSubscription(
      _bloc!.eventStream.listen((event) {
        if (event is CleanCompleted) _showReport(event.report);
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CleanUpBloc, CleanUpState>(
      builder: (context, state) {
        if (state.status == ScanStatus.scanning) {
          return _getScanning(context, state);
        }
        if (state.results.isEmpty) return _getEmpty(context, state);
        return Column(
          children: [
            _getHeader(context, state),
            Expanded(child: _getResults(context, state)),
            _getActionBar(context, state),
          ],
        );
      },
    );
  }

  Widget _getScanning(BuildContext context, CleanUpState state) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(),
          Padding(
            padding: const EdgeInsets.only(top: Units.kStandardPadding),
            child: Text(state.progress),
          ),
        ],
      ),
    );
  }

  Widget _getEmpty(BuildContext context, CleanUpState state) {
    final s = S.of(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.travel_explore,
            size: Units.kAppIconSizeLarge + 4,
            color: Theme.of(context).colorScheme.outline,
          ),
          Padding(
            padding: const EdgeInsets.only(top: Units.kMPadding),
            child: Text(
              state.status == ScanStatus.idle
                  ? s.messageScanToSeeResults
                  : s.messageNothingToClean,
              style: TextStyles.titleMedium(context),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: Units.kMPadding),
            child: FilledButton.tonal(
              onPressed: () =>
                  context.read<HomeBloc>().add(NavigateTo(HomeTab.drives)),
              child: Text(s.btnGoToDrives),
            ),
          ),
        ],
      ),
    );
  }

  Widget _getHeader(BuildContext context, CleanUpState state) {
    final s = S.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Units.kXLPadding,
        Units.kXLPadding,
        Units.kXLPadding,
        Units.kSPadding,
      ),
      child: Row(
        children: [
          Expanded(child: _getSummary(context, state)),
          OutlinedButton.icon(
            onPressed: state.busy
                ? null
                : () => context.read<CleanUpBloc>().add(ScanAgain()),
            icon: const Icon(Icons.refresh),
            label: Text(s.btnScanAgain),
          ),
        ],
      ),
    );
  }

  Widget _getSummary(BuildContext context, CleanUpState state) {
    final s = S.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          s.titleCanBeFreed(formatBytes(state.totalBytes)),
          style: TextStyles.headline(context),
        ),
        Padding(
          padding: const EdgeInsets.only(top: Units.kXSPadding),
          child: Text(
            s.messageReviewResults,
            style: TextStyles.bodyRegular(context),
          ),
        ),
      ],
    );
  }

  Widget _getResults(BuildContext context, CleanUpState state) {
    // drive -> category -> results
    final grouped = <String, Map<String, List<RuleResult>>>{};
    for (final r in state.results) {
      grouped
          .putIfAbsent(r.driveRoot, () => {})
          .putIfAbsent(r.rule.category, () => [])
          .add(r);
    }
    return ListView(
      padding: const EdgeInsets.symmetric(
        horizontal: Units.kXLPadding,
        vertical: Units.kSPadding,
      ),
      children: [
        for (final MapEntry(key: drive, value: categories) in grouped.entries)
          ..._getDriveGroup(context, state, drive, categories),
      ],
    );
  }

  List<Widget> _getDriveGroup(
    BuildContext context,
    CleanUpState state,
    String drive,
    Map<String, List<RuleResult>> categories,
  ) {
    return [
      _getDriveHeader(context, drive, categories),
      for (final MapEntry(key: category, value: results) in categories.entries)
        ..._getCategory(context, state, category, results),
    ];
  }

  Widget _getDriveHeader(
    BuildContext context,
    String drive,
    Map<String, List<RuleResult>> categories,
  ) {
    final drives = context.read<DrivesBloc>().state.driveList;
    final label =
        drives.where((d) => d.root == drive).firstOrNull?.label ?? drive;
    final total = categories.values
        .expand((x) => x)
        .fold(0, (s, r) => s + r.totalBytes);
    return Padding(
      padding: const EdgeInsets.only(top: Units.kSPadding),
      child: Row(
        children: [
          const Icon(Icons.storage, size: Units.kAppIconSizeSmall + 2),
          Padding(
            padding: const EdgeInsets.only(left: Units.kSPadding),
            child: Text(label, style: TextStyles.titleLarge(context)),
          ),
          Padding(
            padding: const EdgeInsets.only(left: Units.kMPadding),
            child: Text(
              formatBytes(total),
              style: TextStyles.titleMedium(
                context,
              )?.copyWith(color: Theme.of(context).colorScheme.primary),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _getCategory(
    BuildContext context,
    CleanUpState state,
    String category,
    List<RuleResult> results,
  ) {
    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(
          Units.kXSPadding,
          Units.kMPadding,
          Units.kXSPadding,
          Units.kXSPadding,
        ),
        child: Text(category, style: TextStyles.labelLarge(context)),
      ),
      for (final r in results) _getRuleTile(context, r, enabled: !state.busy),
    ];
  }

  Widget _getRuleTile(
    BuildContext context,
    RuleResult result, {
    required bool enabled,
  }) {
    final rule = result.rule;
    final canToggle = enabled && result.canClean;
    return Card(
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: Units.kXSPadding),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Units.kTileBorderRadius),
        side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        shape: const Border(),
        leading: Checkbox(
          value: result.canClean && result.selected,
          onChanged: canToggle
              ? (v) => context.read<CleanUpBloc>().add(
                  ToggleResult(result, v ?? false),
                )
              : null,
        ),
        title: _getRuleTitle(context, result),
        subtitle: Text(
          rule.description,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Text(
          result.sizeUnknown
              ? S.of(context).labelSizeUnknown
              : formatBytes(result.totalBytes),
          style: TextStyles.titleMedium(context),
        ),
        children: [
          if (rule.warning != null) _getRuleWarning(context, rule.warning!),
          for (final item in result.items)
            _getItemTile(context, result, item, canToggle: canToggle),
        ],
      ),
    );
  }

  Widget _getRuleTitle(BuildContext context, RuleResult result) {
    return Row(
      children: [
        Flexible(
          child: Text(result.rule.name, overflow: TextOverflow.ellipsis),
        ),
        Padding(
          padding: const EdgeInsets.only(left: Units.kSPadding),
          child: RiskChip(result.rule.risk),
        ),
        if (result.blockedReason != null)
          Padding(
            padding: const EdgeInsets.only(left: Units.kChipSpacing),
            child: InfoChip(
              result.blockedReason!,
              color: Theme.of(context).colorScheme.outline,
              icon: Icons.lock_outline,
            ),
          ),
      ],
    );
  }

  Widget _getRuleWarning(BuildContext context, String warning) {
    return ListTile(
      dense: true,
      leading: const Icon(Icons.info_outline, size: Units.kAppIconSizeSmall),
      title: Text(warning),
    );
  }

  Widget _getItemTile(
    BuildContext context,
    RuleResult result,
    ScanItem item, {
    required bool canToggle,
  }) {
    return CheckboxListTile(
      dense: true,
      controlAffinity: ListTileControlAffinity.leading,
      contentPadding: const EdgeInsets.only(
        left: Units.kResultIndent,
        right: Units.kStandardPadding,
      ),
      value: item.selected,
      onChanged: canToggle && result.items.length > 1
          ? (v) => context.read<CleanUpBloc>().add(ToggleItem(item, v ?? false))
          : null,
      title: Text(
        item.path,
        style: TextStyles.bodySmall(context),
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: item.note == null
          ? null
          : Text(item.note!, style: TextStyles.labelSmall(context)),
      secondary: _getItemTrailing(context, result, item),
    );
  }

  Widget _getItemTrailing(
    BuildContext context,
    RuleResult result,
    ScanItem item,
  ) {
    final type = result.rule.type;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!result.sizeUnknown)
          Text(
            formatBytes(item.sizeBytes),
            style: TextStyles.bodySmall(context),
          ),
        if (type == RuleType.folderContents ||
            type == RuleType.projectArtifacts)
          IconButton(
            tooltip: S.of(context).btnOpenFolder,
            icon: const Icon(Icons.folder_open, size: Units.kAppIconSizeSmall),
            onPressed: () =>
                context.read<HomeBloc>().add(RevealInFileManager(item.path)),
          ),
      ],
    );
  }

  Widget _getActionBar(BuildContext context, CleanUpState state) {
    return Material(
      elevation: 3,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Units.kXLPadding,
          vertical: Units.kMPadding,
        ),
        child: Row(
          children: [
            if (state.status == ScanStatus.cleaning)
              ..._getCleaningProgress(context, state)
            else
              ..._getDryRunSwitch(context, state),
            Padding(
              padding: const EdgeInsets.only(left: Units.kMPadding),
              child: _getCleanButton(context, state),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _getCleaningProgress(BuildContext context, CleanUpState state) {
    return [
      const SizedBox.square(
        dimension: Units.kProgressSize,
        child: CircularProgressIndicator(
          strokeWidth: Units.kProgressStrokeWidth,
        ),
      ),
      Expanded(
        child: Padding(
          padding: const EdgeInsets.only(left: Units.kMPadding),
          child: Text(state.progress, overflow: TextOverflow.ellipsis),
        ),
      ),
    ];
  }

  List<Widget> _getDryRunSwitch(BuildContext context, CleanUpState state) {
    final s = S.of(context);
    return [
      Switch(
        value: state.dryRun,
        onChanged: state.busy
            ? null
            : (v) => context.read<CleanUpBloc>().add(SetDryRun(v)),
      ),
      Expanded(
        child: Padding(
          padding: const EdgeInsets.only(left: Units.kSPadding),
          child: Text(state.dryRun ? s.labelDryRunOn : s.labelDryRunOff),
        ),
      ),
    ];
  }

  Widget _getCleanButton(BuildContext context, CleanUpState state) {
    final s = S.of(context);
    final size = formatBytes(state.selectedBytes);
    return FilledButton.icon(
      style: state.dryRun
          ? null
          : FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
      onPressed: state.canClean ? () => _confirmAndClean(state) : null,
      icon: Icon(
        state.dryRun ? Icons.visibility_outlined : Icons.delete_sweep_outlined,
      ),
      label: Text(state.dryRun ? s.btnPreviewSize(size) : s.btnCleanSize(size)),
    );
  }

  Future<void> _confirmAndClean(CleanUpState state) async {
    if (!state.dryRun) {
      final ok = await openAppDialog(
        context,
        title: S.of(context).titleDeleteSize(formatBytes(state.selectedBytes)),
        child: _getDeleteWarnings(context, state.selectedResults),
        negativeButtonText: S.of(context).btnCancel,
        positiveButtonText: S.of(context).btnDelete,
        isDestructive: true,
      );
      if (ok != true || !mounted) return;
    }
    _bloc!.add(CleanSelected());
  }

  Widget _getDeleteWarnings(BuildContext context, List<RuleResult> selected) {
    final s = S.of(context);
    final warnings = {
      for (final r in selected)
        if (r.rule.warning != null) r.rule.name: r.rule.warning!,
    };
    return SizedBox(
      width: Units.kDialogWidth,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(s.messageCleanupsWillRun(selected.length)),
          if (warnings.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: Units.kStandardPadding),
              child: Text(
                s.labelBeforeYouContinue,
                style: TextStyles.titleSmall(context),
              ),
            ),
          for (final MapEntry(key: name, value: w) in warnings.entries)
            Padding(
              padding: const EdgeInsets.only(top: Units.kSPadding),
              child: Text(s.labelBulletWarning(name, w)),
            ),
        ],
      ),
    );
  }

  Future<void> _showReport(CleanReport report) async {
    if (!mounted) return;
    final s = S.of(context);
    final freed = formatBytes(report.freedBytes);
    final scanAgain = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Icon(
          report.dryRun
              ? Icons.visibility_outlined
              : Icons.check_circle_outline,
        ),
        title: Text(
          report.dryRun ? s.titleDryRunFreed(freed) : s.titleFreed(freed),
        ),
        content: Text(
          report.failedCount > 0
              ? s.messageFilesSkipped(report.failedCount)
              : report.dryRun
              ? s.messageNothingDeleted
              : s.messageAllCleaned,
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              context.read<HomeBloc>().add(NavigateTo(HomeTab.activity));
            },
            child: Text(s.btnViewActivity),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, !report.dryRun),
            child: Text(report.dryRun ? s.btnOk : s.btnScanAgain),
          ),
        ],
      ),
    );
    if (scanAgain == true) _bloc?.add(ScanAgain());
  }
}
