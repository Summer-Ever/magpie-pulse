import 'package:shared_preferences/shared_preferences.dart';

class AppSettings {
  /// Magpie's own gateway port; the app talks to it directly.
  static const defaultPort = 3425;

  /// LAN gateway (primary). [backup] is an optional public address, e.g. a
  /// Cloudflare tunnel domain, used when the LAN one is unreachable.
  final String server;
  final String backup;
  final String key;
  final int liveSeconds;

  const AppSettings({
    this.server = '',
    this.backup = '',
    this.key = '',
    this.liveSeconds = 3,
  });

  bool get ready => server.isNotEmpty && key.isNotEmpty && liveSeconds > 0;

  List<String> get servers => [
        server,
        if (backup.isNotEmpty) backup,
      ];

  AppSettings copyWith({String? server, String? backup, String? key, int? liveSeconds}) =>
      AppSettings(
        server: server ?? this.server,
        backup: backup ?? this.backup,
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
    // no port typed: assume the gateway's, but leave https to the default 443
    final afterScheme = s.indexOf('://') + 3;
    final rest = s.substring(afterScheme);
    final hasPort = rest.contains(':');
    if (!hasPort && !s.startsWith('https://')) s = '$s:$defaultPort';
    return s;
  }

  static Future<AppSettings> load() async {
    final p = await SharedPreferences.getInstance();
    return AppSettings(
      server: p.getString('server') ?? '',
      backup: p.getString('backup') ?? '',
      key: p.getString('key') ?? '',
      liveSeconds: p.getInt('liveSeconds') ?? 3,
    );
  }

  Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('server', server);
    await p.setString('backup', backup);
    await p.setString('key', key);
    await p.setInt('liveSeconds', liveSeconds);
  }
}
