import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';

import '../providers/player_providers.dart';
import '../utils/formatters.dart';
import '../widgets/brand_logo.dart';

class LibraryTab extends ConsumerStatefulWidget {
  const LibraryTab({super.key});

  @override
  ConsumerState<LibraryTab> createState() => _LibraryTabState();
}

class _LibraryTabState extends ConsumerState<LibraryTab> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      if (_searchController.text != _query) {
        setState(() => _query = _searchController.text);
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() fn, {String? successToast}) async {
    try {
      await fn();
      if (mounted && successToast != null) {
        showPlayerToast(context, successToast);
      }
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

    final tracks = viewState.library.tracks;
    final currentTrackId = viewState.player?.current?.track?.id;

    final tokens = _query.toLowerCase().split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList(growable: false);
    final filtered = tokens.isEmpty
        ? tracks
        : tracks.where((track) => tokens.every(track.searchText.contains)).toList(growable: false);

    if (tracks.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: FCard(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(FLucideIcons.music, size: 34, color: colors.mutedForeground.withValues(alpha: 0.45)),
                  const SizedBox(height: 12),
                  Text(
                    'No music found',
                    style: typography.body.md.copyWith(color: colors.foreground, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Add .mp3, .flac, .ogg, or .wav files to the player’s music folder, then rescan.',
                    textAlign: TextAlign.center,
                    style: typography.body.sm.copyWith(color: colors.mutedForeground),
                  ),
                  const SizedBox(height: 18),
                  FButton(
                    size: FButtonSizeVariant.sm,
                    mainAxisSize: MainAxisSize.min,
                    prefix: const Icon(FLucideIcons.refreshCw, size: 15),
                    onPress: viewState.isRescanning
                        ? null
                        : () => _run(() async {
                            final res = await controller.rescanLibrary();
                            if (context.mounted) {
                              showPlayerToast(
                                context,
                                'Rescanned: ${res.total} tracks (${res.added} new, ${res.removed} removed)',
                              );
                            }
                          }),
                    child: const Text('Rescan library'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
          child: Column(
            children: [
              FTextField(
                control: FTextFieldControl.managed(controller: _searchController),
                hint: 'Search ${tracks.length} tracks',
                size: FTextFieldSizeVariant.sm,
                prefixBuilder: (_, _, _) => Padding(
                  padding: const EdgeInsets.only(left: 10, right: 6),
                  child: Icon(FLucideIcons.search, size: 16, color: colors.mutedForeground),
                ),
                clearable: (val) => val.text.isNotEmpty,
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: FButton(
                      size: FButtonSizeVariant.sm,
                      prefix: const Icon(FLucideIcons.play, size: 15),
                      onPress: () => _run(() => controller.playAll(shuffle: false)),
                      child: const Text('Play all'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FButton(
                      variant: FButtonVariant.secondary,
                      size: FButtonSizeVariant.sm,
                      prefix: const Icon(FLucideIcons.shuffle, size: 15),
                      onPress: () => _run(() => controller.playAll(shuffle: true)),
                      child: const Text('Shuffle'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? Center(
                  child: Text(
                    'No tracks match your search.',
                    style: typography.body.sm.copyWith(color: colors.mutedForeground),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final track = filtered[index];
                    final isCurrent = track.id == currentTrackId;
                    final coverUrl = controller.resolveCoverUrl(track.coverUrl);

                    final subtitle = (track.album != null && track.album!.isNotEmpty && track.album != track.title)
                        ? '${track.displayArtist} · ${track.album}'
                        : track.displayArtist;

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: FTappable(
                        onPress: () => _run(() => controller.playTrack(track.id)),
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
                                CoverArtwork(coverUrl: coverUrl, size: 44, radius: 8, iconSize: 18),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        track.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: typography.body.sm.copyWith(
                                          color: isCurrent ? colors.primary : colors.foreground,
                                          fontWeight: isCurrent ? FontWeight.w600 : FontWeight.w500,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        subtitle,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: typography.body.xs.copyWith(color: colors.mutedForeground),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  formatMmSs(track.durationMs),
                                  style: typography.body.xs.copyWith(
                                    color: colors.mutedForeground.withValues(alpha: 0.75),
                                    fontFeatures: const [FontFeature.tabularFigures()],
                                  ),
                                ),
                                const SizedBox(width: 2),
                                FButton.icon(
                                  variant: FButtonVariant.ghost,
                                  size: FButtonSizeVariant.xs,
                                  onPress: () => _run(
                                    () => controller.addToQueue(track.id, playNext: true),
                                    successToast: 'Playing next',
                                  ),
                                  child: Icon(FLucideIcons.listStart, size: 16, color: colors.mutedForeground),
                                ),
                                FButton.icon(
                                  variant: FButtonVariant.ghost,
                                  size: FButtonSizeVariant.xs,
                                  onPress: () => _run(
                                    () => controller.addToQueue(track.id, playNext: false),
                                    successToast: 'Added to the queue',
                                  ),
                                  child: Icon(FLucideIcons.listPlus, size: 16, color: colors.mutedForeground),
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
