import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:path/path.dart' as p;
import 'package:pruno/generated/l10n.dart';
import 'package:pruno/src/application/bloc/links/links_bloc.dart';
import 'package:pruno/src/application/bloc/links/links_event.dart';
import 'package:pruno/src/application/bloc/links/links_state.dart';
import 'package:pruno/src/core/app_constants.dart';
import 'package:pruno/src/data/links/link_models.dart';
import 'package:pruno/src/presentation/core/base_state.dart';
import 'package:pruno/src/presentation/core/theme/colors.dart';
import 'package:pruno/src/presentation/core/theme/text_styles.dart';
import 'package:pruno/src/presentation/widgets/chips.dart';
import 'package:pruno/src/presentation/widgets/dialog/app_dialog.dart';
import 'package:pruno/src/utils/platform_words.dart';

class LinksPage extends StatefulWidget {
  const LinksPage({super.key});

  @override
  State<LinksPage> createState() => _LinksState();
}

class _LinksState extends BaseState<LinksPage> {
  LinksBloc get _bloc => context.read<LinksBloc>();
  final _nameController = TextEditingController();

  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _nameController.text = _bloc.state.name;
    addSubscription(
      _bloc.eventStream.listen((event) {
        if (event is FileLinkNotAllowed) _onFileLinkNotAllowed(event);
      }),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<LinksBloc, LinksState>(
      listenWhen: (a, b) => a.name != b.name,
      listener: (context, state) {
        if (_nameController.text != state.name) {
          _nameController.text = state.name;
        }
      },
      builder: (context, state) {
        return ListView(
          padding: const EdgeInsets.all(Units.kXLPadding),
          children: [
            _getHeader(context),
            _getNewLinkCard(context, state),
            _getRecordsSection(context, state),
          ],
        );
      },
    );
  }

  Widget _getHeader(BuildContext context) {
    final s = S.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(s.titleLinks, style: TextStyles.headline(context)),
        Padding(
          padding: const EdgeInsets.only(top: Units.kXSPadding),
          child: Text(
            s.messageLinksIntro,
            style: TextStyles.bodyRegular(context),
          ),
        ),
      ],
    );
  }

  Widget _getNewLinkCard(BuildContext context, LinksState state) {
    final s = S.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: Units.kXLPadding),
      child: Card(
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Units.kCardBorderRadius),
          side: BorderSide(
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(Units.kLPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(s.titleNewLink, style: TextStyles.titleLarge(context)),
              _getTargetRow(context, state),
              _getLocationRow(context, state),
              _getNameField(context, state),
              if (state.hardLinkPossible) _getHardLinkSwitch(context, state),
              if (state.check != null) _getCheckMessage(context, state),
              _getCreateButton(context, state),
            ],
          ),
        ),
      ),
    );
  }

  Widget _getTargetRow(BuildContext context, LinksState state) {
    final s = S.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: Units.kStandardPadding),
      child: _getPathRow(
        context,
        label: s.labelLinkOpens,
        path: state.target,
        hint: s.hintChooseTarget,
        icon: state.check?.targetIsFolder ?? true
            ? Icons.folder_outlined
            : Icons.insert_drive_file_outlined,
        actions: [
          OutlinedButton.icon(
            onPressed: () => _pickFolder(state.target, SetLinkTarget.new),
            icon: const Icon(Icons.folder_open),
            label: Text(s.btnPickFolder),
          ),
          OutlinedButton.icon(
            onPressed: () => _pickFile(SetLinkTarget.new),
            icon: const Icon(Icons.insert_drive_file_outlined),
            label: Text(s.btnPickFile),
          ),
        ],
      ),
    );
  }

  Widget _getLocationRow(BuildContext context, LinksState state) {
    final s = S.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: Units.kStandardPadding),
      child: _getPathRow(
        context,
        label: s.labelLinkGoesIn,
        path: state.folder,
        hint: s.hintChooseLinkFolder,
        icon: Icons.drive_folder_upload_outlined,
        actions: [
          OutlinedButton.icon(
            onPressed: () => _pickFolder(state.folder, SetLinkFolder.new),
            icon: const Icon(Icons.folder_open),
            label: Text(s.btnPickFolder),
          ),
          PopupMenuButton<bool>(
            tooltip: '',
            onSelected: (folder) => folder
                ? _pickFolder(state.folder, SetLinkReplacing.new)
                : _pickFile(SetLinkReplacing.new),
            itemBuilder: (context) => [
              PopupMenuItem(value: true, child: Text(s.btnReplaceFolder)),
              PopupMenuItem(value: false, child: Text(s.btnReplaceFile)),
            ],
            child: IgnorePointer(
              child: OutlinedButton.icon(
                onPressed: () {},
                icon: const Icon(Icons.swap_horiz),
                label: Text(s.btnReplaceExisting),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _getPathRow(
    BuildContext context, {
    required String label,
    required String? path,
    required String hint,
    required IconData icon,
    required List<Widget> actions,
  }) {
    return Row(
      children: [
        Icon(icon, color: Theme.of(context).colorScheme.onSurfaceVariant),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: Units.kMPadding,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyles.labelMedium(context)),
                Text(
                  path ?? hint,
                  style: path == null
                      ? TextStyles.bodySmall(context)
                      : TextStyles.bodyRegular(context),
                ),
              ],
            ),
          ),
        ),
        for (final (i, action) in actions.indexed)
          Padding(
            padding: EdgeInsets.only(left: i == 0 ? 0 : Units.kSPadding),
            child: action,
          ),
      ],
    );
  }

  Widget _getNameField(BuildContext context, LinksState state) {
    return Padding(
      padding: const EdgeInsets.only(
        top: Units.kStandardPadding,
        left: Units.kAppIconSize + Units.kMPadding,
      ),
      child: SizedBox(
        width: Units.kDialogWidth,
        child: TextField(
          controller: _nameController,
          enabled: state.folder != null,
          decoration: InputDecoration(
            labelText: S.of(context).labelLinkName,
            border: const OutlineInputBorder(),
            isDense: true,
          ),
          onChanged: (v) => _bloc.add(SetLinkName(v)),
        ),
      ),
    );
  }

  Widget _getHardLinkSwitch(BuildContext context, LinksState state) {
    final s = S.of(context);
    return Padding(
      padding: const EdgeInsets.only(
        top: Units.kMPadding,
        left: Units.kAppIconSize,
      ),
      child: SwitchListTile(
        value: state.hard,
        onChanged: (v) => _bloc.add(SetHardLink(v)),
        title: Text(s.labelHardLink),
        subtitle: Text(s.hintHardLink),
        contentPadding: EdgeInsets.zero,
        controlAffinity: ListTileControlAffinity.leading,
      ),
    );
  }

  Widget _getCheckMessage(BuildContext context, LinksState state) {
    final check = state.check!;
    final problem = check.problem;
    final lines = <String>[
      if (problem != null) _problemText(context, problem),
      if (problem == null) ...[
        S.of(context).messageLinkPreview(state.linkPath!, state.target!),
        if (check.linkIsLink)
          S.of(context).messageLinkReplacesLink(state.linkPath!)
        else if (check.linkExists)
          S.of(context).messageLinkReplaces(state.linkPath!, PlatformWords.bin),
      ],
    ];
    final color = problem != null
        ? AppColors.crimson
        : check.linkExists && !check.linkIsLink
        ? AppColors.amber
        : AppColors.forestGreen;
    return Padding(
      padding: const EdgeInsets.only(top: Units.kStandardPadding),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(Units.kMPadding),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(Units.kTileBorderRadius),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              problem != null
                  ? Icons.block
                  : check.linkExists && !check.linkIsLink
                  ? Icons.warning_amber
                  : Icons.check_circle_outline,
              color: color,
              size: Units.kAppIconSizeSmall,
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(left: Units.kSPadding),
                child: Text(
                  lines.join('\n'),
                  style: TextStyles.bodySmall(context)?.copyWith(color: color),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _problemText(BuildContext context, LinkProblem problem) {
    final s = S.of(context);
    return switch (problem) {
      LinkProblem.targetMissing => s.errLinkTargetMissing,
      LinkProblem.samePath => s.errLinkSamePath,
      LinkProblem.linkInsideTarget => s.errLinkInsideTarget,
      LinkProblem.targetInsideLink => s.errLinkTargetInside,
      LinkProblem.protectedLocation => s.errLinkProtected,
      LinkProblem.alreadyLinked => s.errLinkAlreadyLinked,
    };
  }

  Widget _getCreateButton(BuildContext context, LinksState state) {
    return Padding(
      padding: const EdgeInsets.only(top: Units.kStandardPadding),
      child: Align(
        alignment: Alignment.centerRight,
        child: FilledButton.icon(
          onPressed: state.canCreate ? () => _confirmCreate(state) : null,
          icon: state.busy
              ? const SizedBox.square(
                  dimension: Units.kProgressSizeSmall,
                  child: CircularProgressIndicator(
                    strokeWidth: Units.kProgressStrokeWidth,
                  ),
                )
              : const Icon(Icons.add_link),
          label: Text(S.of(context).btnCreateLink),
        ),
      ),
    );
  }

  Widget _getRecordsSection(BuildContext context, LinksState state) {
    final s = S.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: Units.kXLPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(s.titleYourLinks, style: TextStyles.titleLarge(context)),
          if (state.records.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: Units.kSPadding),
              child: Text(
                s.messageNoLinks,
                style: TextStyles.bodySmall(context),
              ),
            ),
          for (final r in state.records.reversed)
            _getRecordRow(context, r, state.health[r.id] ?? LinkHealth.ok),
        ],
      ),
    );
  }

  Widget _getRecordRow(
    BuildContext context,
    LinkRecord record,
    LinkHealth health,
  ) {
    final s = S.of(context);
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(top: Units.kSPadding),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Units.kTileBorderRadius),
        side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Units.kStandardPadding,
          vertical: Units.kMPadding,
        ),
        child: Row(
          children: [
            Icon(switch (record.kind) {
              LinkKind.folder => Icons.folder_special_outlined,
              LinkKind.file => Icons.insert_link,
              LinkKind.hard => Icons.file_copy_outlined,
            }),
            Expanded(child: _getRecordInfo(context, record, health)),
            IconButton(
              tooltip: s.btnShowLink,
              onPressed: health == LinkHealth.linkMissing
                  ? null
                  : () => _bloc.add(RevealPath(record.link)),
              icon: const Icon(Icons.open_in_new),
            ),
            IconButton(
              tooltip: s.btnShowTarget,
              onPressed: health == LinkHealth.targetMissing
                  ? null
                  : () => _bloc.add(RevealPath(record.target)),
              icon: const Icon(Icons.subdirectory_arrow_right),
            ),
            IconButton(
              tooltip: s.btnRemoveLink,
              onPressed: () => _confirmRemove(record),
              icon: const Icon(Icons.link_off, color: AppColors.crimson),
            ),
          ],
        ),
      ),
    );
  }

  Widget _getRecordInfo(
    BuildContext context,
    LinkRecord record,
    LinkHealth health,
  ) {
    final s = S.of(context);
    final (label, color) = switch (health) {
      LinkHealth.ok => (s.labelLinkWorks, AppColors.forestGreen),
      LinkHealth.targetMissing => (s.labelLinkTargetMissing, AppColors.crimson),
      LinkHealth.linkMissing => (s.labelLinkMissing, AppColors.amber),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Units.kMPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(record.link, style: TextStyles.bodyRegular(context)),
          Text('→ ${record.target}', style: TextStyles.bodySmall(context)),
          Padding(
            padding: const EdgeInsets.only(top: Units.kXSPadding),
            child: Wrap(
              spacing: Units.kChipSpacing,
              children: [
                InfoChip(label, color: color),
                InfoChip(
                  switch (record.kind) {
                    LinkKind.folder => s.labelLinkKindFolder,
                    LinkKind.file => s.labelLinkKindFile,
                    LinkKind.hard => s.labelLinkKindHard,
                  },
                  color: AppColors.slate,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickFolder(
    String? current,
    LinksEvent Function(String) event,
  ) async {
    final dir = await getDirectoryPath(initialDirectory: current);
    if (dir != null && mounted) _bloc.add(event(dir));
  }

  Future<void> _pickFile(LinksEvent Function(String) event) async {
    final file = await openFile();
    if (file != null && mounted) _bloc.add(event(file.path));
  }

  Future<void> _confirmCreate(LinksState state) async {
    final check = state.check!;
    if (check.linkExists && !check.linkIsLink) {
      final s = S.of(context);
      final ok = await openAppDialog(
        context,
        icon: Icons.warning_amber,
        title: s.titleReplaceWithLink(p.basename(state.linkPath!)),
        content: s.messageReplaceWithLink(
          state.linkPath!,
          state.target!,
          PlatformWords.bin,
        ),
        negativeButtonText: s.btnCancel,
        positiveButtonText: s.btnReplaceWithLink,
        isDestructive: true,
      );
      if (ok != true || !mounted) return;
    }
    _bloc.add(CreateLink());
  }

  Future<void> _confirmRemove(LinkRecord record) async {
    final s = S.of(context);
    final ok = await openAppDialog(
      context,
      icon: Icons.link_off,
      title: s.titleRemoveLink,
      content: record.kind == LinkKind.hard
          ? s.messageRemoveHardLink(record.link, record.target)
          : s.messageRemoveLink(record.link, record.target),
      negativeButtonText: s.btnCancel,
      positiveButtonText: s.btnRemoveLink,
      isDestructive: true,
    );
    if (ok == true && mounted) _bloc.add(RemoveLink(record));
  }

  Future<void> _onFileLinkNotAllowed(FileLinkNotAllowed event) async {
    final s = S.of(context);
    if (!event.hardLinkPossible) {
      await openAppDialog(
        context,
        icon: Icons.admin_panel_settings_outlined,
        title: s.titleFileLinksNeedRights,
        content: s.messageFileLinksNeedRights,
        positiveButtonText: s.btnOk,
      );
      return;
    }
    final ok = await openAppDialog(
      context,
      icon: Icons.admin_panel_settings_outlined,
      title: s.titleFileLinksNeedRights,
      content:
          '${s.messageFileLinksNeedRights}\n\n${s.messageFileLinksOfferHard}',
      negativeButtonText: s.btnCancel,
      positiveButtonText: s.btnMakeHardLink,
    );
    if (ok == true && mounted) _bloc.add(CreateLink(hard: true));
  }
}
