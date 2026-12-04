import 'package:flutter/material.dart';

import '../core/format.dart';
import '../data/models.dart';
import '../state/app_state.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';

class QuotasPage extends StatelessWidget {
  final AppState state;
  final VoidCallback onOpenSetup;

  const QuotasPage({super.key, required this.state, required this.onOpenSetup});

  @override
  Widget build(BuildContext context) {
    if (!state.ready) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          EmptyHint(
            icon: Icons.link_rounded,
            title: '还没有连接 Magpie',
            sub: '连接后这里会显示各账号的剩余额度',
            action: FilledButton(onPressed: onOpenSetup, child: const Text('去连接')),
          ),
        ],
      );
    }

    final now = DateTime.now();
    final grouped = <String, List<QuotaEntry>>{};
    for (final q in state.quotas) {
      grouped.putIfAbsent(q.provider, () => []).add(q);
    }
    final keys = grouped.keys.toList()..sort();

    return RefreshIndicator(
      onRefresh: state.loadQuotas,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
        children: [
          Row(
            children: [
              Text('额度',
                  style: TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w700, color: context.textColor)),
              const Spacer(),
              Text(
                state.quotasAt == null ? '读取中…' : '读取于 ${ago(state.quotasAt)}',
                style: TextStyle(fontSize: 12, color: context.subColor),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (state.quotasError != null) ...[
            ErrorBanner(state.quotasError!, onRetry: state.loadQuotas),
            const SizedBox(height: 12),
          ],
          if (state.quotas.isEmpty && state.quotasError == null)
            const Card(
              child: EmptyHint(
                icon: Icons.donut_large_rounded,
                title: '还没有额度信息',
                sub: '在 Magpie 里配好账号并登录后，这里会自动出现',
              ),
            )
          else
            for (final key in keys) ...[
              _ProviderGroup(
                entries: grouped[key]!,
                now: now,
              ),
              const SizedBox(height: 12),
            ],
          const SizedBox(height: 2),
          Center(
            child: Text(
              '额度由 Magpie 从各平台读取，可能有几分钟延迟',
              style: TextStyle(fontSize: 11, color: context.subColor),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProviderGroup extends StatelessWidget {
  final List<QuotaEntry> entries;
  final DateTime now;

  const _ProviderGroup({required this.entries, required this.now});

  @override
  Widget build(BuildContext context) {
    final first = entries.first;
    final title = first.name.isNotEmpty ? first.name : prettyId(first.provider);
    return SectionCard(
      title: title,
      caption: entries.length > 1 ? '${entries.length} 个账号' : null,
      child: Column(
        children: [
          for (var i = 0; i < entries.length; i++) ...[
            if (i > 0) Divider(height: 22, color: context.line),
            _AccountCard(entry: entries[i], now: now, headerName: title),
          ],
        ],
      ),
    );
  }
}

class _AccountCard extends StatelessWidget {
  final QuotaEntry entry;
  final DateTime now;
  final String headerName;

  const _AccountCard({required this.entry, required this.now, required this.headerName});

  @override
  Widget build(BuildContext context) {
    final user = entry.user ?? '';
    final hasUser = user.isNotEmpty && user != '..' && user != 'na';
    final title = hasUser ? user : headerName;
    final initial = title.isEmpty ? '?' : String.fromCharCode(title.runes.first).toUpperCase();
    final meta = entry.plan != null && entry.plan!.isNotEmpty ? entry.plan! : '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (hasUser)
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: context.accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(initial,
                    style: TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w700, color: context.accent)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: context.textColor)),
                    if (meta.isNotEmpty)
                      Text(meta,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 11, color: context.subColor)),
                  ],
                ),
              ),
              if (entry.balance != null) Pill('余额 ${entry.balance}', context.accent),
            ],
          )
        else if (meta.isNotEmpty || entry.balance != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(meta,
                      style: TextStyle(fontSize: 11.5, color: context.subColor)),
                ),
                if (entry.balance != null) Pill('余额 ${entry.balance}', context.accent),
              ],
            ),
          ),
        if (entry.windows.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              entry.balance != null ? '按余额计费，没有额度窗口' : '没有额度窗口',
              style: TextStyle(fontSize: 12, color: context.subColor),
            ),
          )
        else
          for (final w in entry.windows) QuotaBar(window: w, now: now),
      ],
    );
  }
}