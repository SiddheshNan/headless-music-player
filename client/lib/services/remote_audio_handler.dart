import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';

import '../models/player_models.dart';
import 'api_client.dart';

/// Bridges Android's MediaSession notification & lock-screen controls directly to the Raspberry Pi HTTP API.
///
/// No local audio is played on the phone; this handler mirrors the Pi's playback state into the system
/// media notification and forwards user actions (play, pause, next, prev, seek) over HTTP.
class RemoteAudioHandler extends BaseAudioHandler with SeekHandler {
  ApiClient? _api;
  void Function(PlayerState state)? onRemoteState;

  String? _lastMediaSignature;
  String? _lastStatus;
  bool? _lastAudioAvailable;
  int _lastSyncedPositionMs = 0;
  DateTime _lastSyncedAt = DateTime.fromMillisecondsSinceEpoch(0);

  void attachApi(ApiClient? api) {
    _api = api;
    if (api == null) {
      clearNotification();
    }
  }

  /// Syncs the Pi's latest [PlayerState] into Android's media notification without redundant redraws.
  void syncState(PlayerState state) {
    final track = state.current?.track;
    final current = state.current;

    if (current == null || track == null) {
      if (_lastMediaSignature != null || playbackState.value.processingState != AudioProcessingState.idle) {
        clearNotification();
      }
      return;
    }

    final resolvedCover = _api?.resolveUrl(track.coverUrl);
    final mediaSignature = '${track.id}|${track.title}|${track.displayArtist}|${track.album}|${track.durationMs}|$resolvedCover';
    final trackChanged = mediaSignature != _lastMediaSignature;

    if (trackChanged) {
      _lastMediaSignature = mediaSignature;
      mediaItem.add(
        MediaItem(
          id: track.id,
          title: track.title,
          artist: track.displayArtist,
          album: (track.album != null && track.album!.isNotEmpty) ? track.album : 'Headless Player',
          duration: state.durationMs > 0 ? Duration(milliseconds: state.durationMs) : Duration(milliseconds: track.durationMs),
          artUri: resolvedCover != null ? Uri.tryParse(resolvedCover) : null,
        ),
      );
    }

    final now = DateTime.now();
    final elapsedMs = (_lastStatus == 'playing' && (_lastAudioAvailable ?? true))
        ? now.difference(_lastSyncedAt).inMilliseconds
        : 0;
    final expectedPosMs = _lastSyncedPositionMs + elapsedMs;
    final positionDrifted = (state.positionMs - expectedPosMs).abs() > 1800;

    final statusChanged = state.status != _lastStatus || state.audio.available != _lastAudioAvailable;

    if (statusChanged || trackChanged || positionDrifted) {
      _lastStatus = state.status;
      _lastAudioAvailable = state.audio.available;
      _lastSyncedPositionMs = state.positionMs;
      _lastSyncedAt = now;

      final isPlaying = state.isPlaying && state.audio.available;
      playbackState.add(
        PlaybackState(
          controls: [
            MediaControl.skipToPrevious,
            isPlaying ? MediaControl.pause : MediaControl.play,
            MediaControl.skipToNext,
          ],
          systemActions: const {
            MediaAction.seek,
            MediaAction.playPause,
            MediaAction.skipToNext,
            MediaAction.skipToPrevious,
          },
          androidCompactActionIndices: const [0, 1, 2],
          processingState: state.isStopped ? AudioProcessingState.ready : AudioProcessingState.ready,
          playing: isPlaying,
          updatePosition: Duration(milliseconds: state.positionMs.clamp(0, state.durationMs > 0 ? state.durationMs : 1 << 30)),
          speed: isPlaying ? 1.0 : 0.0,
          queueIndex: state.queue.index,
        ),
      );
    }
  }

  void clearNotification() {
    _lastMediaSignature = null;
    _lastStatus = null;
    _lastAudioAvailable = null;
    mediaItem.add(null);
    playbackState.add(
      PlaybackState(
        controls: const [],
        processingState: AudioProcessingState.idle,
        playing: false,
      ),
    );
  }

  Future<void> _dispatch(Future<PlayerState> Function(ApiClient api) action) async {
    final api = _api;
    if (api == null) return;
    try {
      final nextState = await action(api);
      // Force position/status resync after a remote notification command.
      _lastStatus = null;
      syncState(nextState);
      onRemoteState?.call(nextState);
    } catch (e) {
      debugPrint('RemoteAudioHandler command failed: $e');
    }
  }

  @override
  Future<void> play() => _dispatch((api) => api.play());

  @override
  Future<void> pause() => _dispatch((api) => api.pause());

  @override
  Future<void> stop() => _dispatch((api) => api.stop());

  @override
  Future<void> skipToNext() => _dispatch((api) => api.next());

  @override
  Future<void> skipToPrevious() => _dispatch((api) => api.prev());

  @override
  Future<void> seek(Duration position) => _dispatch((api) => api.seek(position.inMilliseconds));
}
