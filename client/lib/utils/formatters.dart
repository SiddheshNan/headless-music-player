/// Formats milliseconds as `M:SS` or `H:MM:SS`, matching `views.py`.
String formatMmSs(int ms) {
  final totalSeconds = (ms < 0 ? 0 : ms) ~/ 1000;
  final hours = totalSeconds ~/ 3600;
  final minutes = (totalSeconds % 3600) ~/ 60;
  final seconds = totalSeconds % 60;

  String pad(int n) => n.toString().padLeft(2, '0');
  if (hours > 0) {
    return '$hours:${pad(minutes)}:${pad(seconds)}';
  }
  return '$minutes:${pad(seconds)}';
}

/// Normalizes a user-entered Raspberry Pi host/URL into a clean base URL.
///
/// Examples:
/// - `192.168.1.42` -> `http://192.168.1.42:8000`
/// - `192.168.1.42:8080` -> `http://192.168.1.42:8080`
/// - `http://raspberrypi.local:8000/` -> `http://raspberrypi.local:8000`
/// - `https://pi.home.arpa` -> `https://pi.home.arpa`
String? normalizeServerUrl(String raw) {
  var value = raw.trim();
  if (value.isEmpty) return null;

  final hadScheme = value.startsWith('http://') || value.startsWith('https://');
  if (!hadScheme) {
    value = 'http://$value';
  }

  final uri = Uri.tryParse(value);
  if (uri == null || uri.host.isEmpty) return null;

  final shouldDefaultPort = !hadScheme && !uri.hasPort;
  final normalized = uri.replace(
    port: shouldDefaultPort ? 8000 : (uri.hasPort ? uri.port : null),
    path: uri.path.endsWith('/') ? uri.path.substring(0, uri.path.length - 1) : uri.path,
    query: null,
    fragment: null,
  );
  return normalized.toString();
}
