import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';

import '../providers/player_providers.dart';
import '../utils/formatters.dart';
import '../widgets/brand_logo.dart';

class PlayerTab extends ConsumerStatefulWidget {
  const PlayerTab({super.key});

  @override
  ConsumerState<PlayerTab> createState() => _PlayerTabState();
}

class _PlayerTabState extends ConsumerState<PlayerTab> {
  Timer? _progressTimer;
  Timer? _volumeDebounce;
  double? _seekingFraction;
  double? _draggingVolume;

  @override
  void initState() {
    super.initState();
    _progressTimer = Timer.periodic(const Duration(milliseconds: 250), (_) {
      final player = ref.read(playerControllerProvider).player;
      if (mounted && _seekingFraction == null && player != null && player.isPlaying && player.audio.available) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _progressTimer?.cancel();
    _volumeDebounce?.cancel();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
    } catch (e) {
      if (mounted) showPlayerToast(context, e.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewState = ref.watch(playerControllerProvider);
    final controller = ref.read(playerControllerProvider.notifier);
    final colors = context.theme.colors;
    final typography = context.theme.typography;

    final player = viewState.player;
    if (player == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const FCircularProgress(),
              const SizedBox(height: 12),
              Text(
                viewState.connectionError ?? 'Connecting to player…',
                textAlign: TextAlign.center,
                style: typography.body.sm.copyWith(color: colors.mutedForeground),
              ),
            ],
          ),
        ),
      );
    }

    final current = player.current;
    final track = current?.track;
    final paused = !player.isPlaying;
    final durationMs = player.durationMs;
    final livePositionMs = viewState.interpolatedPositionMs(DateTime.now());

    final double seekFraction;
    final int displayedPosMs;
    if (_seekingFraction != null && durationMs > 0) {
      seekFraction = _seekingFraction!.clamp(0.0, 1.0);
      displayedPosMs = (seekFraction * durationMs).round();
    } else {
      displayedPosMs = livePositionMs;
      seekFraction = durationMs > 0 ? (livePositionMs / durationMs).clamp(0.0, 1.0) : 0.0;
    }

    final canSeek = current != null && !player.isStopped && durationMs > 0;
    final volumeValue = (_draggingVolume ?? player.volume).clamp(0.0, 1.0);
    final volumePct = (volumeValue * 100).round();
    final coverUrl = controller.resolveCoverUrl(track?.coverUrl);

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxArtSize = (constraints.maxWidth - 48).clamp(180.0, 320.0);

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!player.audio.available) ...[
                FAlert(
                  variant: FAlertVariant.destructive,
                  icon: const Icon(FLucideIcons.volumeX, size: 18),
                  title: const Text('Audio device unavailable'),
                  subtitle: Text('${player.audio.error ?? 'No output device'}. Retrying every few seconds.'),
                ),
                const SizedBox(height: 14),
              ],

              // Album Artwork + Track Meta Card
              FCard(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
                  child: Column(
                    children: [
                      // Cover Artwork
                      Center(
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 260),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(18),
                            boxShadow: player.isPlaying
                                ? [
                                    BoxShadow(
                                      color: colors.primary.withValues(alpha: 0.14),
                                      blurRadius: 28,
                                      offset: const Offset(0, 10),
                                    ),
                                  ]
                                : const [],
                          ),
                          child: CoverArtwork(
                            coverUrl: coverUrl,
                            size: maxArtSize,
                            radius: 16,
                            iconSize: 56,
                          ),
                        ),
                      ),
                      const SizedBox(height: 22),

                      // Title & Artist
                      Text(
                        track?.title ?? (current != null ? 'Missing file' : 'Nothing playing'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: typography.display.xl.copyWith(
                          color: colors.foreground,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        track != null
                            ? (track.album != null && track.album!.isNotEmpty && track.album != track.title
                                  ? '${track.displayArtist} · ${track.album}'
                                  : track.displayArtist)
                            : (current != null ? '' : 'Pick a track from the library'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: typography.body.sm.copyWith(color: colors.mutedForeground),
                      ),
                      const SizedBox(height: 20),

                      // Seek Slider
                      FSlider(
                        enabled: canSeek,
                        control: FSliderControl.liftedContinuous(
                          value: FSliderValue(max: seekFraction),
                          interaction: FSliderInteraction.tapAndSlideThumb,
                          onChange: (value) {
                            if (!canSeek) return;
                            setState(() => _seekingFraction = value.max);
                          },
                        ),
                        tooltipBuilder: (_, value) => Text(formatMmSs((value * durationMs).round())),
                        onEnd: (value) async {
                          if (!canSeek) return;
                          final fraction = (_seekingFraction ?? value.max).clamp(0.0, 1.0);
                          final targetMs = (fraction * durationMs).round();
                          setState(() => _seekingFraction = fraction);
                          await _run(() => controller.seek(targetMs));
                          if (mounted) setState(() => _seekingFraction = null);
                        },
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            formatMmSs(displayedPosMs),
                            style: typography.body.xs.copyWith(
                              color: colors.mutedForeground,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                          Text(
                            formatMmSs(durationMs),
                            style: typography.body.xs.copyWith(
                              color: colors.mutedForeground,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Transport Controls
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          FButton.icon(
                            variant: FButtonVariant.ghost,
                            size: FButtonSizeVariant.md,
                            onPress: () => _run(controller.toggleShuffle),
                            child: Icon(
                              FLucideIcons.shuffle,
                              size: 20,
                              color: player.shuffle ? colors.primary : colors.mutedForeground,
                            ),
                          ),
                          FButton.icon(
                            variant: FButtonVariant.ghost,
                            size: FButtonSizeVariant.lg,
                            onPress: () => _run(controller.prev),
                            child: Icon(
                              FLucideIcons.skipBack,
                              size: 24,
                              color: colors.foreground,
                            ),
                          ),
                          _PlayPauseButton(
                            paused: paused,
                            onPress: () => _run(controller.toggle),
                          ),
                          FButton.icon(
                            variant: FButtonVariant.ghost,
                            size: FButtonSizeVariant.lg,
                            onPress: () => _run(controller.next),
                            child: Icon(
                              FLucideIcons.skipForward,
                              size: 24,
                              color: colors.foreground,
                            ),
                          ),
                          FButton.icon(
                            variant: FButtonVariant.ghost,
                            size: FButtonSizeVariant.md,
                            onPress: () => _run(controller.cycleRepeat),
                            child: Icon(
                              player.repeat == 'one' ? FLucideIcons.repeat1 : FLucideIcons.repeat,
                              size: 20,
                              color: player.repeat == 'off' ? colors.mutedForeground : colors.primary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),

                      // Volume Row
                      Row(
                        children: [
                          FButton.icon(
                            variant: FButtonVariant.ghost,
                            size: FButtonSizeVariant.sm,
                            onPress: () => _run(controller.toggleMute),
                            child: Icon(
                              volumePct == 0 ? FLucideIcons.volumeX : FLucideIcons.volume2,
                              size: 18,
                              color: colors.mutedForeground,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: FSlider(
                              control: FSliderControl.liftedContinuous(
                                value: FSliderValue(max: volumeValue),
                                interaction: FSliderInteraction.tapAndSlideThumb,
                                onChange: (value) {
                                  setState(() => _draggingVolume = value.max);
                                  _volumeDebounce?.cancel();
                                  _volumeDebounce = Timer(
                                    const Duration(milliseconds: 110),
                                    () => _run(() => controller.setVolume(value.max)),
                                  );
                                },
                              ),
                              onEnd: (value) async {
                                _volumeDebounce?.cancel();
                                final targetVol = (_draggingVolume ?? value.max).clamp(0.0, 1.0);
                                setState(() => _draggingVolume = targetVol);
                                await _run(() => controller.setVolume(targetVol));
                                Future.delayed(const Duration(milliseconds: 250), () {
                                  if (mounted) setState(() => _draggingVolume = null);
                                });
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          SizedBox(
                            width: 38,
                            child: Text(
                              '$volumePct%',
                              textAlign: TextAlign.right,
                              style: typography.body.xs.copyWith(
                                color: colors.mutedForeground,
                                fontFeatures: const [FontFeature.tabularFigures()],
                              ),
                            ),
                          ),
                        ],
                      ),

                      if (player.normalization.enabled && current != null) ...[
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              FLucideIcons.audioWaveform,
                              size: 14,
                              color: colors.mutedForeground.withValues(alpha: 0.75),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              player.normalization.label,
                              style: typography.body.xs.copyWith(
                                color: colors.mutedForeground.withValues(alpha: 0.8),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _PlayPauseButton extends StatelessWidget {
  final bool paused;
  final VoidCallback onPress;

  const _PlayPauseButton({required this.paused, required this.onPress});

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    return FTappable(
      onPress: onPress,
      builder: (_, variants, _) {
        final pressed = variants.contains(FTappableVariant.pressed);
        return AnimatedScale(
          scale: pressed ? 0.94 : 1.0,
          duration: const Duration(milliseconds: 90),
          child: Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: colors.primary,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: colors.primary.withValues(alpha: 0.25),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Center(
              child: Padding(
                padding: EdgeInsets.only(left: paused ? 2 : 0),
                child: Icon(
                  paused ? FLucideIcons.play : FLucideIcons.pause,
                  size: 26,
                  color: colors.primaryForeground,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
