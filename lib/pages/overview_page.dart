import 'package:flutter/material.dart';

import '../core/format.dart';
import '../data/models.dart';
import '../state/app_state.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';

class OverviewPage extends StatelessWidget {
  final AppState state;
  final VoidCallback onOpenLive;
  final VoidCallback onOpenSetup;

  const OverviewPage({
    super.key,
    required this.state,
    required this.onOpenLive,
    required this.onOpenSetup,
  });

  @override
  Widget build(BuildContext context) {
    if (!state.ready) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          _ConnectCard(onOpenSetup: onOpenSetup),
          const SizedBox(height: 12),
          const _TipsCard(),
        ],
      );
    }

    final u = state.today;
    final recent = [...state.requests]
      ..sort((a, b) => (b.time ?? DateTime(0)).compareTo(a.time ?? DateTime(0)));

    return RefreshIndicator(
      onRefresh: () => state.refreshAll(quiet: true),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          if (state.todayError != null) ...[
            ErrorBanner(state.todayError!, onRetry: state.loadToday),
            const SizedBox(height: 12),
          ],
          if (u == null)
            const Card(child: LoadingBlock())
          else ...[
            _HeroCard(u: u),
            const SizedBox(height: 12),
            SectionCard(
              title: '今日调用',
              caption: '按小时 · 点按柱子看该时段',
              child: MiniBars(u.series),
            ),
            const SizedBox(height: 12),
            _TopCard(state: state, usage: u),
            const SizedBox(height: 12),
            SectionCard(
              title: '最近路由',
              caption: '点按查看详情',
              trailing: TextButton(
                onPressed: onOpenLive,
                style: TextButton.styleFrom(
                  foregroundColor: context.accent,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  minimumSize: const Size(0, 32),
                ),
                child: const Text('全部', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
              ),
              child: recent.isEmpty
                  ? Text('还没有请求',
                      style: TextStyle(fontSize: 12.5, color: context.subColor))
                  : Column(
                      children: [
                        for (var i = 0; i < recent.length && i < 5; i++) ...[
                          if (i > 0) const SizedBox(height: 7),
                          RequestCard(
                            row: recent[i],
                            state: state,
                            compact: true,
                            onTap: () => showRequestDetail(context, state, recent[i]),
                          ),
                        ],
                      ],
                    ),
            ),
            const SizedBox(height: 14),
            Center(
              child: Text(
                '更新于 ${state.todayAt == null ? '—' : clock(state.todayAt!)} · 下拉刷新',
                style: TextStyle(fontSize: 11, color: context.subColor),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _HeroCard extends StatefulWidget {
  final UsageSummary u;

  const _HeroCard({required this.u});

  @override
  State<_HeroCard> createState() => _HeroCardState();
}

class _HeroCardState extends State<_HeroCard> {
  bool _withCache = true;

  @override
  Widget build(BuildContext context) {
    final u = widget.u;
    final accent = context.accent;
    final accent2 = context.accent2;
    const white = Colors.white;
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(accent, accent2, 0.15)!,
            Color.lerp(accent2, const Color(0xFF4B2FA8), 0.45)!,
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.25),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('今日 · Token',
                  style: TextStyle(
                      fontSize: 12, color: white.withValues(alpha: 0.85), fontWeight: FontWeight.w600)),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  u.errors > 0 ? '错误 ${u.errors}' : '运行正常',
                  style: TextStyle(
                      fontSize: 10.5,
                      color: white.withValues(alpha: 0.95),
                      fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                compactNum(u.input + u.output + (_withCache ? u.cacheTokens : 0)),
                style: numStyle(42, color: white),
              ),
              const SizedBox(width: 6),
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text('tokens',
                    style: TextStyle(fontSize: 13, color: white.withValues(alpha: 0.75))),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Row(
            children: [
              Expanded(
                child: Text(
                  '调用 ${fullNum(u.calls)} 次 · 输入 '
                  '${compactTokens(_withCache ? u.input + u.cacheTokens : u.input)}'
                  ' · 输出 ${compactTokens(u.output)}',
                  style: TextStyle(fontSize: 11.5, color: white.withValues(alpha: 0.75)),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () => setState(() => _withCache = !_withCache),
                behavior: HitTestBehavior.opaque,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(7, 3, 8, 3),
                  decoration: BoxDecoration(
                    color: white.withValues(alpha: _withCache ? 0.3 : 0.14),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _withCache ? Icons.layers_rounded : Icons.layers_outlined,
                        size: 11,
                        color: white.withValues(alpha: 0.92),
                      ),
                      const SizedBox(width: 3),
                      Text(
                        _withCache ? '含缓存' : '不含缓存',
                        style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: white.withValues(alpha: 0.92)),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: _heroStat('积分', fmtCredits(u.credits))),
              Expanded(child: _heroStat('花费', fmtCost(u.cost))),
              Expanded(child: _heroStat('重试', '${u.retried}')),
              Expanded(child: _heroStat('取消', '${u.canceled}')),
            ],
          ),
        ],
      ),
    );
  }

  Widget _heroStat(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(value, style: numStyle(17, color: Colors.white)),
        const SizedBox(height: 2),
        Text(label,
            style: TextStyle(fontSize: 10.5, color: Colors.white.withValues(alpha: 0.7))),
      ],
    );
  }
}

class _TopCard extends StatefulWidget {
  final AppState state;
  final UsageSummary usage;

  const _TopCard({required this.state, required this.usage});

  @override
  State<_TopCard> createState() => _TopCardState();
}

class _TopCardState extends State<_TopCard> {
  bool _models = true;

  @override
  Widget build(BuildContext context) {
    final list = _models ? widget.usage.models : widget.usage.agents;
    final sorted = [...list]..sort((a, b) => b.calls.compareTo(a.calls));
    var max = 0;
    for (final b in sorted) {
      if (b.calls > max) max = b.calls;
    }
    final color = _models ? context.accent : context.accent2;

    return SectionCard(
      title: _models ? '模型用量' : '代理用量',
      caption: '今日 · 按调用次数',
      trailing: Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: context.cardAlt,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: context.line),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [_seg('模型', true), _seg('代理', false)],
        ),
      ),
      child: sorted.isEmpty
          ? Text('暂无数据', style: TextStyle(fontSize: 12.5, color: context.subColor))
          : Column(
              children: [
                for (var i = 0; i < sorted.length && i < 5; i++)
                  RankRow(
                    name: _models ? sorted[i].name : widget.state.agentName(sorted[i].name),
                    sub: _models ? _origin(sorted[i]) : null,
                    value: '${compactNum(sorted[i].calls)} 次',
                    fraction: max <= 0 ? 0 : sorted[i].calls / max,
                    color: color,
                  ),
              ],
            ),
    );
  }

  String? _origin(Breakdown b) {
    final provider = b.provider.isEmpty ? '' : widget.state.providerName(b.provider);
    var account = accountName(b.account);
    if (account.isEmpty) account = accountName(_fallbackAccount(b));
    if (account.isEmpty) account = _fallbackQuotaUser(b);
    if (widget.state.hideAccounts) account = maskAll(account);
    if (provider.isEmpty) return account.isEmpty ? null : account;
    if (account.isEmpty) return provider;
    return '$provider · $account';
  }

  /// When the model row has no host, borrow the provider's account from the
  /// usage payload so single-account providers are labelled too.
  String _fallbackAccount(Breakdown b) {
    if (b.provider.isEmpty) return '';
    final peers = [
      for (final a in widget.usage.accounts)
        if (a.provider == b.provider && a.account.isNotEmpty) a,
    ];
    if (peers.isEmpty) return '';
    peers.sort((x, y) => y.calls.compareTo(x.calls));
    return peers.first.account;
  }

  /// Usage sometimes drops the account (e.g. Trae CN reports `..`); fall back
  /// to the quotas payload when the provider has exactly one named account.
  String _fallbackQuotaUser(Breakdown b) {
    if (b.provider.isEmpty) return '';
    final users = <String>{};
    for (final q in widget.state.quotas) {
      if (q.provider != b.provider) continue;
      final u = accountName(q.user ?? '');
      if (u.isNotEmpty) users.add(u);
    }
    return users.length == 1 ? users.first : '';
  }

  Widget _seg(String label, bool models) {
    final active = _models == models;
    return GestureDetector(
      onTap: () => setState(() => _models = models),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
        decoration: BoxDecoration(
          color: active ? context.accent.withValues(alpha: 0.16) : Colors.transparent,
          borderRadius: BorderRadius.circular(7),
        ),
        child: Text(label,
            style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: active ? context.accent : context.subColor)),
      ),
    );
  }
}

class _ConnectCard extends StatelessWidget {
  final VoidCallback onOpenSetup;

  const _ConnectCard({required this.onOpenSetup});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 20, 18, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [context.accent, context.accent2]),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: const Icon(Icons.radar_rounded, color: Colors.white, size: 23),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('还没连接 Magpie',
                          style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: context.textColor)),
                      const SizedBox(height: 2),
                      Text('连接电脑上的网关后即可实时查看',
                          style: TextStyle(fontSize: 12, color: context.subColor)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _step(context, '1', '在 Magpie 里打开 设置 › 网络与共享 › 在局域网共享，或运行 magpie lan on'),
            const SizedBox(height: 9),
            _step(context, '2', '把电脑的局域网地址（如 http://192.168.1.8:3425）和网关密钥填进设置'),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: onOpenSetup,
                icon: const Icon(Icons.link_rounded, size: 19),
                label: const Text('去连接'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _step(BuildContext context, String n, String text) {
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
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: context.accent)),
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

class _TipsCard extends StatelessWidget {
  const _TipsCard();

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: '小提示',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _line(context, '手机和电脑要在同一个 Wi-Fi 下。'),
          _line(context, '用 Magpie 自带的网关（3425），在设置里打开「在局域网共享」即可。'),
          _line(context, '密钥是网关密钥 sk-magpie-key-…，只保存在这台手机上。'),
        ],
      ),
    );
  }

  Widget _line(BuildContext context, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Container(
              width: 4,
              height: 4,
              decoration: BoxDecoration(color: context.subColor, shape: BoxShape.circle),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text,
                style: TextStyle(fontSize: 12.5, color: context.subColor, height: 1.45)),
          ),
        ],
      ),
    );
  }
}