import 'package:flutter/material.dart';

import 'package:pruno/src/data/model/models.dart';

class InfoChip extends StatelessWidget {
  const InfoChip(this.label, {super.key, required this.color, this.icon});

  final String label;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(6),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
        ],
        Text(label, style: Theme.of(context).textTheme.labelSmall?.copyWith(color: color)),
      ],
    ),
  );
}

class RiskChip extends StatelessWidget {
  const RiskChip(this.risk, {super.key});
  final Risk risk;

  @override
  Widget build(BuildContext context) => switch (risk) {
    Risk.safe => const InfoChip('Safe', color: Color(0xFF15803D)),
    Risk.moderate => const InfoChip('Re-downloads', color: Color(0xFFB45309)),
    Risk.advanced => const InfoChip('Advanced', color: Color(0xFFB91C1C)),
  };
}
