import 'package:flutter/material.dart';
import 'package:pruno/generated/l10n.dart';
import 'package:pruno/src/core/app_constants.dart';
import 'package:pruno/src/data/model/models.dart';
import 'package:pruno/src/presentation/core/theme/colors.dart';
import 'package:pruno/src/presentation/core/theme/text_styles.dart';

class InfoChip extends StatelessWidget {
  const InfoChip(this.label, {super.key, required this.color, this.icon});

  final String label;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: Units.kSPadding,
        vertical: Units.kXXSPadding,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(Units.kChipBorderRadius),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) _getIcon(context),
          _getLabel(context),
        ],
      ),
    );
  }

  Widget _getIcon(BuildContext context) {
    return Icon(icon, size: Units.kAppIconSizeExtraSmall, color: color);
  }

  Widget _getLabel(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(left: icon != null ? Units.kXSPadding : 0),
      child: Text(
        label,
        style: TextStyles.labelSmall(context)?.copyWith(color: color),
      ),
    );
  }
}

class RiskChip extends StatelessWidget {
  const RiskChip(this.risk, {super.key});

  final Risk risk;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return switch (risk) {
      Risk.safe => InfoChip(s.labelRiskSafe, color: AppColors.forestGreen),
      Risk.moderate => InfoChip(s.labelRiskModerate, color: AppColors.amber),
      Risk.advanced => InfoChip(s.labelRiskAdvanced, color: AppColors.crimson),
    };
  }
}

/// The SSD / HDD / Removable chip of a drive, if its type is known.
class MediaChip extends StatelessWidget {
  const MediaChip(this.mediaType, {super.key});

  final MediaType mediaType;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return switch (mediaType) {
      MediaType.ssd => InfoChip(s.labelSsd, color: AppColors.teal),
      MediaType.hdd => InfoChip(s.labelHdd, color: AppColors.violet),
      MediaType.removable => InfoChip(s.labelRemovable, color: AppColors.slate),
      MediaType.unknown => const SizedBox.shrink(),
    };
  }
}
