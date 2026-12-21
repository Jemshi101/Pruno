import 'package:flutter/material.dart';
import 'package:pruno/src/core/app_constants.dart';
import 'package:pruno/src/data/fs/space_analyzer.dart';
import 'package:pruno/src/presentation/core/theme/text_styles.dart';
import 'package:pruno/src/presentation/widgets/treemap_layout.dart';
import 'package:pruno/src/utils/extensions.dart';

/// One level of a folder as tiles sized by disk usage.
class Treemap extends StatelessWidget {
  const Treemap({
    super.key,
    required this.nodes,
    required this.onOpen,
    required this.onSecondary,
  });

  final List<FolderNode> nodes;
  final ValueChanged<FolderNode> onOpen;
  final void Function(FolderNode node, Offset globalPosition) onSecondary;

  /// Tiles smaller than this show no text.
  static const _kMinTextWidth = 56.0;
  static const _kMinTextHeight = 30.0;
  static const _kMinIconWidth = 90.0;
  static const _kMinSizeHeight = 44.0;
  static const _kTileGap = 1.5;
  static const _kTilePadding = 6.0;

  @override
  Widget build(BuildContext context) {
    final visible = nodes.where((n) => n.size > 0).toList();
    return LayoutBuilder(
      builder: (context, constraints) {
        final bounds = Offset.zero & constraints.biggest;
        final rects = squarify([
          for (final n in visible) n.size.toDouble(),
        ], bounds);
        return Stack(
          children: [
            for (var i = 0; i < visible.length; i++)
              if (rects[i].width >= 2 && rects[i].height >= 2)
                Positioned.fromRect(
                  rect: rects[i],
                  child: _getTile(context, visible[i]),
                ),
          ],
        );
      },
    );
  }

  Widget _getTile(BuildContext context, FolderNode node) {
    final scheme = Theme.of(context).colorScheme;
    final (bg, fg) = node.isOther
        ? (scheme.surfaceContainerHighest, scheme.onSurfaceVariant)
        : node.isDir
        ? (scheme.primaryContainer, scheme.onPrimaryContainer)
        : (scheme.tertiaryContainer, scheme.onTertiaryContainer);
    return Padding(
      padding: const EdgeInsets.all(_kTileGap),
      child: Tooltip(
        message: '${node.name}\n${formatBytes(node.size)}',
        waitDuration: const Duration(milliseconds: 400),
        child: Material(
          color: bg,
          borderRadius: BorderRadius.circular(Units.kChipBorderRadius),
          child: InkWell(
            borderRadius: BorderRadius.circular(Units.kChipBorderRadius),
            onTap: node.isDir && !node.isOther ? () => onOpen(node) : null,
            onSecondaryTapUp: node.isOther
                ? null
                : (d) => onSecondary(node, d.globalPosition),
            child: LayoutBuilder(
              builder: (context, c) => _getTileContent(context, node, fg, c),
            ),
          ),
        ),
      ),
    );
  }

  Widget _getTileContent(
    BuildContext context,
    FolderNode node,
    Color fg,
    BoxConstraints c,
  ) {
    if (c.maxWidth < _kMinTextWidth || c.maxHeight < _kMinTextHeight) {
      return const SizedBox.expand();
    }
    return Padding(
      padding: const EdgeInsets.all(_kTilePadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _getTileName(
            context,
            node,
            fg,
            showIcon: c.maxWidth > _kMinIconWidth,
          ),
          if (c.maxHeight > _kMinSizeHeight)
            Text(
              formatBytes(node.size),
              style: TextStyles.labelSmall(context)?.copyWith(color: fg),
            ),
        ],
      ),
    );
  }

  Widget _getTileName(
    BuildContext context,
    FolderNode node,
    Color fg, {
    required bool showIcon,
  }) {
    return Row(
      children: [
        if (showIcon)
          Padding(
            padding: const EdgeInsets.only(right: Units.kXSPadding),
            child: Icon(
              node.isDir ? Icons.folder : Icons.insert_drive_file_outlined,
              size: Units.kAppIconSizeExtraSmall + 2,
              color: fg,
            ),
          ),
        Expanded(
          child: Text(
            node.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyles.labelMedium(
              context,
            )?.copyWith(color: fg, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}
