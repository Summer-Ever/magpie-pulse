import 'package:flutter/material.dart';

import '../core/format.dart';
import '../data/models.dart';
import '../state/app_state.dart';
import 'theme.dart';

class SectionCard extends StatelessWidget {
  final String title;
  final String? caption;
  final Widget? captionWidget;
  final Widget? trailing;
  final Widget child;
  final EdgeInsets padding;

  const SectionCard({
    super.key,
    required this.title,
    this.caption,
    this.captionWidget,
    this.trailing,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(16, 14, 16, 16),
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: context.textColor)),
                      if (captionWidget != null) ...[
                        const SizedBox(height: 2),
                        captionWidget!,
                      ] else if (caption != null) ...[
                        const SizedBox(height: 2),
                        Text(caption!,
                            style: TextStyle(fontSize: 11.5, color: context.subColor)),
                      ],
                    ],
                  ),
                ),
                ?trailing,
              ],
            ),
            const SizedBox(height: 14),
            child,
          ],
        ),
      ),
    );
  }
}

/// A dropdown that matches the app's panels: rounded, bordered, using the
/// card colour, with the selected row in the accent colour. The stock menu
/// reads as a foreign surface beside the rest of the UI.
class PulseMenuButton<T> extends StatelessWidget {
  final T? value;
  final List<(T, String)> options;
  final ValueChanged<T> onSelected;
  final Widget child;
  final String tooltip;

  const PulseMenuButton({
    super.key,
    required this.value,
    required this.options,
    required this.onSelected,
    required this.child,
    this.tooltip = '',
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: PopupMenuButton<T>(
        initialValue: value,
        onSelected: onSelected,
        tooltip: tooltip,
        position: PopupMenuPosition.under,
        padding: EdgeInsets.zero,
        color: context.card,
        elevation: 10,
        shadowColor: Colors.black.withValues(alpha: 0.22),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: context.line),
        ),
        itemBuilder: (context) => [
          for (final (v, label) in options)
            PopupMenuItem<T>(
              value: v,
              height: 40,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 18,
                    child: v == value
                        ? Icon(Icons.check_rounded, size: 16, color: context.accent)
                        : null,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: v == value ? FontWeight.w600 : FontWeight.w500,
                      color: v == value ? context.accent : context.textColor,
                    ),
                  ),
                ],
              ),
            ),
        ],
        child: child,
      ),
    );
  }
}

class Pill extends StatelessWidget {
  final String text;
  final Color color;
  final bool dot;
  final IconData? icon;

  const Pill(this.text, this.color, {super.key, this.dot = false, this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dot) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 5),
          ],
          if (icon != null) ...[
            Icon(icon, size: 12, color: color),
            const SizedBox(width: 4),
          ],
          Text(text,
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color)),
        ],
      ),
    );
  }
}

class StatTile extends StatelessWidget {
  final String label;
  final String value;
  final String? sub;
  final Color color;
  final IconData icon;

  const StatTile({
    super.key,
    required this.label,
    required this.value,
    this.sub,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 11, 12, 11),
      decoration: BoxDecoration(
        color: context.cardAlt,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.line.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(icon, size: 13, color: color),
              const SizedBox(width: 5),
              Expanded(
                child: Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 11.5,
                        color: context.subColor,
                        fontWeight: FontWeight.w500)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value, style: numStyle(20, color: context.textColor)),
          ),
          if (sub != null) ...[
            const SizedBox(height: 2),
            Text(sub!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 10.5, color: context.subColor)),
          ],
        ],
      ),
    );
  }
}

class ErrorBanner extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;

  const ErrorBanner(this.message, {super.key, this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 11, 8, 11),
      decoration: BoxDecoration(
        color: context.bad.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.bad.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(Icons.wifi_off_rounded, size: 17, color: context.bad),
          const SizedBox(width: 9),
          Expanded(
            child: Text(message,
                style: TextStyle(fontSize: 12.5, color: context.textColor, height: 1.35)),
          ),
          if (onRetry != null)
            TextButton(
              onPressed: onRetry,
              style: TextButton.styleFrom(
                foregroundColor: context.bad,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                minimumSize: const Size(0, 32),
              ),
              child: const Text('重试', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
            ),
        ],
      ),
    );
  }
}

class EmptyHint extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? sub;
  final Widget? action;

  const EmptyHint(
      {super.key, required this.icon, required this.title, this.sub, this.action});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 42, horizontal: 24),
      child: Column(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: context.accent.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 24, color: context.accent),
          ),
          const SizedBox(height: 14),
          Text(title,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: context.textColor)),
          if (sub != null) ...[
            const SizedBox(height: 5),
            Text(sub!,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12.5, color: context.subColor, height: 1.4)),
          ],
          if (action != null) ...[const SizedBox(height: 14), action!],
        ],
      ),
    );
  }
}

class LoadingBlock extends StatelessWidget {
  const LoadingBlock({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 56),
      child: Center(
        child: SizedBox(
          width: 26,
          height: 26,
          child: CircularProgressIndicator(
            strokeWidth: 2.4,
            color: context.accent.withValues(alpha: 0.8),
          ),
        ),
      ),
    );
  }
}

class MiniBars extends StatefulWidget {
  final List<SeriesPoint> points;
  final String bucket;

  const MiniBars(this.points, {super.key, this.bucket = 'hour'});

  @override
  State<MiniBars> createState() => _MiniBarsState();
}

class _MiniBarsState extends State<MiniBars> {
  int? _selected;

  @override
  void didUpdateWidget(covariant MiniBars old) {
    super.didUpdateWidget(old);
    if (old.points.length != widget.points.length) _selected = null;
  }

  @override
  Widget build(BuildContext context) {
    final pts = widget.points;
    if (pts.isEmpty) {
      return const EmptyHint(icon: Icons.query_stats_rounded, title: '今天还没有用量');
    }
    var max = 0;
    for (final p in pts) {
      if (p.calls > max) max = p.calls;
    }
    final sel = _selected != null && _selected! < pts.length ? _selected : null;
    final shown = sel ?? pts.length - 1;
    final point = pts[shown];
    final accent = context.accent;
    final accent2 = context.accent2;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 108,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var i = 0; i < pts.length; i++) ...[
                if (i > 0) const SizedBox(width: 2.5),
                Expanded(
                  child: _Bar(
                    ratio: max <= 0 ? 0 : pts[i].calls / max,
                    errors: pts[i].errors,
                    active: i == shown,
                    accent: accent,
                    accent2: accent2,
                    onTap: () => setState(() => _selected = i),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 9),
        Row(
          children: [
            Text(pts.first.label,
                style: TextStyle(fontSize: 10, color: context.subColor)),
            const Spacer(),
            Text(
              '${point.label} ${bucketUnit(widget.bucket)} · ${point.calls} 次 · '
              '${point.errors > 0 ? '错 ${point.errors}' : fmtCost(point.cost)}',
              style: TextStyle(
                  fontSize: 11.5,
                  color: point.errors > 0 ? context.bad : context.subColor,
                  fontWeight: FontWeight.w600),
            ),
            const Spacer(),
            Text(pts.last.label,
                style: TextStyle(fontSize: 10, color: context.subColor)),
          ],
        ),
      ],
    );
  }
}

class _Bar extends StatelessWidget {
  final double ratio;
  final int errors;
  final bool active;
  final Color accent;
  final Color accent2;
  final VoidCallback onTap;

  const _Bar({
    required this.ratio,
    required this.errors,
    required this.active,
    required this.accent,
    required this.accent2,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    const full = 88.0;
    final h = ratio <= 0 ? 2.0 : (4 + ratio * (full - 4));
    final color = Color.lerp(accent, accent2, ratio.clamp(0.0, 1.0))!;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          if (errors > 0)
            Container(
              width: 5,
              height: 5,
              margin: const EdgeInsets.only(bottom: 2),
              decoration: BoxDecoration(
                  color: context.bad, borderRadius: BorderRadius.circular(2)),
            ),
          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            height: h,
            decoration: BoxDecoration(
              color: ratio <= 0
                  ? context.line
                  : color.withValues(alpha: active ? 1 : 0.5),
              borderRadius: BorderRadius.vertical(top: Radius.circular(3)),
            ),
          ),
        ],
      ),
    );
  }
}

class RankRow extends StatelessWidget {
  final String name;
  final String? sub;
  final String value;
  final double fraction;
  final Color color;

  const RankRow({
    super.key,
    required this.name,
    this.sub,
    required this.value,
    required this.fraction,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: monoStyle(12.5, color: context.textColor)),
                    if (sub != null && sub!.isNotEmpty) ...[
                      const SizedBox(height: 1),
                      Text(sub!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 10.5, color: context.subColor)),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Text(value,
                  style: numStyle(12.5, color: context.subColor, weight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: SizedBox(
              height: 4,
              child: Stack(
                children: [
                  Container(color: context.line.withValues(alpha: 0.7)),
                  FractionallySizedBox(
                    widthFactor: fraction.clamp(0.02, 1.0),
                    child: Container(color: color),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class QuotaBar extends StatelessWidget {
  final QuotaWindow window;
  final DateTime now;
  final bool showUsed;

  const QuotaBar({
    super.key,
    required this.window,
    required this.now,
    this.showUsed = false,
  });

  @override
  Widget build(BuildContext context) {
    final used = window.usedAmount;
    final cap = window.cap;
    final usedRatio = cap <= 0 ? 0.0 : ratio(used, cap);
    final remaining = cap <= 0 ? 0.0 : (cap - used).clamp(0.0, cap).toDouble();
    final shownRatio = showUsed ? usedRatio : 1 - usedRatio;
    final color = usedRatio >= 1 ? context.bad : (usedRatio >= 0.85 ? context.warn : context.accent);
    final unit = window.unit != null ? ' ${window.unit}' : '';
    final display = cap <= 0
        ? '—'
        : showUsed
            ? (window.display ?? '${compactQty(used)} / ${compactQty(cap)}$unit')
            : '剩余 ${compactQty(remaining)} / ${compactQty(cap)}$unit';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(window.name.isEmpty ? '用量' : window.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: context.textColor)),
              ),
              const SizedBox(width: 8),
              Text(display,
                  style: numStyle(12.5, color: color, weight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 7),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: SizedBox(
              height: 7,
              child: Stack(
                children: [
                  Container(color: context.line.withValues(alpha: 0.75)),
                  FractionallySizedBox(
                    widthFactor: shownRatio <= 0 ? 0.015 : shownRatio,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(colors: [color.withValues(alpha: 0.75), color]),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 5),
          Row(
            children: [
              Expanded(
                child: Text(
                  window.resetsAt != null ? resetLabel(window.resetsAt, now: now) : '',
                  style: TextStyle(fontSize: 10.5, color: context.subColor),
                ),
              ),
              Text('${(shownRatio * 100).toStringAsFixed(shownRatio < 0.1 ? 1 : 0)}%',
                  style: TextStyle(
                      fontSize: 10.5,
                      color: usedRatio >= 0.85 ? color : context.subColor,
                      fontWeight: FontWeight.w600)),
            ],
          ),
        ],
      ),
    );
  }
}

class RequestCard extends StatelessWidget {
  final RequestRow row;
  final AppState state;
  final bool compact;
  final VoidCallback? onTap;

  const RequestCard({
    super.key,
    required this.row,
    required this.state,
    this.compact = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bad = row.bad;
    final dotColor = bad ? context.bad : context.good;
    final agent = row.agentName.isNotEmpty
        ? row.agentName
        : state.agentName(row.agent.isEmpty ? '—' : row.agent);
    final provider = row.providerName.isNotEmpty
        ? row.providerName
        : prettyId(row.provider);
    final model = row.model.isEmpty ? row.requested : row.model;
    final changed = row.requested.isNotEmpty && row.requested != row.model;
    final time = row.time == null ? '—' : clockShort(row.time!);

    return Material(
      color: context.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: context.line, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.fromLTRB(13, compact ? 9 : 11, 13, compact ? 9 : 11),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 7),
                  Flexible(
                    child: Text(agent,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: context.subColor)),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(model,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: monoStyle(12.5, color: context.textColor)),
                  ),
                  const SizedBox(width: 8),
                  Text(time,
                      style: numStyle(11, color: context.subColor, weight: FontWeight.w500)),
                ],
              ),
              const SizedBox(height: 5),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${provider.isEmpty ? '—' : provider}${row.account.isEmpty ? '' : ' · ${row.account}'}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11, color: context.subColor),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    [
                      if (row.ttft != null) '首字 ${fmtMs(row.ttft)}',
                      if (row.ms != null) fmtMs(row.ms),
                      if (row.credits > 0) '${fmtCredits(row.credits)} 分',
                    ].join(' · '),
                    style: TextStyle(fontSize: 11, color: context.subColor),
                  ),
                ],
              ),
              if (changed && !compact) ...[
                const SizedBox(height: 4),
                Text('请求 ${row.requested}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 10.5, color: context.subColor.withValues(alpha: 0.85))),
              ],
              if (bad) ...[
                const SizedBox(height: 5),
                Text(row.error?.isNotEmpty == true ? row.error! : '状态 ${row.status ?? '错误'}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 10.5, color: context.bad)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> showRequestDetail(BuildContext context, AppState state, RequestRow row) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    backgroundColor: context.card,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
    builder: (ctx) {
      final c = ctx.pulse;
      final rows = <(String, String)>[
        ('时间', row.time == null ? '—' : monthDayTime(row.time!)),
        ('代理', row.agentName.isNotEmpty ? row.agentName : state.agentName(row.agent)),
        ('请求模型', row.requested.isEmpty ? '—' : row.requested),
        ('实际模型', row.model.isEmpty ? '—' : row.model),
        ('供应商', row.providerName.isNotEmpty ? row.providerName : prettyId(row.provider)),
        ('账号', row.account.isEmpty ? '—' : row.account),
        ('状态', row.error?.isNotEmpty == true ? '失败' : (row.status ?? '成功')),
        ('首字', fmtMs(row.ttft)),
        ('总耗时', fmtMs(row.ms)),
        ('输入 / 输出', '${compactTokens(row.input)} / ${compactTokens(row.output)} tokens'),
        ('积分', fmtCredits(row.credits)),
        if (row.routeId != null) ('路由记录', row.routeId!),
      ];
      return SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.75),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 2, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('请求详情',
                    style: TextStyle(
                        fontSize: 17, fontWeight: FontWeight.w700, color: c.text)),
                const SizedBox(height: 12),
                for (final r in rows)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 78,
                          child: Text(r.$1,
                              style: TextStyle(fontSize: 12.5, color: c.sub)),
                        ),
                        Expanded(
                          child: SelectableText(r.$2,
                              style: r.$1.contains('模型')
                                  ? monoStyle(12.5, color: c.text)
                                  : TextStyle(fontSize: 12.5, color: c.text)),
                        ),
                      ],
                    ),
                  ),
                if (row.error?.isNotEmpty == true) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: c.bad.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: SelectableText(row.error!,
                        style: TextStyle(fontSize: 12, color: c.bad, height: 1.4)),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    },
  );
}