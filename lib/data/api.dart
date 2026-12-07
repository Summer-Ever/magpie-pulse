import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

import 'models.dart';

class ApiException implements Exception {
  final String message;

  /// Connection-level failure: another endpoint might still answer.
  final bool endpoint;
  const ApiException(this.message, {this.endpoint = false});
  @override
  String toString() => message;
}

/// Talks to Magpie's own gateway (`:3425`) with a gateway key.
/// Endpoints are tried in order: the LAN address first, then an optional
/// public one (e.g. a Cloudflare tunnel). Requests stay on the endpoint that
/// last worked; when on backup, [probePrimary] retries the LAN address in the
/// background so recovery never slows a visible request.
class MagpieApi {
  final String key;
  final List<String> servers;
  final http.Client _http;
  int _active = 0;

  MagpieApi(List<String> servers, this.key)
      : servers = [
          for (final s in servers)
            if (s.isNotEmpty) s,
        ],
        _http = _buildClient();

  bool get hasBackup => servers.length > 1;
  bool get onBackup => _active > 0;
  String get activeServer =>
      servers.isEmpty ? '' : servers[_active.clamp(0, servers.length - 1)];

  Future<dynamic> _getJson(String path) async {
    if (servers.isEmpty) throw const ApiException('请先填写网关地址');
    // Stay on the endpoint that last worked, but keep the other one as a
    // fallback so a dead backup never strands the app.
    final attempts = !hasBackup
        ? [_active]
        : (_active == 0 ? const [0, 1] : const [1, 0]);
    ApiException? last;
    for (final i in attempts) {
      try {
        final v = await _request(servers[i], path, seconds: i == 0 ? 3 : 10);
        _active = i;
        return v;
      } on ApiException catch (e) {
        last = e;
        // A wrong key or a non-gateway payload won't be fixed by switching.
        if (!e.endpoint) rethrow;
      }
    }
    if (last == null) throw const ApiException('没有可用的网关地址');
    if (servers.length > 1) {
      throw ApiException('主用和备用都连不上 · ${last.message}', endpoint: true);
    }
    throw last;
  }

  Future<dynamic> _request(String server, String path, {required int seconds}) async {
    late http.Response res;
    try {
      res = await _http.get(
        Uri.parse('$server$path'),
        headers: {'authorization': 'Bearer $key', 'accept': 'application/json'},
      ).timeout(Duration(seconds: seconds));
    } on TimeoutException {
      throw ApiException('${_label(server)} 请求超时', endpoint: true);
    } on HandshakeException {
      throw ApiException('${_label(server)} 加密连接被中断，换个网络或检查代理', endpoint: true);
    } on SocketException {
      throw ApiException('${_label(server)} 网络不通', endpoint: true);
    } catch (e) {
      throw ApiException('${_label(server)} 连接失败：${_short(e)}', endpoint: true);
    }
    if (res.statusCode == 401 || res.statusCode == 403) {
      throw const ApiException('网关密钥不正确，或该密钥不能读取用量');
    }
    if (res.statusCode == 404) {
      throw const ApiException('地址上没有 Magpie 网关，请检查端口（默认 3425）', endpoint: true);
    }
    if (res.statusCode != 200) {
      throw ApiException('Magpie 返回 HTTP ${res.statusCode}', endpoint: true);
    }
    final text = utf8.decode(res.bodyBytes);
    try {
      return jsonDecode(text);
    } catch (_) {
      throw const ApiException('返回的内容不是 Magpie 网关，请检查地址');
    }
  }

  /// Retries the LAN endpoint while on backup. Returns true when it answers.
  Future<bool> probePrimary() async {
    if (_active == 0) return true;
    if (servers.isEmpty) return false;
    try {
      await _request(servers[0], '/v1/magpie/usage?period=today', seconds: 3);
      _active = 0;
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<UsageSummary> usage({String period = 'today'}) async {
    final j = await _getJson('/v1/magpie/usage?period=$period');
    if (j is! Map) throw const ApiException('用量数据格式不对');
    return UsageSummary.fromJson(j.cast<String, dynamic>());
  }

  Future<UsageSummary> today() => usage();

  Future<List<RequestRow>> recent({int limit = 50}) async {
    final j = await _getJson('/v1/magpie/usage/requests?limit=$limit');
    final raw = j is Map ? j['rows'] : j;
    final out = <RequestRow>[];
    if (raw is List) {
      for (final e in raw) {
        if (e is Map) out.add(RequestRow.fromJson(e.cast<String, dynamic>()));
      }
    }
    return out;
  }

  Future<List<QuotaEntry>> quotas() async {
    final j = await _getJson('/v1/magpie/quotas?balance=1');
    final raw = j is Map ? j['data'] ?? j['quotas'] ?? j['rows'] : j;
    final out = <QuotaEntry>[];
    if (raw is List) {
      for (final e in raw) {
        if (e is Map) out.add(QuotaEntry.fromJson(e.cast<String, dynamic>()));
      }
    }
    return out;
  }

  /// Names for agents and providers, read from the usage payload.
  Future<MetaNames> meta() async {
    final j = await _getJson('/v1/magpie/usage?period=today');
    if (j is! Map) return MetaNames.empty;
    return MetaNames.fromJson(j.cast<String, dynamic>());
  }

  /// A throwaway call used by the settings screen's Test button.
  Future<UsageSummary> probe() => today();

  static String _short(Object e) {
    final s = e.toString();
    return s.length <= 90 ? s : '${s.substring(0, 90)}…';
  }

  static String _label(String server) =>
      server.replaceFirst(RegExp('^https?://'), '');

  static http.Client _buildClient() {
    final io = HttpClient()
      ..connectionTimeout = const Duration(seconds: 10)
      ..connectionFactory = _connectV4First;
    return IOClient(io);
  }

  /// Prefers IPv4 for hostnames. Some networks (carrier IPv6, proxy TUNs)
  /// complete the TCP connect but drop the TLS handshake on IPv6, which makes
  /// a reachable endpoint look dead.
  static Future<ConnectionTask<Socket>> _connectV4First(
      Uri uri, String? proxyHost, int? proxyPort) async {
    if (proxyHost != null) return Socket.startConnect(proxyHost, proxyPort!);
    final target = await _ipv4For(uri.host) ?? uri.host;
    final raw = await Socket.startConnect(target, uri.port);
    final fut = raw.socket.then((s) async {
      if (uri.scheme != 'https') return s;
      try {
        return await SecureSocket.secure(s, host: uri.host)
            .timeout(const Duration(seconds: 8));
      } catch (_) {
        s.destroy();
        rethrow;
      }
    });
    return ConnectionTask.fromSocket(fut, raw.cancel);
  }

  static Future<InternetAddress?> _ipv4For(String host) async {
    final literal = InternetAddress.tryParse(host);
    if (literal != null) {
      return literal.type == InternetAddressType.IPv4 ? literal : null;
    }
    try {
      final addrs =
          await InternetAddress.lookup(host).timeout(const Duration(seconds: 4));
      for (final a in addrs) {
        if (a.type == InternetAddressType.IPv4) return a;
      }
    } catch (_) {}
    return null;
  }

  void close() => _http.close();
}
