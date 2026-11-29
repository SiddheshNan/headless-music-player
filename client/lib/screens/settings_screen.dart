import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;

import '../providers/player_providers.dart';
import '../widgets/brand_logo.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  Timer? _analysisPoll;
  bool _loading = true;
  bool _refreshingOutputs = false;

  @override
  void initState() {
    super.initState();
    _load();
    _analysisPoll = Timer.periodic(const Duration(seconds: 2), (_) {
      final settings = ref.read(playerControllerProvider).settings;
      if (settings != null && (settings.analysisRunning || settings.analyzedCount < settings.totalTracks)) {
        ref.read(playerControllerProvider.notifier).loadSettingsAndOutputs();
      }
    });
  }

  @override
  void dispose() {
    _analysisPoll?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      await ref.read(playerControllerProvider.notifier).loadSettingsAndOutputs();
    } catch (e) {
      if (mounted) showPlayerToast(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _update(Future<void> Function() fn) async {
    try {
      await fn();
    } catch (e) {
      if (mounted) showPlayerToast(context, e.toString(), isError: true);
    }
  }

  Future<void> _refreshOutputs(PlayerController controller) async {
    if (_refreshingOutputs) return;
    setState(() => _refreshingOutputs = true);
    try {
      await controller.refreshAudioOutputs();
      if (mounted) showPlayerToast(context, 'Output devices refreshed');
    } catch (e) {
      if (mounted) showPlayerToast(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _refreshingOutputs = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewState = ref.watch(playerControllerProvider);
    final serverConfig = ref.watch(serverConfigProvider);
    final themeMode = ref.watch(themeModeProvider);
    final controller = ref.read(playerControllerProvider.notifier);

    final colors = context.theme.colors;
    final typography = context.theme.typography;
    final settings = viewState.settings;
    final outputs = viewState.audioOutputs;

    const noPadDivider = FDivider(style: .delta(padding: .value(EdgeInsets.zero)));

    return FScaffold(
      header: FHeader.nested(
        title: const Text('Settings'),
        prefixes: [
          FHeaderAction.back(onPress: () => Navigator.of(context).pop()),
        ],
      ),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          // ---------- Connection & App ----------
          const _SectionTitle('Connection & Appearance'),
          FCard(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Icon(FLucideIcons.server, size: 18, color: colors.primary),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Connected Player',
                              style: typography.body.sm.copyWith(
                                color: colors.foreground,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              serverConfig.activeUrl ?? 'Not connected',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: typography.body.xs.copyWith(color: colors.mutedForeground),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      FButton(
                        variant: FButtonVariant.outline,
                        size: FButtonSizeVariant.sm,
                        mainAxisSize: MainAxisSize.min,
                        onPress: () async {
                          Navigator.of(context).pop();
                          await controller.disconnect();
                        },
                        child: const Text('Switch'),
                      ),
                    ],
                  ),
                ),
                noPadDivider,
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(FLucideIcons.palette, size: 18, color: colors.primary),
                          const SizedBox(width: 12),
                          Text(
                            'Theme',
                            style: typography.body.sm.copyWith(
                              color: colors.foreground,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (final (mode, label) in const [
                            (ThemeMode.dark, 'Dark'),
                            (ThemeMode.light, 'Light'),
                            (ThemeMode.system, 'Auto'),
                          ])
                            Padding(
                              padding: const EdgeInsets.only(left: 6),
                              child: FButton(
                                variant: themeMode == mode ? FButtonVariant.primary : FButtonVariant.secondary,
                                size: FButtonSizeVariant.xs,
                                mainAxisSize: MainAxisSize.min,
                                onPress: () => ref.read(themeModeProvider.notifier).setMode(mode),
                                child: Text(label),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),
          const _SectionTitle('Sound'),
          if (_loading && settings == null)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Center(child: FCircularProgress()),
            )
          else if (settings != null) ...[
            FCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Audio Output Device
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Icon(FLucideIcons.speaker, size: 18, color: colors.primary),
                                const SizedBox(width: 10),
                                Text(
                                  'Audio output',
                                  style: typography.body.sm.copyWith(
                                    color: colors.foreground,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                            FButton.icon(
                              variant: FButtonVariant.ghost,
                              size: FButtonSizeVariant.xs,
                              onPress: _refreshingOutputs ? null : () => _refreshOutputs(controller),
                              child: Icon(FLucideIcons.refreshCw, size: 15, color: colors.mutedForeground),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Select the playback audio device.',
                          style: typography.body.xs.copyWith(color: colors.mutedForeground),
                        ),
                        const SizedBox(height: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _OutputOption(
                              label: 'System default',
                              selected: (outputs?.selected ?? settings.audioOutput) == null,
                              onTap: () => _update(() => controller.updateSettings(sendOutput: true, output: null)),
                            ),
                            for (final device in outputs?.devices ?? const <String>[]) ...[
                              const SizedBox(height: 8),
                              _OutputOption(
                                label: device.replaceAll('\n', ' · '),
                                selected: (outputs?.selected ?? settings.audioOutput) == device,
                                onTap: () => _update(() => controller.updateSettings(sendOutput: true, output: device)),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                  noPadDivider,

                  // Volume normalization switch
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(FLucideIcons.audioWaveform, size: 18, color: colors.primary),
                                  const SizedBox(width: 10),
                                  Text(
                                    'Volume normalization',
                                    style: typography.body.sm.copyWith(
                                      color: colors.foreground,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Evens out loudness across tracks automatically.',
                                style: typography.body.xs.copyWith(color: colors.mutedForeground),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        FSwitch(
                          value: settings.normalize,
                          onChange: (value) => _update(() => controller.updateSettings(normalize: value)),
                        ),
                      ],
                    ),
                  ),
                  noPadDivider,

                  // Target loudness
                  Opacity(
                    opacity: settings.normalize ? 1.0 : 0.45,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Target loudness',
                            style: typography.body.sm.copyWith(
                              color: colors.foreground,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              for (final name in settings.loudnessTargets.keys)
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.only(right: 6),
                                    child: FButton(
                                      variant: settings.loudnessTarget == name
                                          ? FButtonVariant.primary
                                          : FButtonVariant.secondary,
                                      size: FButtonSizeVariant.sm,
                                      onPress: settings.normalize
                                          ? () => _update(() => controller.updateSettings(loudnessTarget: name))
                                          : null,
                                      child: Text('${name[0].toUpperCase()}${name.substring(1)}'),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  noPadDivider,

                  // Song analysis progress
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Song analysis',
                                style: typography.body.sm.copyWith(
                                  color: colors.foreground,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                settings.totalTracks == 0
                                    ? 'No songs yet.'
                                    : settings.analyzedCount >= settings.totalTracks
                                        ? 'All ${settings.totalTracks} songs measured.'
                                        : 'Measuring: ${settings.analyzedCount} of ${settings.totalTracks} songs.',
                                style: typography.body.xs.copyWith(color: colors.mutedForeground),
                              ),
                            ],
                          ),
                        ),
                        if (settings.totalTracks > 0 && settings.analyzedCount >= settings.totalTracks)
                          Icon(FLucideIcons.check, size: 18, color: colors.primary)
                        else if (settings.totalTracks > 0)
                          const SizedBox.square(dimension: 18, child: FCircularProgress()),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),
            const _SectionTitle('About Player'),
            FCard(
              child: Column(
                children: [
                  _InfoRow(label: 'Player version', value: settings.version),
                  noPadDivider,
                  _InfoRow(label: 'Tracks indexed', value: '${settings.totalTracks}'),
                  noPadDivider,
                  _InfoRow(label: 'Music folder', value: settings.musicDir),
                  noPadDivider,
                  _InfoRow(
                    label: 'Audio status',
                    value: settings.audioAvailable ? 'Ready · mono' : (settings.audioError ?? 'Unavailable'),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;

  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final typography = context.theme.typography;
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        text.toUpperCase(),
        style: typography.body.xs.copyWith(
          color: colors.mutedForeground,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.9,
        ),
      ),
    );
  }
}

class _OutputOption extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _OutputOption({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final typography = context.theme.typography;

    return FTappable(
      onPress: onTap,
      builder: (_, variants, _) {
        final pressed = variants.contains(FTappableVariant.pressed);
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: selected
                ? colors.primary.withValues(alpha: 0.14)
                : (pressed ? colors.secondary.withValues(alpha: 0.7) : colors.secondary.withValues(alpha: 0.45)),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? colors.primary : colors.border,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: typography.body.sm.copyWith(
                    color: selected ? colors.primary : colors.foreground,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ),
              if (selected) ...[
                const SizedBox(width: 8),
                Icon(FLucideIcons.check, size: 16, color: colors.primary),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final typography = context.theme.typography;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: typography.body.sm.copyWith(color: colors.mutedForeground)),
          const SizedBox(width: 16),
          Flexible(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.right,
              style: typography.body.sm.copyWith(
                color: colors.foreground,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
