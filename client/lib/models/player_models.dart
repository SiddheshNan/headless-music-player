class Track {
  final String id;
  final String title;
  final String? artist;
  final String? album;
  final int durationMs;
  final String? coverUrl;

  const Track({
    required this.id,
    required this.title,
    this.artist,
    this.album,
    required this.durationMs,
    this.coverUrl,
  });

  factory Track.fromJson(Map<String, dynamic> json) => Track(
    id: json['id'] as String,
    title: json['title'] as String? ?? 'Unknown title',
    artist: json['artist'] as String?,
    album: json['album'] as String?,
    durationMs: (json['duration_ms'] as num?)?.toInt() ?? 0,
    coverUrl: json['cover_url'] as String?,
  );

  String get displayArtist => (artist != null && artist!.trim().isNotEmpty) ? artist! : 'Unknown artist';

  String get searchText => '$title ${artist ?? ''} ${album ?? ''} $id'.toLowerCase();
}

class QueueEntry {
  final String id;
  final String trackId;
  final Track? track;

  const QueueEntry({
    required this.id,
    required this.trackId,
    this.track,
  });

  factory QueueEntry.fromJson(Map<String, dynamic> json) => QueueEntry(
    id: json['id'] as String,
    trackId: json['track_id'] as String,
    track: json['track'] is Map<String, dynamic> ? Track.fromJson(json['track'] as Map<String, dynamic>) : null,
  );
}

class QueueData {
  final int version;
  final String? currentEntryId;
  final bool shuffle;
  final String repeat;
  final List<QueueEntry> entries;

  const QueueData({
    required this.version,
    this.currentEntryId,
    required this.shuffle,
    required this.repeat,
    required this.entries,
  });

  const QueueData.empty()
    : version = -1,
      currentEntryId = null,
      shuffle = false,
      repeat = 'off',
      entries = const [];

  factory QueueData.fromJson(Map<String, dynamic> json) {
    final rawEntries = json['entries'] as List<dynamic>? ?? const [];
    return QueueData(
      version: (json['version'] as num?)?.toInt() ?? 0,
      currentEntryId: json['current_entry_id'] as String?,
      shuffle: json['shuffle'] as bool? ?? false,
      repeat: json['repeat'] as String? ?? 'off',
      entries: rawEntries.whereType<Map<String, dynamic>>().map(QueueEntry.fromJson).toList(growable: false),
    );
  }
}

class AudioInfo {
  final bool available;
  final String? error;

  const AudioInfo({required this.available, this.error});

  factory AudioInfo.fromJson(Map<String, dynamic> json) => AudioInfo(
    available: json['available'] as bool? ?? true,
    error: json['error'] as String?,
  );
}

class NormalizationInfo {
  final bool enabled;
  final String target;
  final double? gainDb;

  const NormalizationInfo({
    required this.enabled,
    required this.target,
    this.gainDb,
  });

  factory NormalizationInfo.fromJson(Map<String, dynamic> json) => NormalizationInfo(
    enabled: json['enabled'] as bool? ?? false,
    target: json['target'] as String? ?? 'normal',
    gainDb: (json['gain_db'] as num?)?.toDouble(),
  );

  String get label {
    final gain = gainDb;
    if (gain == null) return 'Normalizing (measuring…)';
    if (gain == 0) return 'Normalized · no change';
    final sign = gain > 0 ? '+' : '';
    return 'Normalized · $sign${gain.toStringAsFixed(1)} dB';
  }
}

class CurrentTrack {
  final String entryId;
  final Track? track;

  const CurrentTrack({required this.entryId, this.track});

  factory CurrentTrack.fromJson(Map<String, dynamic> json) => CurrentTrack(
    entryId: json['entry_id'] as String,
    track: json['track'] is Map<String, dynamic> ? Track.fromJson(json['track'] as Map<String, dynamic>) : null,
  );
}

class QueueSummary {
  final int length;
  final int? index;

  const QueueSummary({required this.length, this.index});

  factory QueueSummary.fromJson(Map<String, dynamic> json) => QueueSummary(
    length: (json['length'] as num?)?.toInt() ?? 0,
    index: (json['index'] as num?)?.toInt(),
  );
}

class PlayerState {
  final int version;
  final int queueVersion;
  final int libraryVersion;
  final String status; // "stopped" | "playing" | "paused"
  final int positionMs;
  final int durationMs;
  final double volume;
  final bool shuffle;
  final String repeat; // "off" | "all" | "one"
  final AudioInfo audio;
  final NormalizationInfo normalization;
  final CurrentTrack? current;
  final QueueSummary queue;

  const PlayerState({
    required this.version,
    required this.queueVersion,
    required this.libraryVersion,
    required this.status,
    required this.positionMs,
    required this.durationMs,
    required this.volume,
    required this.shuffle,
    required this.repeat,
    required this.audio,
    required this.normalization,
    this.current,
    required this.queue,
  });

  bool get isPlaying => status == 'playing';
  bool get isPaused => status == 'paused';
  bool get isStopped => status == 'stopped';

  PlayerState copyWith({double? volume}) => PlayerState(
    version: version,
    queueVersion: queueVersion,
    libraryVersion: libraryVersion,
    status: status,
    positionMs: positionMs,
    durationMs: durationMs,
    volume: volume ?? this.volume,
    shuffle: shuffle,
    repeat: repeat,
    audio: audio,
    normalization: normalization,
    current: current,
    queue: queue,
  );

  factory PlayerState.fromJson(Map<String, dynamic> json) => PlayerState(
    version: (json['version'] as num?)?.toInt() ?? 0,
    queueVersion: (json['queue_version'] as num?)?.toInt() ?? 0,
    libraryVersion: (json['library_version'] as num?)?.toInt() ?? 0,
    status: json['status'] as String? ?? 'stopped',
    positionMs: (json['position_ms'] as num?)?.toInt() ?? 0,
    durationMs: (json['duration_ms'] as num?)?.toInt() ?? 0,
    volume: (json['volume'] as num?)?.toDouble() ?? 0.5,
    shuffle: json['shuffle'] as bool? ?? false,
    repeat: json['repeat'] as String? ?? 'off',
    audio: AudioInfo.fromJson(json['audio'] as Map<String, dynamic>? ?? const {}),
    normalization: NormalizationInfo.fromJson(json['normalization'] as Map<String, dynamic>? ?? const {}),
    current: json['current'] is Map<String, dynamic>
        ? CurrentTrack.fromJson(json['current'] as Map<String, dynamic>)
        : null,
    queue: QueueSummary.fromJson(json['queue'] as Map<String, dynamic>? ?? const {}),
  );
}

class LibraryData {
  final int version;
  final List<Track> tracks;

  const LibraryData({required this.version, required this.tracks});

  const LibraryData.empty() : version = -1, tracks = const [];

  factory LibraryData.fromJson(Map<String, dynamic> json) {
    final rawTracks = json['tracks'] as List<dynamic>? ?? const [];
    return LibraryData(
      version: (json['version'] as num?)?.toInt() ?? 0,
      tracks: rawTracks.whereType<Map<String, dynamic>>().map(Track.fromJson).toList(growable: false),
    );
  }
}

class RescanResult {
  final int version;
  final int total;
  final int added;
  final int removed;
  final int updated;

  const RescanResult({
    required this.version,
    required this.total,
    required this.added,
    required this.removed,
    required this.updated,
  });

  factory RescanResult.fromJson(Map<String, dynamic> json) => RescanResult(
    version: (json['version'] as num?)?.toInt() ?? 0,
    total: (json['total'] as num?)?.toInt() ?? 0,
    added: (json['added'] as num?)?.toInt() ?? 0,
    removed: (json['removed'] as num?)?.toInt() ?? 0,
    updated: (json['updated'] as num?)?.toInt() ?? 0,
  );
}

class PlayerSettings {
  final bool normalize;
  final String loudnessTarget;
  final Map<String, double> loudnessTargets;
  final int analyzedCount;
  final int totalTracks;
  final bool analysisRunning;
  final String musicDir;
  final String dataDir;
  final int maxUploadMb;
  final bool audioAvailable;
  final String? audioError;
  final String? audioOutput;
  final String version;

  const PlayerSettings({
    required this.normalize,
    required this.loudnessTarget,
    required this.loudnessTargets,
    required this.analyzedCount,
    required this.totalTracks,
    required this.analysisRunning,
    required this.musicDir,
    required this.dataDir,
    required this.maxUploadMb,
    required this.audioAvailable,
    this.audioError,
    this.audioOutput,
    required this.version,
  });

  factory PlayerSettings.fromJson(Map<String, dynamic> json) {
    final rawTargets = json['loudness_targets'] as Map<String, dynamic>? ?? const {};
    final analysis = json['analysis'] as Map<String, dynamic>? ?? const {};
    final library = json['library'] as Map<String, dynamic>? ?? const {};
    final audio = json['audio'] as Map<String, dynamic>? ?? const {};

    return PlayerSettings(
      normalize: json['normalize'] as bool? ?? true,
      loudnessTarget: json['loudness_target'] as String? ?? 'normal',
      loudnessTargets: rawTargets.map((k, v) => MapEntry(k, (v as num).toDouble())),
      analyzedCount: (analysis['analyzed'] as num?)?.toInt() ?? 0,
      totalTracks: (analysis['total'] as num?)?.toInt() ?? 0,
      analysisRunning: analysis['running'] as bool? ?? false,
      musicDir: library['music_dir'] as String? ?? '',
      dataDir: json['data_dir'] as String? ?? '',
      maxUploadMb: (json['max_upload_mb'] as num?)?.toInt() ?? 0,
      audioAvailable: audio['available'] as bool? ?? false,
      audioError: audio['error'] as String?,
      audioOutput: audio['output'] as String?,
      version: json['version'] as String? ?? '',
    );
  }
}

class AudioOutputs {
  final String? selected;
  final List<String> devices;

  const AudioOutputs({this.selected, required this.devices});

  factory AudioOutputs.fromJson(Map<String, dynamic> json) {
    final rawDevices = json['devices'] as List<dynamic>? ?? const [];
    return AudioOutputs(
      selected: json['selected'] as String?,
      devices: rawDevices.whereType<String>().toList(growable: false),
    );
  }
}

class HealthInfo {
  final String status;
  final String version;
  final bool audioAvailable;

  const HealthInfo({
    required this.status,
    required this.version,
    required this.audioAvailable,
  });

  factory HealthInfo.fromJson(Map<String, dynamic> json) => HealthInfo(
    status: json['status'] as String? ?? 'ok',
    version: json['version'] as String? ?? '',
    audioAvailable: json['audio'] as bool? ?? false,
  );
}
