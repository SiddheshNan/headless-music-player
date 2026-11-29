import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';

import '../providers/player_providers.dart';
import 'brand_logo.dart';

/// Sleek mini-player docked above the bottom navigation when browsing Queue or Library.
class MiniPlayer extends ConsumerWidget {
  final VoidCallback onExpand;

  const MiniPlayer({super.key, required this.onExpand});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final viewState = ref.watch(playerControllerProvider);
    final player = viewState.player;
    final track = player?.current?.track;
    if (player == null || player.current == null) {
      return const SizedBox.shrink();
    }

    final controller = ref.read(playerControllerProvider.notifier);
    final colors = context.theme.colors;
    final typography = context.theme.typography;
    final coverUrl = controller.resolveCoverUrl(track?.coverUrl);
    final paused = !player.isPlaying;

    final progress = player.durationMs > 0
        ? (viewState.interpolatedPositionMs(DateTime.now()) / player.durationMs).clamp(0.0, 1.0)
        : 0.0;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: GestureDetector(
        onTap: onExpand,
        child: Container(
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: colors.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Hairline progress indicator
              SizedBox(
                height: 2,
                width: double.infinity,
                child: FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: progress,
                  child: ColoredBox(color: colors.primary),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 8, 8),
                child: Row(
                  children: [
                    CoverArtwork(coverUrl: coverUrl, size: 42, radius: 8, iconSize: 18),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            track?.title ?? 'Missing file',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: typography.body.sm.copyWith(
                              color: colors.foreground,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            track?.displayArtist ?? 'Unavailable',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: typography.body.xs.copyWith(color: colors.mutedForeground),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    FButton.icon(
                      variant: FButtonVariant.ghost,
                      size: FButtonSizeVariant.sm,
                      onPress: () async {
                        try {
                          await controller.toggle();
                        } catch (e) {
                          if (context.mounted) showPlayerToast(context, e.toString(), isError: true);
                        }
                      },
                      child: Icon(
                        paused ? FLucideIcons.play : FLucideIcons.pause,
                        size: 18,
                        color: colors.foreground,
                      ),
                    ),
                    FButton.icon(
                      variant: FButtonVariant.ghost,
                      size: FButtonSizeVariant.sm,
                      onPress: () async {
                        try {
                          await controller.next();
                        } catch (e) {
                          if (context.mounted) showPlayerToast(context, e.toString(), isError: true);
                        }
                      },
                      child: Icon(
                        FLucideIcons.skipForward,
                        size: 18,
                        color: colors.foreground,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
