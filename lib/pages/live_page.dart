import 'package:flutter/material.dart';

import '../core/format.dart';
import '../state/app_state.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';

class LivePage extends StatelessWidget {
  final AppState state;
  final VoidCallback onOpenSetup;

  const LivePage({super.key, required this.state, required this.onOpenSetup});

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
            sub: '连接后这里会显示每一条路由与请求',
            action: FilledButton(onPressed: onOpenSetup, child: const Text('去连接')),
          ),
        ],
      );
    }

    final rows = [...state.requests]
      ..sort((a, b) => (b.time ?? DateTime(0)).compareTo(a.time ?? DateTime(0)));

    return RefreshIndicator(
      onRefresh: state.loadRecent,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
        children: [
          Row(
            children: [
              Pill('实时', context.good, dot: true),
              const SizedBox(width: 8),
              Text('每 ${state.settings.liveSeconds}s 刷新',
                  style: TextStyle(fontSize: 12, color: context.subColor)),
              const Spacer(),
              Text(
                state.liveAt == null ? '连接中…' : '更新于 ${ago(state.liveAt)}',
                style: TextStyle(fontSize: 12, color: context.subColor),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (state.liveError != null) ...[
            ErrorBanner(state.liveError!, onRetry: state.loadRecent),
            const SizedBox(height: 12),
          ],
          if (rows.isEmpty)
            const Card(
              child: EmptyHint(
                icon: Icons.bolt_rounded,
                title: '还没有请求',
                sub: '有人调用网关时，这里会一条条出现',
              ),
            )
          else ...[
            Text(
              '最近 ${rows.length} 条 · 点按查看详情',
              style: TextStyle(fontSize: 11.5, color: context.subColor),
            ),
            const SizedBox(height: 8),
            for (var i = 0; i < rows.length; i++) ...[
              if (i > 0) const SizedBox(height: 7),
              RequestCard(
                row: rows[i],
                state: state,
                onTap: () => showRequestDetail(context, state, rows[i]),
              ),
            ],
          ],
        ],
      ),
    );
  }
}