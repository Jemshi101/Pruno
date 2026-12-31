import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pruno/generated/l10n.dart';
import 'package:pruno/src/application/bloc/clean_up/clean_up_bloc.dart';
import 'package:pruno/src/application/bloc/clean_up/clean_up_event.dart';
import 'package:pruno/src/application/bloc/clean_up/clean_up_state.dart';
import 'package:pruno/src/application/bloc/drives/drives_bloc.dart';
import 'package:pruno/src/application/bloc/drives/drives_event.dart';
import 'package:pruno/src/application/bloc/drives/drives_state.dart';
import 'package:pruno/src/core/app_constants.dart';
import 'package:pruno/src/presentation/core/base_state.dart';
import 'package:pruno/src/presentation/core/theme/text_styles.dart';
import 'package:pruno/src/presentation/widgets/drive_card.dart';

class DrivesPage extends StatefulWidget {
  const DrivesPage({super.key});

  @override
  State<DrivesPage> createState() => _DrivesState();
}

class _DrivesState extends BaseState<DrivesPage> {
  @override
  Widget build(BuildContext context) {
    return BlocBuilder<DrivesBloc, DrivesState>(
      builder: (context, drives) {
        return BlocBuilder<CleanUpBloc, CleanUpState>(
          builder: (context, scan) {
            return Padding(
              padding: const EdgeInsets.all(Units.kXLPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _getHeader(context),
                  _getIntro(context),
                  if (!drives.isElevated) _getAdminBanner(context),
                  if (drives.fullDiskAccess == false)
                    _getDiskAccessBanner(context),
                  if (scan.error != null) _getError(context, scan.error!),
                  Expanded(child: _getDriveGrid(context, drives, scan)),
                  _getScanBar(context, drives, scan),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _getHeader(BuildContext context) {
    final s = S.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(s.titleDrives, style: TextStyles.headline(context)),
        ),
        IconButton(
          tooltip: s.btnRefresh,
          onPressed: () => context.read<DrivesBloc>().add(RefreshDrives()),
          icon: const Icon(Icons.refresh),
        ),
      ],
    );
  }

  Widget _getIntro(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: Units.kXSPadding),
      child: Text(
        S.of(context).messageDrivesIntro,
        style: TextStyles.bodyRegular(context),
      ),
    );
  }

  Widget _getAdminBanner(BuildContext context) {
    final s = S.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: Units.kStandardPadding),
      child: Card(
        elevation: 0,
        color: Theme.of(context).colorScheme.secondaryContainer,
        child: ListTile(
          leading: const Icon(Icons.admin_panel_settings_outlined),
          title: Text(s.titleAdminNeeded),
          subtitle: Text(s.messageAdminNeeded),
          trailing: FilledButton.tonal(
            onPressed: () => context.read<DrivesBloc>().add(RestartAsAdmin()),
            child: Text(s.btnRestartAsAdmin),
          ),
        ),
      ),
    );
  }

  Widget _getDiskAccessBanner(BuildContext context) {
    final s = S.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: Units.kStandardPadding),
      child: Card(
        elevation: 0,
        color: Theme.of(context).colorScheme.secondaryContainer,
        child: ListTile(
          leading: const Icon(Icons.lock_open_outlined),
          title: Text(s.titleFullDiskAccess),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(s.messageFullDiskAccess),
              _getDiskAccessButtons(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _getDiskAccessButtons(BuildContext context) {
    final s = S.of(context);
    final bloc = context.read<DrivesBloc>();
    return Padding(
      padding: const EdgeInsets.only(top: Units.kSPadding),
      child: Wrap(
        spacing: Units.kSPadding,
        children: [
          FilledButton.tonal(
            onPressed: () => bloc.add(OpenDiskAccessSettings()),
            child: Text(s.btnOpenSystemSettings),
          ),
          TextButton(
            onPressed: () => bloc.add(CheckDiskAccess()),
            child: Text(s.btnCheckAgain),
          ),
        ],
      ),
    );
  }

  Widget _getError(BuildContext context, String error) {
    return Padding(
      padding: const EdgeInsets.only(top: Units.kStandardPadding),
      child: Text(error, style: TextStyles.error(context)),
    );
  }

  Widget _getDriveGrid(
    BuildContext context,
    DrivesState drives,
    CleanUpState scan,
  ) {
    final list = drives.drives;
    if (list == null) return const Center(child: CircularProgressIndicator());
    if (drives.loadError != null) {
      return Center(child: Text(drives.loadError!));
    }
    final selection = drives.selection;
    return Padding(
      padding: const EdgeInsets.only(top: Units.kStandardPadding),
      child: GridView(
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: Units.kDriveGridMaxExtent,
          mainAxisExtent: Units.kDriveCardHeight,
          mainAxisSpacing: Units.kMPadding,
          crossAxisSpacing: Units.kMPadding,
        ),
        children: [
          for (final d in list)
            DriveCard(
              drive: d,
              selected: selection.contains(d.root),
              onChanged: (_) {
                if (!scan.busy) {
                  context.read<DrivesBloc>().add(ToggleDrive(d.root));
                }
              },
            ),
        ],
      ),
    );
  }

  Widget _getScanBar(
    BuildContext context,
    DrivesState drives,
    CleanUpState scan,
  ) {
    final selection = drives.selection;
    return Padding(
      padding: const EdgeInsets.only(top: Units.kStandardPadding),
      child: Row(
        children: [
          if (scan.status == ScanStatus.scanning)
            ..._getScanProgress(context, scan)
          else
            const Spacer(),
          FilledButton.icon(
            onPressed: scan.busy || selection.isEmpty
                ? null
                : () => context.read<CleanUpBloc>().add(ScanDrives(selection)),
            icon: const Icon(Icons.search),
            label: Text(S.of(context).btnScanDrives(selection.length)),
          ),
        ],
      ),
    );
  }

  List<Widget> _getScanProgress(BuildContext context, CleanUpState scan) {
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
          child: Text(scan.progress, overflow: TextOverflow.ellipsis),
        ),
      ),
    ];
  }
}
