import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:path/path.dart' as p;
import 'package:pruno/generated/l10n.dart';
import 'package:pruno/src/application/bloc/relocate/relocate_bloc.dart';
import 'package:pruno/src/application/bloc/relocate/relocate_event.dart';
import 'package:pruno/src/core/app_constants.dart';

/// Asks whether to leave a link, then moves [source] to the target drive.
/// Shows a hint instead when no target drive is picked yet.
Future<void> openMoveFolderDialog(BuildContext context, String source) async {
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
        title: Text(s.titleMoveName(p.basename(source))),
        content: _getContent(
          ctx,
          source,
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
  if (ok == true) bloc.add(MoveFolder(source, leaveLink: leaveLink));
}

Widget _getContent(
  BuildContext context,
  String source,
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
        Text(s.messageFromToUnder(source, target)),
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
