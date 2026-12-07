import 'package:flutter/material.dart';

import '../core/app_settings.dart';
import '../core/format.dart';
import '../data/api.dart';
import '../state/app_state.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';

class SetupPage extends StatefulWidget {
  final AppState state;

  const SetupPage({super.key, required this.state});

  @override
  State<SetupPage> createState() => _SetupPageState();
}

class _SetupPageState extends State<SetupPage> {
  late final TextEditingController _server =
      TextEditingController(text: widget.state.settings.server);
  late final TextEditingController _backup =
      TextEditingController(text: widget.state.settings.backup);
  late final TextEditingController _key =
      TextEditingController(text: widget.state.settings.key);
  late double _interval = widget.state.settings.liveSeconds.toDouble();
  bool _obscure = true;
  bool _testing = false;
  bool _saving = false;
  String? _result;
  bool _ok = false;
  bool _saveFailed = false;

  AppState get s => widget.state;

  @override
  void dispose() {
    _server.dispose();
    _backup.dispose();
    _key.dispose();
    super.dispose();
  }

  Future<void> _test() async {
    final server = AppSettings.normalizeServer(_server.text);
    final backup = AppSettings.normalizeServer(_backup.text);
    final key = _key.text.trim();
    if (server.isEmpty || key.isEmpty) {
      setState(() {
        _ok = false;
        _result = '请先填写地址和密钥';
      });
      return;
    }
    setState(() {
      _testing = true;
      _result = null;
      _saveFailed = false;
    });
    final api = MagpieApi([server, if (backup.isNotEmpty) backup], key);
    try {
      final u = await api.probe();
      if (!mounted) return;
      final where = api.onBackup ? '备用地址' : (backup.isEmpty ? '' : '主用地址');
      setState(() {
        _ok = true;
        _result = '连接成功${where.isEmpty ? '' : '（$where）'}：'
            '今日 ${fullNum(u.calls)} 次调用 · ${fmtCredits(u.credits)} 积分';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _ok = false;
        _result = '连接失败：$e';
      });
    } finally {
      api.close();
      if (mounted) setState(() => _testing = false);
    }
  }

  Future<void> _save() async {
    final server = AppSettings.normalizeServer(_server.text);
    final backup = AppSettings.normalizeServer(_backup.text);
    final key = _key.text.trim();
    if (server.isEmpty || key.isEmpty) {
      setState(() {
        _ok = false;
        _result = '请先填写地址和密钥';
      });
      return;
    }
    setState(() {
      _saving = true;
      _result = null;
      _saveFailed = false;
    });
    await s.updateSettings(
      AppSettings(
        server: server,
        backup: backup,
        key: key,
        liveSeconds: _interval.round(),
      ),
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (s.connectError == null && s.today != null) {
      setState(() {
        _ok = true;
        _result = '已保存并连接，数据会自动刷新';
      });
    } else if (s.connectError != null) {
      setState(() {
        _ok = false;
        _saveFailed = true;
        _result = '保存了，但暂时连不上：${s.connectError}';
      });
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('设置已保存'), duration: Duration(seconds: 2)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final connected = s.ready && s.today != null && s.todayError == null;
    final via = s.api.hasBackup ? (s.api.onBackup ? '公网备用' : '内网') : '';

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
      children: [
        Row(
          children: [
            Pill(
              connected ? (via.isEmpty ? '已连接' : '已连接 · $via') : (s.ready ? '连接中' : '未连接'),
              connected ? context.good : (s.ready ? context.warn : context.subColor),
              dot: true,
            ),
            const SizedBox(width: 8),
            if (connected)
              Expanded(
                child: Text(
                  '${periodLabel(s.period)} ${fullNum(s.today!.calls)} 次 · 更新于 ${ago(s.todayAt)}',
                  style: TextStyle(fontSize: 12, color: context.subColor),
                  overflow: TextOverflow.ellipsis,
                ),
              )
            else
              Expanded(
                child: Text(
                  s.connectError ?? '填写下面两项即可连接',
                  style: TextStyle(fontSize: 12, color: context.subColor),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
        ),
        const SizedBox(height: 14),
        SectionCard(
          title: '网关地址',
          caption: '内网地址为主，连不上时自动改用备用地址',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _server,
                keyboardType: TextInputType.url,
                autocorrect: false,
                enableSuggestions: false,
                style: monoStyle(13.5, color: context.textColor),
                decoration: const InputDecoration(
                  labelText: '主用 · 内网地址',
                  hintText: 'http://192.168.1.8:3425',
                  prefixIcon: Icon(Icons.computer_rounded, size: 19),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _backup,
                keyboardType: TextInputType.url,
                autocorrect: false,
                enableSuggestions: false,
                style: monoStyle(13.5, color: context.textColor),
                decoration: const InputDecoration(
                  labelText: '备用 · 公网地址（可留空）',
                  hintText: 'https://magpie.ai77.top',
                  prefixIcon: Icon(Icons.cloud_outlined, size: 19),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _key,
                obscureText: _obscure,
                autocorrect: false,
                enableSuggestions: false,
                style: monoStyle(13.5, color: context.textColor),
                decoration: InputDecoration(
                  hintText: '网关密钥（sk-magpie-key-…）',
                  prefixIcon: const Icon(Icons.key_rounded, size: 19),
                  suffixIcon: IconButton(
                    onPressed: () => setState(() => _obscure = !_obscure),
                    icon: Icon(
                      _obscure ? Icons.visibility_rounded : Icons.visibility_off_rounded,
                      size: 19,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Text('实时刷新',
                      style: TextStyle(fontSize: 13, color: context.textColor)),
                  const Spacer(),
                  Text('每 ${_interval.round()} 秒',
                      style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: context.accent)),
                ],
              ),
              Slider(
                value: _interval,
                min: 1,
                max: 10,
                divisions: 9,
                activeColor: context.accent,
                label: '${_interval.round()}s',
                onChanged: (v) => setState(() => _interval = v),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _testing || _saving ? null : _test,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 48),
                        side: BorderSide(color: context.line),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                        foregroundColor: context.textColor,
                      ),
                      child: _testing
                          ? const SizedBox(
                              width: 17,
                              height: 17,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('测试连接'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: _saving ? null : _save,
                      child: _saving
                          ? const SizedBox(
                              width: 17,
                              height: 17,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('保存并连接'),
                    ),
                  ),
                ],
              ),
              if (_result != null && !(_saveFailed && connected)) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                  decoration: BoxDecoration(
                    color: (_ok ? context.good : context.bad).withValues(alpha: 0.09),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(_ok ? Icons.check_circle_rounded : Icons.error_rounded,
                          size: 17, color: _ok ? context.good : context.bad),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(_result!,
                            style: TextStyle(
                                fontSize: 12,
                                color: context.textColor,
                                height: 1.4)),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        const _HelpCard(),
        const SizedBox(height: 18),
        Center(
          child: Text('Magpie Pulse · 内网直连 · 公网备用',
              style: TextStyle(fontSize: 11, color: context.subColor)),
        ),
      ],
    );
  }
}

class _HelpCard extends StatelessWidget {
  const _HelpCard();

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: '怎么打开局域网访问',
      caption: '用 Magpie 自带的网关，不用另开服务',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _line(context, '1', '在 Magpie 窗口里打开 设置 › 网络与共享 › 在局域网共享；'
              '或在终端执行下面这行。'),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            decoration: BoxDecoration(
              color: context.cardAlt,
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: context.line),
            ),
            child: SelectableText(
              'magpie lan on',
              style: monoStyle(12.5, color: context.textColor).copyWith(height: 1.5),
            ),
          ),
          const SizedBox(height: 12),
          _line(context, '2', '复制网关密钥：设置 › 网关密钥里那条 sk-magpie-key-… '
              '（或运行 magpie gateway-key list 查看）。'),
          const SizedBox(height: 8),
          _line(context, '3', '上面填电脑的局域网地址（例如 http://192.168.1.8:3425）和这个密钥。'),
          const SizedBox(height: 10),
          Text(
            '手机和电脑需连同一个 Wi-Fi。这个密钥能读取用量和额度；'
            '想更保险，可用 magpie gateway-key add 手机 --read-only 建一条只读密钥。',
            style: TextStyle(fontSize: 12, color: context.subColor, height: 1.5),
          ),
          const SizedBox(height: 6),
          Text(
            '手机开着代理或 VPN 时，建议把本应用排除在 VPN 之外，'
            '或让局域网地址和备用域名走直连，否则可能连不上。',
            style: TextStyle(fontSize: 12, color: context.subColor, height: 1.5),
          ),
        ],
      ),
    );
  }

  Widget _line(BuildContext context, String n, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 18,
          height: 18,
          margin: const EdgeInsets.only(top: 1),
          decoration: BoxDecoration(
            color: context.accent.withValues(alpha: 0.13),
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(n,
                style: TextStyle(
                    fontSize: 10.5, fontWeight: FontWeight.w700, color: context.accent)),
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Text(text,
              style: TextStyle(fontSize: 12.5, color: context.textColor, height: 1.45)),
        ),
      ],
    );
  }
}