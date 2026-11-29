import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/player_models.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;

  const ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class ApiClient {
  final String baseUrl;
  final http.Client _client;

  ApiClient({required this.baseUrl, http.Client? client})
    : _client = client ?? http.Client();

  String? resolveUrl(String? path) {
    if (path == null || path.isEmpty) return null;
    if (path.startsWith('http://') || path.startsWith('https://')) return path;
    final cleanPath = path.startsWith('/') ? path : '/$path';
    return '$baseUrl$cleanPath';
  }

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Duration timeout = const Duration(seconds: 5),
  }) async {
    final uri = Uri.parse('$baseUrl$path');
    late http.Response res;

    try {
      final headers = <String, String>{
        'Accept': 'application/json',
        if (method != 'GET' && method != 'DELETE') 'Content-Type': 'application/json',
      };
      final encoded = (method != 'GET' && method != 'DELETE') ? jsonEncode(body ?? const {}) : null;

      res = switch (method) {
        'GET' => await _client.get(uri, headers: headers).timeout(timeout),
        'POST' => await _client.post(uri, headers: headers, body: encoded).timeout(timeout),
        'DELETE' => await _client.delete(uri, headers: headers).timeout(timeout),
        _ => throw ApiException('Unsupported HTTP method: $method'),
      };
    } on TimeoutException {
      throw const ApiException('Connection timed out');
    } on SocketException catch (e) {
      throw ApiException('Cannot reach server (${e.message})');
    } on http.ClientException catch (e) {
      throw ApiException('Network error: ${e.message}');
    }

    Map<String, dynamic> decoded = const {};
    if (res.body.isNotEmpty) {
      try {
        final parsed = jsonDecode(res.body);
        if (parsed is Map<String, dynamic>) {
          decoded = parsed;
        }
      } catch (_) {
        if (res.statusCode >= 400) {
          throw ApiException('Server error (${res.statusCode})', statusCode: res.statusCode);
        }
        throw const ApiException('Invalid response from server');
      }
    }

    if (res.statusCode < 200 || res.statusCode >= 300) {
      final errMsg = decoded['error'] as String? ?? 'Request failed (${res.statusCode})';
      throw ApiException(errMsg, statusCode: res.statusCode);
    }

    return decoded;
  }

  // ============== Health & State ==============

  Future<HealthInfo> health() async =>
      HealthInfo.fromJson(await _request('GET', '/api/health', timeout: const Duration(seconds: 4)));

  Future<PlayerState> getState() async => PlayerState.fromJson(await _request('GET', '/api/state'));

  // ============== Playback ==============

  Future<PlayerState> play({String? trackId, String? entryId}) async {
    final body = <String, dynamic>{};
    if (trackId != null) body['track_id'] = trackId;
    if (entryId != null) body['entry_id'] = entryId;
    return PlayerState.fromJson(await _request('POST', '/api/playback/play', body: body));
  }

  Future<PlayerState> toggle() async => PlayerState.fromJson(await _request('POST', '/api/playback/toggle'));

  Future<PlayerState> pause() async => PlayerState.fromJson(await _request('POST', '/api/playback/pause'));

  Future<PlayerState> stop() async => PlayerState.fromJson(await _request('POST', '/api/playback/stop'));

  Future<PlayerState> next() async => PlayerState.fromJson(await _request('POST', '/api/playback/next'));

  Future<PlayerState> prev() async => PlayerState.fromJson(await _request('POST', '/api/playback/prev'));

  Future<PlayerState> seek(int positionMs) async =>
      PlayerState.fromJson(await _request('POST', '/api/playback/seek', body: {'position_ms': positionMs}));

  Future<PlayerState> setVolume(double volume) async =>
      PlayerState.fromJson(await _request('POST', '/api/playback/volume', body: {'volume': volume}));

  // ============== Queue ==============

  Future<QueueData> getQueue() async => QueueData.fromJson(await _request('GET', '/api/queue'));

  Future<PlayerState> replaceQueue(List<String> trackIds, {int index = 0}) async =>
      PlayerState.fromJson(await _request('POST', '/api/queue', body: {'track_ids': trackIds, 'index': index}));

  Future<PlayerState> addToQueue(List<String> trackIds, {bool playNext = false}) async {
    final res = await _request('POST', '/api/queue/add', body: {'track_ids': trackIds, 'next': playNext});
    return PlayerState.fromJson(res['state'] as Map<String, dynamic>);
  }

  Future<PlayerState> removeFromQueue(String entryId) async =>
      PlayerState.fromJson(await _request('DELETE', '/api/queue/${Uri.encodeComponent(entryId)}'));

  Future<PlayerState> clearQueue() async =>
      PlayerState.fromJson(await _request('POST', '/api/queue/clear', timeout: const Duration(seconds: 10)));

  Future<PlayerState> setShuffle({bool? enabled}) async => PlayerState.fromJson(
    await _request('POST', '/api/queue/shuffle', body: enabled == null ? null : {'enabled': enabled}),
  );

  Future<PlayerState> setRepeat({String? mode}) async => PlayerState.fromJson(
    await _request('POST', '/api/queue/repeat', body: mode == null ? null : {'mode': mode}),
  );

  Future<PlayerState> playAll({bool shuffle = false}) async => PlayerState.fromJson(
    await _request(
      'POST',
      '/api/queue/play-all',
      body: {'shuffle': shuffle},
      timeout: const Duration(seconds: 15),
    ),
  );

  // ============== Library ==============

  Future<LibraryData> getLibrary() async =>
      LibraryData.fromJson(await _request('GET', '/api/library', timeout: const Duration(seconds: 10)));

  Future<RescanResult> rescanLibrary() async =>
      RescanResult.fromJson(await _request('POST', '/api/library/rescan', timeout: const Duration(seconds: 30)));

  // ============== Settings & Audio ==============

  Future<PlayerSettings> getSettings() async => PlayerSettings.fromJson(await _request('GET', '/api/settings'));

  Future<PlayerSettings> updateSettings({
    bool? normalize,
    String? loudnessTarget,
    bool sendOutput = false,
    String? output,
  }) async {
    final body = <String, dynamic>{};
    if (normalize != null) body['normalize'] = normalize;
    if (loudnessTarget != null) body['loudness_target'] = loudnessTarget;
    if (sendOutput) body['output'] = output;
    return PlayerSettings.fromJson(await _request('POST', '/api/settings', body: body));
  }

  Future<AudioOutputs> getAudioOutputs() async => AudioOutputs.fromJson(await _request('GET', '/api/audio/outputs'));

  void dispose() => _client.close();
}
