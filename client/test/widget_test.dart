import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart' show MaterialApp;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:headless_player_client/models/player_models.dart';
import 'package:headless_player_client/providers/player_providers.dart';
import 'package:headless_player_client/screens/connect_screen.dart';
import 'package:headless_player_client/services/remote_audio_handler.dart';
import 'package:headless_player_client/theme/player_theme.dart';
import 'package:headless_player_client/utils/formatters.dart';

void main() {
  test('formatMmSs formats seconds, minutes, and hours', () {
    expect(formatMmSs(0), '0:00');
    expect(formatMmSs(65000), '1:05');
    expect(formatMmSs(3661000), '1:01:01');
  });

  test('normalizeServerUrl normalizes host, port, and scheme', () {
    expect(normalizeServerUrl('192.168.1.42'), 'http://192.168.1.42:8000');
    expect(normalizeServerUrl('192.168.1.42:9000'), 'http://192.168.1.42:9000');
    expect(normalizeServerUrl('http://raspberrypi.local:8000/'), 'http://raspberrypi.local:8000');
    expect(normalizeServerUrl('https://music.home.arpa/'), 'https://music.home.arpa');
    expect(normalizeServerUrl('   '), isNull);
  });

  test('PlayerState.fromJson parses state payload cleanly', () {
    final state = PlayerState.fromJson({
      'version': 10,
      'queue_version': 4,
      'library_version': 2,
      'status': 'playing',
      'position_ms': 12500,
      'duration_ms': 240000,
      'volume': 0.72,
      'shuffle': true,
      'repeat': 'all',
      'audio': {'available': true, 'error': null},
      'normalization': {'enabled': true, 'target': 'normal', 'gain_db': -1.5},
      'current': {
        'entry_id': 'abc123',
        'track': {
          'id': 'Nadia Ferro - Glass Rooms.wav',
          'title': 'Glass Rooms',
          'artist': 'Nadia Ferro',
          'album': null,
          'duration_ms': 240000,
          'cover_url': '/api/library/covers/deadbeef1234567890ab.jpg',
        },
      },
      'queue': {'length': 8, 'index': 0},
    });

    expect(state.isPlaying, isTrue);
    expect(state.current?.track?.title, 'Glass Rooms');
    expect(state.normalization.label, 'Normalized · -1.5 dB');
    expect(state.queue.length, 8);
  });

  testWidgets('ConnectScreen renders with Forui theme', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final handler = RemoteAudioHandler();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          audioHandlerProvider.overrideWithValue(handler),
        ],
        child: MaterialApp(
          localizationsDelegates: FLocalizations.localizationsDelegates,
          supportedLocales: FLocalizations.supportedLocales,
          builder: (context, child) => FTheme(
            data: buildPlayerTheme(Brightness.dark),
            child: FToaster(child: child!),
          ),
          home: const ConnectScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.text('Headless Player'), findsOneWidget);
    expect(find.text('Connect'), findsOneWidget);
  });
}
