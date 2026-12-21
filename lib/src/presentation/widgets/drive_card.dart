import 'package:flutter/material.dart';
import 'package:pruno/generated/l10n.dart';
import 'package:pruno/src/core/app_constants.dart';
import 'package:pruno/src/data/model/models.dart';
import 'package:pruno/src/presentation/core/theme/colors.dart';
import 'package:pruno/src/presentation/core/theme/text_styles.dart';
import 'package:pruno/src/presentation/widgets/chips.dart';
import 'package:pruno/src/utils/extensions.dart';

class DriveCard extends StatelessWidget {
  const DriveCard({
    super.key,
    required this.drive,
    required this.selected,
    required this.onChanged,
  });

  final DriveInfo drive;
  final bool selected;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Units.kCardBorderRadius),
        side: BorderSide(
          color: selected ? scheme.primary : scheme.outlineVariant,
          width: selected ? 2 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(Units.kCardBorderRadius),
        onTap: () => onChanged(!selected),
        child: Padding(
          padding: const EdgeInsets.all(Units.kStandardPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _getHeader(context),
              _getTags(context),
              _getUsageBar(context),
              _getFreeSpace(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _getHeader(BuildContext context) {
    return Row(
      children: [
        _getIcon(context),
        _getLabel(context),
        Checkbox(value: selected, onChanged: (v) => onChanged(v ?? false)),
      ],
    );
  }

  Widget _getIcon(BuildContext context) {
    return Icon(
      switch (drive.mediaType) {
        MediaType.removable => Icons.usb,
        MediaType.hdd => Icons.album_outlined,
        _ => Icons.storage,
      },
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    );
  }

  Widget _getLabel(BuildContext context) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.only(left: Units.kSPadding),
        child: Text(
          drive.label,
          style: TextStyles.titleMedium(context),
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }

  Widget _getTags(BuildContext context) {
    final s = S.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: Units.kSPadding),
      child: Wrap(
        spacing: Units.kChipSpacing,
        runSpacing: Units.kXSPadding,
        children: [
          if (drive.isSystem)
            InfoChip(s.labelSystem, color: AppColors.royalBlue),
          MediaChip(drive.mediaType),
          if (drive.health == DriveHealth.warning ||
              drive.health == DriveHealth.unhealthy)
            InfoChip(
              drive.health == DriveHealth.warning
                  ? s.labelHealthWarning
                  : s.labelUnhealthy,
              color: AppColors.crimson,
              icon: Icons.warning_amber,
            ),
        ],
      ),
    );
  }

  Widget _getUsageBar(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fraction = drive.usedFraction;
    return Padding(
      padding: const EdgeInsets.only(top: Units.kMPadding),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(Units.kBarBorderRadius),
        child: LinearProgressIndicator(
          value: fraction,
          minHeight: Units.kUsageBarHeight,
          color: fraction > 0.9
              ? scheme.error
              : fraction > 0.75
              ? AppColors.orange
              : scheme.primary,
          backgroundColor: scheme.surfaceContainerHighest,
        ),
      ),
    );
  }

  Widget _getFreeSpace(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: Units.kSPadding),
      child: Text(
        S
            .of(context)
            .labelFreeOf(
              formatBytes(drive.freeBytes),
              formatBytes(drive.totalBytes),
            ),
        style: TextStyles.bodySmall(context)?.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
