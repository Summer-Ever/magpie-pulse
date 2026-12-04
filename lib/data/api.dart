import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'models.dart';

class ApiException implements Exception {
  final String message;
  const ApiException(this.message);
  @override
  String toString() => message;
}

class MagpieApi {
  final String server;
  final String key;
  final http.Client _http = http.Client();
  String? _cookie;

  MagpieApi(this.server, this.key);

  Uri _uri(String path) => Uri.parse('$server$path');

  Future<void> _handshake() async {
    if (_cookie != null) return;
    final uri = _uri('/?k=${Uri.encodeQueryComponent(key)}');
    late http.StreamedResponse res;
    try {
      final req = http.Request('GET', uri)..followRedirects = false;
      res = await _http.send(req).timeout(const Duration(seconds: 8));
    } on TimeoutException {
      throw const ApiException('连接超时，请检查电脑地址与端口');
    } catch (e) {
      throw ApiException('连不上 Magpie：${_short(e)}');
    }
    // the page redirects or answers with a cookie; the body is not needed
    unawaited(res.stream.drain<void>().catchError((_) {}));
    if (res.statusCode == 401 || res.statusCode == 403) {
      throw const ApiException('密钥不正确');
    }
    if (res.statusCode != 200 && res.statusCode != 302 && res.statusCode != 303) {
      throw ApiException('连接失败：HTTP ${res.statusCode}');
    }
    final raw = res.headers['set-cookie'];
    if (raw != null && raw.isNotEmpty) {
      _cookie = raw.split(';').first;
      return;
    }
    // already signed in with the same key on this host
    if (res.statusCode == 200) {
      final port = uri.hasPort ? uri.port : 80;
      _cookie = 'magpie_web_$port=$key';
      return;
    }
    throw const ApiException('登录被拒绝：没有拿到 Cookie');
  }

  Future<dynamic> _getJson(String path) async {
    await _handshake();
    late http.Response res;
    try {
      res = await _http.get(
        _uri(path),
        headers: {'cookie': _cookie!, 'accept': 'application/json'},
      ).timeout(const Duration(seconds: 10));
    } on TimeoutException {
      throw const ApiException('请求超时，Magpie 可能正忙');
    } catch (e) {
      throw ApiException('网络错误：${_short(e)}');
    }
    if (res.statusCode == 401 || res.statusCode == 403) {
      _cookie = null;
      throw const ApiException('密钥已失效，请在设置里重新填写');
    }
    if (res.statusCode != 200) {
      throw ApiException('Magpie 返回 HTTP ${res.statusCode}');
    }
    final text = utf8.decode(res.bodyBytes);
    try {
      return jsonDecode(text);
    } catch (_) {
      throw const ApiException('返回的内容不是 Magpie 接口，请检查地址');
    }
  }

  Future<UsageSummary> today() async {
    final j = await _getJson('/api/usage?period=today');
    if (j is! Map) throw const ApiException('用量数据格式不对');
    return UsageSummary.fromJson(j.cast<String, dynamic>());
  }

  Future<List<RequestRow>> recent({int limit = 50}) async {
    final j = await _getJson('/api/usage/requests?limit=$limit');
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
    final j = await _getJson('/api/usage/quotas');
    final raw = j is Map ? j['quotas'] ?? j['rows'] : j;
    final out = <QuotaEntry>[];
    if (raw is List) {
      for (final e in raw) {
        if (e is Map) out.add(QuotaEntry.fromJson(e.cast<String, dynamic>()));
      }
    }
    return out;
  }

  Future<MetaNames> meta() async {
    final j = await _getJson('/api/state');
    if (j is! Map) return MetaNames.empty;
    return MetaNames.fromJson(j.cast<String, dynamic>());
  }

  /// A throwaway call used by the settings screen's Test button.
  Future<UsageSummary> probe() async {
    await _handshake();
    return today();
  }

  static String _short(Object e) {
    final s = e.toString();
    return s.length <= 90 ? s : '${s.substring(0, 90)}…';
  }

  void close() => _http.close();
}