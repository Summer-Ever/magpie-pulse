import 'package:flutter/material.dart';

import '../core/format.dart';
import '../data/models.dart';
import '../state/app_state.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';

class QuotasPage extends StatefulWidget {
  final AppState state;
  final VoidCallback onOpenSetup;

  const QuotasPage({super.key, required this.state, required this.onOpenSetup});

  @override
  State<QuotasPage> createState() => _QuotasPageState();
}

class _QuotasPageState extends State<QuotasPage> {
  bool _showHidden = false;
  bool _showUsed = false;

  AppState get s => widget.state;

  @override
  Widget build(BuildContext context) {
    if (!s.ready) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          EmptyHint(
            icon: Icons.link_rounded,
            title: '还没有连接 Magpie',
            sub: '连接后这里会显示各账号的剩余额度',
            action: FilledButton(onPressed: widget.onOpenSetup, child: const Text('去连接')),
          ),
        ],
      );
    }

    final now = DateTime.now();
    final visible = s.visibleQuotas;
    final hidden = s.hiddenQuotas;

    return RefreshIndicator(
      onRefresh: s.loadQuotas,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      if (visible.length > 1)
                        Expanded(
                          child: Text('拖动手柄排序 · 菜单可隐藏',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 11, color: context.subColor)),
                        )
                      else
                        const Spacer(),
                      TextButton.icon(
                        onPressed: () => setState(() => _showUsed = !_showUsed),
                        icon: const Icon(Icons.swap_vert_rounded, size: 15),
                        label: Text(_showUsed ? '显示剩余' : '显示已用'),
                        style: TextButton.styleFrom(
                          foregroundColor: context.accent,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          minimumSize: const Size(0, 30),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          textStyle: const TextStyle(
                              fontSize: 11.5, fontWeight: FontWeight.w700),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        s.quotasAt == null ? '读取中…' : '读取于 ${ago(s.quotasAt)}',
                        style: TextStyle(fontSize: 12, color: context.subColor),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (s.quotasError != null) ...[
                    ErrorBanner(s.quotasError!, onRetry: s.loadQuotas),
                    const SizedBox(height: 12),
                  ],
                  if (s.quotas.isEmpty && s.quotasError == null)
                    const Card(
                      child: EmptyHint(
                        icon: Icons.donut_large_rounded,
                        title: '还没有额度信息',
                        sub: '在 Magpie 里配好账号并登录后，这里会自动出现',
                      ),
                    )
                  else if (visible.isEmpty)
                    Card(
                      child: EmptyHint(
                        icon: Icons.visibility_off_rounded,
                        title: '额度都已隐藏',
                        sub: '在下方「已隐藏」里可以恢复',
                      ),
                    ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverReorderableList(
              itemCount: visible.length,
              onReorder: (oldIndex, newIndex) => s.reorderQuotas(oldIndex, newIndex),
              itemBuilder: (context, i) {
                final entry = visible[i];
                return Padding(
                  key: ValueKey(entry.key),
                  padding: const EdgeInsets.only(top: 12),
                  child: _QuotaCard(
                    entry: entry,
                    now: now,
                    state: s,
                    dragIndex: i,
                    showUsed: _showUsed,
                    onHide: () => s.hideQuota(entry),
                  ),
                );
              },
            ),
          ),
          if (hidden.isNotEmpty)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              sliver: SliverToBoxAdapter(
                child: _HiddenCard(
                  entries: hidden,
                  hideAccounts: s.hideAccounts,
                  expanded: _showHidden,
                  onToggle: () => setState(() => _showHidden = !_showHidden),
                  onRestore: (e) => s.showQuota(e),
                ),
              ),
            ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            sliver: SliverToBoxAdapter(
              child: Center(
                child: Text(
                  '额度由 Magpie 从各平台读取，可能有几分钟延迟',
                  style: TextStyle(fontSize: 11, color: context.subColor),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuotaCard extends StatelessWidget {
  final QuotaEntry entry;
  final DateTime now;
  final AppState state;
  final int dragIndex;
  final bool showUsed;
  final VoidCallback onHide;

  const _QuotaCard({
    required this.entry,
    required this.now,
    required this.state,
    required this.dragIndex,
    required this.showUsed,
    required this.onHide,
  });

  @override
  Widget build(BuildContext context) {
    final providerTitle = entry.name.isNotEmpty
        ? entry.name
        : state.providerName(entry.provider);

    return SectionCard(
      title: providerTitle,
      caption: _accountLine(entry),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _MenuButton(onHide: onHide),
          ReorderableDragStartListener(
            index: dragIndex,
            child: Padding(
              padding: const EdgeInsets.only(left: 2),
              child: Icon(Icons.drag_handle_rounded, size: 20, color: context.subColor),
            ),
          ),
        ],
      ),
      child: _QuotaBody(entry: entry, now: now, showUsed: showUsed),
    );
  }

  String? _accountLine(QuotaEntry e) {
    final user = accountName(e.user ?? '');
    final shown = state.hideAccounts ? maskAll(user) : user;
    final plan = e.plan != null && e.plan!.isNotEmpty ? e.plan! : '';
    final parts = [
      if (shown.isNotEmpty) shown,
      if (plan.isNotEmpty && plan != 'Credits') plan,
    ];
    if (parts.isEmpty) return null;
    return parts.join(' · ');
  }
}

class _QuotaBody extends StatelessWidget {
  final QuotaEntry entry;
  final DateTime now;
  final bool showUsed;

  const _QuotaBody({required this.entry, required this.now, required this.showUsed});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (entry.balance != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 2),
            child: Row(
              children: [
                Text('余额',
                    style: TextStyle(fontSize: 11.5, color: context.subColor)),
                const SizedBox(width: 6),
                Pill(entry.balance!, context.accent),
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
          for (final w in entry.windows) QuotaBar(window: w, now: now, showUsed: showUsed),
      ],
    );
  }
}

class _MenuButton extends StatelessWidget {
  final VoidCallback onHide;

  const _MenuButton({required this.onHide});

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: '更多',
      padding: EdgeInsets.zero,
      iconSize: 18,
      icon: Icon(Icons.more_horiz_rounded, color: context.subColor),
      onSelected: (v) {
        if (v == 'hide') onHide();
      },
      itemBuilder: (context) => const [
        PopupMenuItem(
          value: 'hide',
          child: Row(
            children: [
              Icon(Icons.visibility_off_outlined, size: 18),
              SizedBox(width: 10),
              Text('隐藏这项'),
            ],
          ),
        ),
      ],
    );
  }
}

class _HiddenCard extends StatelessWidget {
  final List<QuotaEntry> entries;
  final bool hideAccounts;
  final bool expanded;
  final VoidCallback onToggle;
  final ValueChanged<QuotaEntry> onRestore;

  const _HiddenCard({
    required this.entries,
    required this.hideAccounts,
    required this.expanded,
    required this.onToggle,
    required this.onRestore,
  });

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: '已隐藏',
      caption: '${entries.length} 项',
      trailing: TextButton(
        onPressed: onToggle,
        style: TextButton.styleFrom(
          foregroundColor: context.accent,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          minimumSize: const Size(0, 32),
        ),
        child: Text(expanded ? '收起' : '展开',
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
      ),
      child: !expanded
          ? Text('隐藏的额度不会显示在上方，可随时恢复',
              style: TextStyle(fontSize: 12, color: context.subColor))
          : Column(
              children: [
                for (var i = 0; i < entries.length; i++) ...[
                  if (i > 0) Divider(height: 18, color: context.line),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              entries[i].name.isNotEmpty
                                  ? entries[i].name
                                  : prettyId(entries[i].provider),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: context.textColor),
                            ),
                            if (accountName(entries[i].user ?? '').isNotEmpty)
                              Text(
                                hideAccounts
                                    ? maskAll(accountName(entries[i].user ?? ''))
                                    : accountName(entries[i].user ?? ''),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    fontSize: 11, color: context.subColor),
                              ),
                          ],
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () => onRestore(entries[i]),
                        icon: const Icon(Icons.visibility_outlined, size: 17),
                        label: const Text('恢复'),
                        style: TextButton.styleFrom(
                          foregroundColor: context.accent,
                          visualDensity: VisualDensity.compact,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
    );
  }
}
