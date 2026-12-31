import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:path/path.dart' as p;
import 'package:pruno/generated/l10n.dart';
import 'package:pruno/src/application/bloc/relocate/relocate_bloc.dart';
import 'package:pruno/src/application/bloc/relocate/relocate_event.dart';
import 'package:pruno/src/core/app_constants.dart';

/// Asks whether to leave a link, then moves [source] to the target drive.
/// Shows a hint instead when no target drive is picked yet.
Future<void> openMoveFolderDialog(BuildContext context, String source) =>
    openMoveFoldersDialog(context, [source]);

/// The same for several folders, moved one after another.
Future<void> openMoveFoldersDialog(
  BuildContext context,
  List<String> sources,
) async {
  if (sources.isEmpty) return;
  final s = S.of(context);
  final bloc = context.read<RelocateBloc>();
  final target = bloc.state.targetRoot;
  if (target == null) {
    bloc.showMessage(s.messagePickTargetFirst);
    return;
  }
  var leaveLink = true;
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => AlertDialog(
        title: Text(
          sources.length == 1
              ? s.titleMoveName(p.basename(sources.single))
              : s.titleMoveFolders(sources.length),
        ),
        content: _getContent(
          ctx,
          sources,
          target,
          leaveLink: leaveLink,
          onLeaveLinkChanged: (v) => setState(() => leaveLink = v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(s.btnCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(s.btnMove),
          ),
        ],
      ),
    ),
  );
  if (ok != true) return;
  bloc.add(
    sources.length == 1
        ? MoveFolder(sources.single, leaveLink: leaveLink)
        : MoveFolders(sources, leaveLink: leaveLink),
  );
}

Widget _getContent(
  BuildContext context,
  List<String> sources,
  String target, {
  required bool leaveLink,
  required ValueChanged<bool> onLeaveLinkChanged,
}) {
  final s = S.of(context);
  return SizedBox(
    width: Units.kDialogWidth,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          sources.length == 1
              ? s.messageFromToUnder(sources.single, target)
              : s.messageMoveFoldersTo(
                  [
                    ...sources.take(5),
                    if (sources.length > 5)
                      s.labelMoreEntries(sources.length - 5),
                  ].join('\n'),
                  target,
                ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: Units.kSPadding),
          child: Text(s.messageFolderSteps),
        ),
        Padding(
          padding: const EdgeInsets.only(top: Units.kSPadding),
          child: CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: leaveLink,
            onChanged: (v) => onLeaveLinkChanged(v ?? true),
            title: Text(s.labelLeaveLink),
            subtitle: Text(s.messageLeaveLink),
          ),
        ),
      ],
    ),
  );
}
