import 'package:flutter/material.dart';
import 'package:pruno/src/data/model/models.dart';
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
    final text = Theme.of(context).textTheme;
    final fraction = drive.usedFraction;
    final barColor = fraction > 0.9
        ? scheme.error
        : fraction > 0.75
            ? const Color(0xFFD97706)
            : scheme.primary;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: selected ? scheme.primary : scheme.outlineVariant,
          width: selected ? 2 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => onChanged(!selected),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(_icon, color: scheme.onSurfaceVariant),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(drive.label, style: text.titleMedium, overflow: TextOverflow.ellipsis),
                  ),
                  Checkbox(value: selected, onChanged: (v) => onChanged(v ?? false)),
                ],
              ),
              const SizedBox(height: 8),
              _getTags(),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: fraction,
                  minHeight: 8,
                  color: barColor,
                  backgroundColor: scheme.surfaceContainerHighest,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${formatBytes(drive.freeBytes)} free of ${formatBytes(drive.totalBytes)}',
                style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData get _icon => switch (drive.mediaType) {
    MediaType.removable => Icons.usb,
    MediaType.hdd => Icons.album_outlined,
    _ => Icons.storage,
  };

  Widget _getTags() => Wrap(
    spacing: 6,
    runSpacing: 4,
    children: [
      if (drive.isSystem) const InfoChip('System', color: Color(0xFF1D4ED8)),
      switch (drive.mediaType) {
        MediaType.ssd => const InfoChip('SSD', color: Color(0xFF0F766E)),
        MediaType.hdd => const InfoChip('HDD', color: Color(0xFF6D28D9)),
        MediaType.removable => const InfoChip('Removable', color: Color(0xFF475569)),
        MediaType.unknown => const SizedBox.shrink(),
      },
      if (drive.health == DriveHealth.warning || drive.health == DriveHealth.unhealthy)
        InfoChip(
          drive.health == DriveHealth.warning ? 'Health warning' : 'Unhealthy',
          color: const Color(0xFFB91C1C),
          icon: Icons.warning_amber,
        ),
    ],
  );
}
