import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';

import '../providers/player_providers.dart';
import '../theme/player_theme.dart';
import '../widgets/brand_logo.dart';
import '../widgets/mini_player.dart';
import 'library_tab.dart';
import 'player_tab.dart';
import 'queue_tab.dart';
import 'settings_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> with WidgetsBindingObserver {
  int _tabIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final active = state == AppLifecycleState.resumed;
    ref.read(playerControllerProvider.notifier).setForeground(active);
  }

  Future<void> _rescan() async {
    try {
      final res = await ref.read(playerControllerProvider.notifier).rescanLibrary();
      if (mounted) {
        showPlayerToast(
          context,
          'Library rescanned: ${res.total} tracks (${res.added} new, ${res.removed} removed)',
        );
      }
    } catch (e) {
      if (mounted) showPlayerToast(context, e.toString(), isError: true);
    }
  }

  void _openSettings() {
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        pageBuilder: (_, _, _) => const SettingsScreen(),
        transitionsBuilder: (_, animation, _, child) => FadeTransition(
          opacity: animation,
          child: child,
        ),
        transitionDuration: const Duration(milliseconds: 180),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewState = ref.watch(playerControllerProvider);
    final colors = context.theme.colors;
    final typography = context.theme.typography;
    final queueCount = viewState.queue.entries.length;
    final libraryCount = viewState.library.tracks.length;

    return FScaffold(
      childPad: false,
      header: FHeader(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const BrandLogo(size: 26),
            const SizedBox(width: 10),
            Text(
              'Headless Player',
              style: typography.body.md.copyWith(
                color: colors.foreground,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.2,
              ),
            ),
            if (viewState.isReconnecting) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: PlayerPalette.darkWarning.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: PlayerPalette.darkWarning,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      'Offline',
                      style: typography.body.xs.copyWith(
                        color: PlayerPalette.darkWarning,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
        suffixes: [
          FHeaderAction(
            icon: viewState.isRescanning
                ? const SizedBox.square(dimension: 18, child: FCircularProgress())
                : const Icon(FLucideIcons.refreshCw),
            onPress: viewState.isRescanning ? null : _rescan,
          ),
          FHeaderAction(
            icon: const Icon(FLucideIcons.settings),
            onPress: _openSettings,
          ),
        ],
      ),
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_tabIndex != 0) MiniPlayer(onExpand: () => setState(() => _tabIndex = 0)),
          FBottomNavigationBar(
            index: _tabIndex,
            onChange: (index) => setState(() => _tabIndex = index),
            children: [
              const FBottomNavigationBarItem(
                icon: Icon(FLucideIcons.disc3),
                label: Text('Player'),
              ),
              FBottomNavigationBarItem(
                icon: const Icon(FLucideIcons.listMusic),
                label: Text(queueCount > 0 ? 'Queue ($queueCount)' : 'Queue'),
              ),
              FBottomNavigationBarItem(
                icon: const Icon(FLucideIcons.library),
                label: Text(libraryCount > 0 ? 'Library ($libraryCount)' : 'Library'),
              ),
            ],
          ),
        ],
      ),
      child: IndexedStack(
        index: _tabIndex,
        children: const [
          PlayerTab(),
          QueueTab(),
          LibraryTab(),
        ],
      ),
    );
  }
}
