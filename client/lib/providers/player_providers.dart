import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/player_models.dart';
import '../services/api_client.dart';
import '../services/notification_permission.dart';
import '../services/remote_audio_handler.dart';
import '../services/volume_key_service.dart';
import '../utils/formatters.dart';

const _prefActiveUrl = 'hmp.active_url';
const _prefRecentUrls = 'hmp.recent_urls';
const _prefThemeMode = 'hmp.theme_mode';

final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('sharedPreferencesProvider must be overridden'),
);

final audioHandlerProvider = Provider<RemoteAudioHandler>(
  (ref) => throw UnimplementedError('audioHandlerProvider must be overridden'),
);

class ServerConfig {
  final String? activeUrl;
  final List<String> recentUrls;

  const ServerConfig({this.activeUrl, this.recentUrls = const []});

  bool get isConfigured => activeUrl != null && activeUrl!.isNotEmpty;
}

class ServerConfigNotifier extends Notifier<ServerConfig> {
  @override
  ServerConfig build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final active = prefs.getString(_prefActiveUrl);
    final recent = prefs.getStringList(_prefRecentUrls) ?? const [];
    return ServerConfig(activeUrl: active, recentUrls: recent);
  }

  Future<void> setActiveUrl(String url) async {
    final prefs = ref.read(sharedPreferencesProvider);
    final nextRecent = [url, ...state.recentUrls.where((item) => item != url)].take(5).toList(growable: false);
    await prefs.setString(_prefActiveUrl, url);
    await prefs.setStringList(_prefRecentUrls, nextRecent);
    state = ServerConfig(activeUrl: url, recentUrls: nextRecent);
  }

  Future<void> clearActiveUrl() async {
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.remove(_prefActiveUrl);
    state = ServerConfig(activeUrl: null, recentUrls: state.recentUrls);
  }

  Future<void> removeRecentUrl(String url) async {
    final prefs = ref.read(sharedPreferencesProvider);
    final nextRecent = state.recentUrls.where((item) => item != url).toList(growable: false);
    await prefs.setStringList(_prefRecentUrls, nextRecent);
    state = ServerConfig(activeUrl: state.activeUrl, recentUrls: nextRecent);
  }
}

final serverConfigProvider = NotifierProvider<ServerConfigNotifier, ServerConfig>(ServerConfigNotifier.new);

class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final raw = prefs.getString(_prefThemeMode);
    return switch (raw) {
      'light' => ThemeMode.light,
      'system' => ThemeMode.system,
      _ => ThemeMode.dark,
    };
  }

  Future<void> setMode(ThemeMode mode) async {
    final prefs = ref.read(sharedPreferencesProvider);
    final raw = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.system => 'system',
      ThemeMode.dark => 'dark',
    };
    await prefs.setString(_prefThemeMode, raw);
    state = mode;
  }
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(ThemeModeNotifier.new);

class PlayerControllerState {
  final PlayerState? player;
  final DateTime stateReceivedAt;
  final QueueData queue;
  final LibraryData library;
  final PlayerSettings? settings;
  final AudioOutputs? audioOutputs;
  final bool isInitialLoading;
  final bool isReconnecting;
  final bool isRescanning;
  final double lastNonZeroVolume;
  final String? connectionError;

  const PlayerControllerState({
    this.player,
    required this.stateReceivedAt,
    this.queue = const QueueData.empty(),
    this.library = const LibraryData.empty(),
    this.settings,
    this.audioOutputs,
    this.isInitialLoading = false,
    this.isReconnecting = false,
    this.isRescanning = false,
    this.lastNonZeroVolume = 0.5,
    this.connectionError,
  });

  int interpolatedPositionMs(DateTime now) {
    final p = player;
    if (p == null) return 0;
    if (!p.isPlaying || !p.audio.available) return p.positionMs;
    final elapsed = now.difference(stateReceivedAt).inMilliseconds;
    final pos = p.positionMs + (elapsed < 0 ? 0 : elapsed);
    if (p.durationMs > 0 && pos > p.durationMs) return p.durationMs;
    return pos;
  }

  PlayerControllerState copyWith({
    PlayerState? player,
    DateTime? stateReceivedAt,
    QueueData? queue,
    LibraryData? library,
    PlayerSettings? settings,
    AudioOutputs? audioOutputs,
    bool? isInitialLoading,
    bool? isReconnecting,
    bool? isRescanning,
    double? lastNonZeroVolume,
    String? connectionError,
    bool clearConnectionError = false,
  }) => PlayerControllerState(
    player: player ?? this.player,
    stateReceivedAt: stateReceivedAt ?? this.stateReceivedAt,
    queue: queue ?? this.queue,
    library: library ?? this.library,
    settings: settings ?? this.settings,
    audioOutputs: audioOutputs ?? this.audioOutputs,
    isInitialLoading: isInitialLoading ?? this.isInitialLoading,
    isReconnecting: isReconnecting ?? this.isReconnecting,
    isRescanning: isRescanning ?? this.isRescanning,
    lastNonZeroVolume: lastNonZeroVolume ?? this.lastNonZeroVolume,
    connectionError: clearConnectionError ? null : (connectionError ?? this.connectionError),
  );
}

class PlayerController extends Notifier<PlayerControllerState> {
  ApiClient? _api;
  Timer? _pollTimer;
  Timer? _volumeKeyDebounce;
  bool _polling = false;
  bool _inForeground = true;
  bool _fetchingQueue = false;
  bool _fetchingLibrary = false;

  @override
  PlayerControllerState build() {
    final config = ref.watch(serverConfigProvider);
    final handler = ref.read(audioHandlerProvider);

    ref.onDispose(() {
      _stopPolling();
      _volumeKeyDebounce?.cancel();
      setVolumeKeyHandler(null);
      setInterceptVolumeKeys(false);
      _api?.dispose();
      _api = null;
    });

    _stopPolling();
    _volumeKeyDebounce?.cancel();
    _api?.dispose();
    _api = null;

    if (!config.isConfigured) {
      handler.attachApi(null);
      setVolumeKeyHandler(null);
      setInterceptVolumeKeys(false);
      return PlayerControllerState(stateReceivedAt: DateTime.now());
    }

    final client = ApiClient(baseUrl: config.activeUrl!);
    _api = client;
    handler.attachApi(client);
    handler.onRemoteState = (nextState) {
      _applyPlayerState(nextState);
    };
    setVolumeKeyHandler(adjustVolumeBy);
    setInterceptVolumeKeys(false);

    Future.microtask(() {
      requestNotificationPermission();
      _startPolling();
    });

    return PlayerControllerState(
      stateReceivedAt: DateTime.now(),
      isInitialLoading: true,
    );
  }

  String? resolveCoverUrl(String? path) => _api?.resolveUrl(path);

  void _syncVolumeKeyInterception() {
    final isPlaying = state.player?.isPlaying ?? false;
    setInterceptVolumeKeys(_inForeground && _api != null && isPlaying);
  }

  void setForeground(bool foreground) {
    _inForeground = foreground;
    _syncVolumeKeyInterception();
    if (_api == null) return;
    if (foreground) {
      _startPolling();
    } else {
      _stopPolling();
    }
  }

  void _startPolling() {
    _stopPolling();
    if (_api == null || !_inForeground) return;
    pollNow();
    _pollTimer = Timer.periodic(const Duration(seconds: 1), (_) => pollNow());
  }

  void _stopPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  Future<void> pollNow() async {
    final api = _api;
    if (api == null || _polling) return;
    _polling = true;
    try {
      final nextState = await api.getState();
      if (_api != api) return;
      _applyPlayerState(nextState);
    } on ApiException catch (e) {
      if (_api != api) return;
      state = state.copyWith(
        isInitialLoading: false,
        isReconnecting: true,
        connectionError: e.message,
      );
    } finally {
      _polling = false;
    }
  }

  void _applyPlayerState(PlayerState next) {
    final handler = ref.read(audioHandlerProvider);
    handler.syncState(next);

    final nextLastVolume = next.volume > 0 ? next.volume : state.lastNonZeroVolume;
    state = state.copyWith(
      player: next,
      stateReceivedAt: DateTime.now(),
      isInitialLoading: false,
      isReconnecting: false,
      lastNonZeroVolume: nextLastVolume,
      clearConnectionError: true,
    );
    _syncVolumeKeyInterception();

    if (next.queueVersion != state.queue.version && !_fetchingQueue) {
      _refreshQueue(next.queueVersion);
    }
    if (next.libraryVersion != state.library.version && !_fetchingLibrary) {
      _refreshLibrary(next.libraryVersion);
    }
  }

  Future<void> _refreshQueue(int expectedVersion) async {
    final api = _api;
    if (api == null) return;
    _fetchingQueue = true;
    try {
      final queue = await api.getQueue();
      if (_api != api) return;
      state = state.copyWith(queue: queue);
    } catch (_) {
      // Will retry on next poll when version differs.
    } finally {
      _fetchingQueue = false;
    }
  }

  Future<void> _refreshLibrary(int expectedVersion) async {
    final api = _api;
    if (api == null) return;
    _fetchingLibrary = true;
    try {
      final library = await api.getLibrary();
      if (_api != api) return;
      state = state.copyWith(library: library);
    } catch (_) {
      // Will retry on next poll when version differs.
    } finally {
      _fetchingLibrary = false;
    }
  }

  Future<String?> connectToServer(String rawInput) async {
    final normalized = normalizeServerUrl(rawInput);
    if (normalized == null) {
      return 'Enter a valid IP address or hostname (e.g. 192.168.1.42:8000).';
    }

    final testClient = ApiClient(baseUrl: normalized);
    try {
      await testClient.health();
    } on ApiException catch (e) {
      return e.message;
    } finally {
      testClient.dispose();
    }

    await ref.read(serverConfigProvider.notifier).setActiveUrl(normalized);
    return null;
  }

  Future<void> disconnect() async {
    _stopPolling();
    ref.read(audioHandlerProvider).attachApi(null);
    await ref.read(serverConfigProvider.notifier).clearActiveUrl();
  }

  Future<T?> _runAction<T>(Future<T> Function(ApiClient api) fn) async {
    final api = _api;
    if (api == null) throw const ApiException('Not connected to a player.');
    final result = await fn(api);
    if (result is PlayerState) {
      _applyPlayerState(result);
    }
    return result;
  }

  Future<void> toggle() => _runAction((api) => api.toggle());
  Future<void> playTrack(String trackId) => _runAction((api) => api.play(trackId: trackId));
  Future<void> playEntry(String entryId) => _runAction((api) => api.play(entryId: entryId));
  Future<void> next() => _runAction((api) => api.next());
  Future<void> prev() => _runAction((api) => api.prev());
  Future<void> seek(int positionMs) => _runAction((api) => api.seek(positionMs));
  Future<void> setVolume(double volume) => _runAction((api) => api.setVolume(volume));
  void adjustVolumeBy(double delta) {
    final currentPlayer = state.player;
    final api = _api;
    if (currentPlayer == null || api == null || !currentPlayer.isPlaying) return;

    final nextVol = (currentPlayer.volume + delta).clamp(0.0, 1.0);
    final nextLastVolume = nextVol > 0 ? nextVol : state.lastNonZeroVolume;
    state = state.copyWith(
      player: currentPlayer.copyWith(volume: nextVol),
      lastNonZeroVolume: nextLastVolume,
    );

    _volumeKeyDebounce?.cancel();
    _volumeKeyDebounce = Timer(const Duration(milliseconds: 110), () async {
      try {
        await setVolume(nextVol);
      } catch (_) {
        // Poll will resync if the request failed.
      }
    });
  }

  Future<void> toggleMute() {
    final current = state.player?.volume ?? 0.5;
    final target = current > 0 ? 0.0 : state.lastNonZeroVolume;
    return setVolume(target);
  }

  Future<void> toggleShuffle() => _runAction((api) => api.setShuffle());
  Future<void> cycleRepeat() => _runAction((api) => api.setRepeat());
  Future<void> playAll({bool shuffle = false}) => _runAction((api) => api.playAll(shuffle: shuffle));
  Future<void> addToQueue(String trackId, {bool playNext = false}) =>
      _runAction((api) => api.addToQueue([trackId], playNext: playNext));
  Future<void> removeFromQueue(String entryId) => _runAction((api) => api.removeFromQueue(entryId));
  Future<void> clearQueue() => _runAction((api) => api.clearQueue());

  Future<RescanResult> rescanLibrary() async {
    final api = _api;
    if (api == null) throw const ApiException('Not connected to a player.');
    state = state.copyWith(isRescanning: true);
    try {
      final result = await api.rescanLibrary();
      await pollNow();
      return result;
    } finally {
      state = state.copyWith(isRescanning: false);
    }
  }

  Future<void> loadSettingsAndOutputs() async {
    final api = _api;
    if (api == null) return;
    final results = await Future.wait([
      api.getSettings(),
      api.getAudioOutputs(),
    ]);
    if (_api != api) return;
    state = state.copyWith(
      settings: results[0] as PlayerSettings,
      audioOutputs: results[1] as AudioOutputs,
    );
  }

  Future<void> refreshAudioOutputs() async {
    final api = _api;
    if (api == null) return;
    final outputs = await api.getAudioOutputs();
    if (_api != api) return;
    state = state.copyWith(audioOutputs: outputs);
  }

  Future<void> updateSettings({
    bool? normalize,
    String? loudnessTarget,
    bool sendOutput = false,
    String? output,
  }) async {
    final api = _api;
    if (api == null) throw const ApiException('Not connected to a player.');

    final prevSettings = state.settings;
    final prevOutputs = state.audioOutputs;

    if (prevSettings != null) {
      state = state.copyWith(
        settings: PlayerSettings(
          version: prevSettings.version,
          normalize: normalize ?? prevSettings.normalize,
          loudnessTarget: loudnessTarget ?? prevSettings.loudnessTarget,
          loudnessTargets: prevSettings.loudnessTargets,
          audioOutput: sendOutput ? output : prevSettings.audioOutput,
          audioAvailable: prevSettings.audioAvailable,
          audioError: prevSettings.audioError,
          totalTracks: prevSettings.totalTracks,
          analyzedCount: prevSettings.analyzedCount,
          analysisRunning: prevSettings.analysisRunning,
          musicDir: prevSettings.musicDir,
          dataDir: prevSettings.dataDir,
          maxUploadMb: prevSettings.maxUploadMb,
        ),
        audioOutputs: (sendOutput && prevOutputs != null)
            ? AudioOutputs(devices: prevOutputs.devices, selected: output)
            : prevOutputs,
      );
    }

    try {
      final updated = await api.updateSettings(
        normalize: normalize,
        loudnessTarget: loudnessTarget,
        sendOutput: sendOutput,
        output: output,
      );
      if (_api != api) return;
      state = state.copyWith(settings: updated);
      if (sendOutput) {
        await refreshAudioOutputs();
      }
    } catch (e) {
      if (_api == api) {
        state = state.copyWith(settings: prevSettings, audioOutputs: prevOutputs);
      }
      rethrow;
    }
  }
}

final playerControllerProvider = NotifierProvider<PlayerController, PlayerControllerState>(PlayerController.new);
