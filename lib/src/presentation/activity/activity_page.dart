import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pruno/generated/l10n.dart';
import 'package:pruno/src/application/bloc/activity/activity_bloc.dart';
import 'package:pruno/src/application/bloc/activity/activity_event.dart';
import 'package:pruno/src/application/bloc/activity/activity_state.dart';
import 'package:pruno/src/core/app_constants.dart';
import 'package:pruno/src/data/activity/activity_log_repository.dart';
import 'package:pruno/src/presentation/core/base_state.dart';
import 'package:pruno/src/presentation/core/theme/text_styles.dart';
import 'package:pruno/src/utils/extensions.dart';

class ActivityPage extends StatefulWidget {
  const ActivityPage({super.key});

  @override
  State<ActivityPage> createState() => _ActivityState();
}

class _ActivityState extends BaseState<ActivityPage> {
  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ActivityBloc, ActivityState>(
      builder: (context, state) {
        return Padding(
          padding: const EdgeInsets.all(Units.kXLPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _getHeader(context),
              _getIntro(context),
              Expanded(child: _getEntries(context, state.entries)),
            ],
          ),
        );
      },
    );
  }

  Widget _getHeader(BuildContext context) {
    final s = S.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(s.titleActivity, style: TextStyles.headline(context)),
        ),
        OutlinedButton.icon(
          onPressed: () => context.read<ActivityBloc>().add(OpenLogFile()),
          icon: const Icon(Icons.description_outlined),
          label: Text(s.btnOpenLogFile),
        ),
      ],
    );
  }

  Widget _getIntro(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: Units.kXSPadding),
      child: Text(
        S.of(context).messageActivityIntro,
        style: TextStyles.bodyRegular(context),
      ),
    );
  }

  Widget _getEntries(BuildContext context, List<LogEntry> entries) {
    if (entries.isEmpty) {
      return Center(child: Text(S.of(context).messageNoActivity));
    }
    return Padding(
      padding: const EdgeInsets.only(top: Units.kStandardPadding),
      child: ListView.builder(
        itemCount: entries.length,
        itemBuilder: (context, i) =>
            _getEntry(context, entries[entries.length - 1 - i]),
      ),
    );
  }

  Widget _getEntry(BuildContext context, LogEntry entry) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Units.kXXSPadding + 1),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: Units.kTimeColumnWidth,
            child: Text(
              entry.time.toTimeString(),
              style: TextStyles.monoSmall(context),
            ),
          ),
          Expanded(
            child: SelectableText(
              entry.message,
              style: TextStyles.bodySmall(context),
            ),
          ),
        ],
      ),
    );
  }
}
