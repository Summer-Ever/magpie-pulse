import 'package:shared_preferences/shared_preferences.dart';

class AppSettings {
  /// Magpie's own gateway port; the app talks to it directly.
  static const defaultPort = 3425;

  final String server;
  final String key;
  final int liveSeconds;

  const AppSettings({this.server = '', this.key = '', this.liveSeconds = 3});

  bool get ready => server.isNotEmpty && key.isNotEmpty && liveSeconds > 0;

  AppSettings copyWith({String? server, String? key, int? liveSeconds}) =>
      AppSettings(
        server: server ?? this.server,
        key: key ?? this.key,
        liveSeconds: liveSeconds ?? this.liveSeconds,
      );

  static String normalizeServer(String raw) {
    var s = raw.replaceAll(RegExp(r'\s+'), '');
    if (s.isEmpty) return '';
    // pasted text or a stray prefix: keep from the scheme onward
    final scheme = RegExp(r'https?://').firstMatch(s);
    if (scheme != null && scheme.start > 0) s = s.substring(scheme.start);
    if (!s.contains('://')) s = 'http://$s';
    while (s.endsWith('/')) {
      s = s.substring(0, s.length - 1);
    }
    // no port typed: assume the gateway's
    final afterScheme = s.indexOf('://') + 3;
    final rest = s.substring(afterScheme);
    final hasPort = rest.contains(':');
    if (!hasPort) s = '$s:$defaultPort';
    return s;
  }

  static Future<AppSettings> load() async {
    final p = await SharedPreferences.getInstance();
    return AppSettings(
      server: p.getString('server') ?? '',
      key: p.getString('key') ?? '',
      liveSeconds: p.getInt('liveSeconds') ?? 3,
    );
  }

  Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('server', server);
    await p.setString('key', key);
    await p.setInt('liveSeconds', liveSeconds);
  }
}
