import 'package:flutter/material.dart';
import 'package:pruno/src/data/fs/space_analyzer.dart';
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

  @override
  Widget build(BuildContext context) {
    final visible = nodes.where((n) => n.size > 0).toList();
    return LayoutBuilder(builder: (context, constraints) {
      final bounds = Offset.zero & constraints.biggest;
      final rects = squarify([for (final n in visible) n.size.toDouble()], bounds);
      return Stack(children: [
        for (var i = 0; i < visible.length; i++)
          if (rects[i].width >= 2 && rects[i].height >= 2)
            Positioned.fromRect(
              rect: rects[i],
              child: _Tile(
                node: visible[i],
                onOpen: onOpen,
                onSecondary: onSecondary,
              ),
            ),
      ]);
    });
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.node, required this.onOpen, required this.onSecondary});

  final FolderNode node;
  final ValueChanged<FolderNode> onOpen;
  final void Function(FolderNode node, Offset globalPosition) onSecondary;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final (bg, fg) = node.isOther
        ? (scheme.surfaceContainerHighest, scheme.onSurfaceVariant)
        : node.isDir
            ? (scheme.primaryContainer, scheme.onPrimaryContainer)
            : (scheme.tertiaryContainer, scheme.onTertiaryContainer);

    return Padding(
      padding: const EdgeInsets.all(1.5),
      child: Tooltip(
        message: '${node.name}\n${formatBytes(node.size)}',
        waitDuration: const Duration(milliseconds: 400),
        child: Material(
          color: bg,
          borderRadius: BorderRadius.circular(6),
          child: InkWell(
            borderRadius: BorderRadius.circular(6),
            onTap: node.isDir && !node.isOther ? () => onOpen(node) : null,
            onSecondaryTapUp: node.isOther ? null : (d) => onSecondary(node, d.globalPosition),
            child: LayoutBuilder(builder: (context, c) {
              if (c.maxWidth < 56 || c.maxHeight < 30) return const SizedBox.expand();
              return Padding(
                padding: const EdgeInsets.all(6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      if (c.maxWidth > 90)
                        Padding(
                          padding: const EdgeInsets.only(right: 4),
                          child: Icon(
                            node.isDir ? Icons.folder : Icons.insert_drive_file_outlined,
                            size: 14,
                            color: fg,
                          ),
                        ),
                      Expanded(
                        child: Text(node.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.labelMedium?.copyWith(color: fg, fontWeight: FontWeight.w600)),
                      ),
                    ]),
                    if (c.maxHeight > 44)
                      Text(formatBytes(node.size), style: text.labelSmall?.copyWith(color: fg)),
                  ],
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
