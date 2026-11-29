import 'package:audio_service/audio_service.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart' show MaterialApp, ThemeMode;
import 'package:shared_preferences/shared_preferences.dart';

import 'providers/player_providers.dart';
import 'screens/connect_screen.dart';
import 'screens/home_screen.dart';
import 'services/remote_audio_handler.dart';
import 'theme/player_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final prefs = await SharedPreferences.getInstance();
  final handler = await AudioService.init(
    builder: RemoteAudioHandler.new,
    config: const AudioServiceConfig(
      androidNotificationChannelId: 'com.headlessplayer.channel.playback',
      androidNotificationChannelName: 'Headless Player Controls',
      androidNotificationChannelDescription: 'Remote playback controls for your Raspberry Pi music player',
      androidNotificationIcon: 'drawable/ic_stat_player',
      androidNotificationOngoing: false,
      androidStopForegroundOnPause: false,
      androidShowNotificationBadge: false,
    ),
  );

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        audioHandlerProvider.overrideWithValue(handler),
      ],
      child: const HeadlessPlayerApp(),
    ),
  );
}

class HeadlessPlayerApp extends ConsumerWidget {
  const HeadlessPlayerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final serverConfig = ref.watch(serverConfigProvider);

    final darkTheme = buildPlayerTheme(Brightness.dark);
    final lightTheme = buildPlayerTheme(Brightness.light);

    final platformBrightness = MediaQuery.platformBrightnessOf(context);
    final activeForuiTheme = switch (themeMode) {
      ThemeMode.light => lightTheme,
      ThemeMode.dark => darkTheme,
      ThemeMode.system => platformBrightness == Brightness.dark ? darkTheme : lightTheme,
    };

    return MaterialApp(
      title: 'Headless Player',
      debugShowCheckedModeBanner: false,
      localizationsDelegates: FLocalizations.localizationsDelegates,
      supportedLocales: FLocalizations.supportedLocales,
      theme: lightTheme.toApproximateMaterialTheme(),
      darkTheme: darkTheme.toApproximateMaterialTheme(),
      themeMode: themeMode,
      builder: (context, child) => FTheme(
        data: activeForuiTheme,
        child: FToaster(child: child ?? const SizedBox.shrink()),
      ),
      home: serverConfig.isConfigured ? const HomeScreen() : const ConnectScreen(),
    );
  }
}
