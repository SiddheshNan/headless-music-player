import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';

import '../providers/player_providers.dart';
import '../utils/formatters.dart';
import '../widgets/brand_logo.dart';

class QueueTab extends ConsumerWidget {
  const QueueTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final viewState = ref.watch(playerControllerProvider);
    final controller = ref.read(playerControllerProvider.notifier);
    final colors = context.theme.colors;
    final typography = context.theme.typography;

    final queue = viewState.queue;
    final entries = queue.entries;
    final isPlaying = viewState.player?.isPlaying ?? false;

    Future<void> run(Future<void> Function() fn) async {
      try {
        await fn();
      } catch (e) {
        if (context.mounted) showPlayerToast(context, e.toString(), isError: true);
      }
    }

    if (entries.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: FCard(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(FLucideIcons.listMusic, size: 34, color: colors.mutedForeground.withValues(alpha: 0.45)),
                  const SizedBox(height: 12),
                  Text(
                    'The queue is empty',
                    style: typography.body.md.copyWith(color: colors.foreground, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Play something from the library, or queue all of it.',
                    textAlign: TextAlign.center,
                    style: typography.body.sm.copyWith(color: colors.mutedForeground),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      FButton(
                        size: FButtonSizeVariant.sm,
                        mainAxisSize: MainAxisSize.min,
                        prefix: const Icon(FLucideIcons.play, size: 15),
                        onPress: () => run(() => controller.playAll(shuffle: false)),
                        child: const Text('Play all'),
                      ),
                      const SizedBox(width: 8),
                      FButton(
                        variant: FButtonVariant.secondary,
                        size: FButtonSizeVariant.sm,
                        mainAxisSize: MainAxisSize.min,
                        prefix: const Icon(FLucideIcons.shuffle, size: 15),
                        onPress: () => run(() => controller.playAll(shuffle: true)),
                        child: const Text('Shuffle'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final countLabel = '${entries.length} track${entries.length == 1 ? '' : 's'}${queue.shuffle ? ' · shuffled' : ''}';

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 12, 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                countLabel,
                style: typography.body.sm.copyWith(color: colors.mutedForeground),
              ),
              FButton(
                variant: FButtonVariant.ghost,
                size: FButtonSizeVariant.sm,
                mainAxisSize: MainAxisSize.min,
                prefix: Icon(FLucideIcons.trash2, size: 15, color: colors.mutedForeground),
                onPress: () => run(controller.clearQueue),
                child: Text('Clear', style: TextStyle(color: colors.mutedForeground)),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
            itemCount: entries.length,
            itemBuilder: (context, index) {
              final entry = entries[index];
              final track = entry.track;
              final isCurrent = entry.id == queue.currentEntryId;
              final coverUrl = controller.resolveCoverUrl(track?.coverUrl);

              return Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: FTappable(
                  onPress: () => run(() => controller.playEntry(entry.id)),
                  builder: (_, variants, _) {
                    final pressed = variants.contains(FTappableVariant.pressed);
                    final bgColor = isCurrent
                        ? colors.primary.withValues(alpha: 0.11)
                        : pressed
                            ? colors.card
                            : const Color(0x00000000);

                    return Container(
                      decoration: BoxDecoration(
                        color: bgColor,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 24,
                            child: Center(
                              child: isCurrent
                                  ? EqualizerBars(isPlaying: isPlaying, size: 14)
                                  : Text(
                                      '${index + 1}',
                                      style: typography.body.xs.copyWith(
                                        color: colors.mutedForeground.withValues(alpha: 0.7),
                                        fontFeatures: const [FontFeature.tabularFigures()],
                                      ),
                                    ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          CoverArtwork(coverUrl: coverUrl, size: 42, radius: 8, iconSize: 18),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  track?.title ?? entry.trackId,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: typography.body.sm.copyWith(
                                    color: track == null
                                        ? colors.mutedForeground
                                        : isCurrent
                                            ? colors.primary
                                            : colors.foreground,
                                    fontWeight: isCurrent ? FontWeight.w600 : FontWeight.w500,
                                    decoration: track == null ? TextDecoration.lineThrough : null,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  track != null ? track.displayArtist : 'Missing file, will be skipped',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: typography.body.xs.copyWith(
                                    color: track == null ? colors.destructive : colors.mutedForeground,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (track != null) ...[
                            const SizedBox(width: 8),
                            Text(
                              formatMmSs(track.durationMs),
                              style: typography.body.xs.copyWith(
                                color: colors.mutedForeground.withValues(alpha: 0.75),
                                fontFeatures: const [FontFeature.tabularFigures()],
                              ),
                            ),
                          ],
                          const SizedBox(width: 4),
                          FButton.icon(
                            variant: FButtonVariant.ghost,
                            size: FButtonSizeVariant.xs,
                            onPress: () => run(() => controller.removeFromQueue(entry.id)),
                            child: Icon(FLucideIcons.x, size: 15, color: colors.mutedForeground),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
