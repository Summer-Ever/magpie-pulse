// ignore_for_file: avoid_print
import 'dart:io';

import 'package:magpie_pulse/data/api.dart';
import 'package:magpie_pulse/core/format.dart';

Future<void> main(List<String> args) async {
  final server = args.isNotEmpty ? args[0] : 'http://192.168.1.8:8100';
  final key = args.length > 1 ? args[1] : 'PhoneView-2026-magpie-8x';
  final api = MagpieApi(server, key);
  try {
    final t = await api.today();
    print('today: calls=${t.calls} errors=${t.errors} credits=${fmtCredits(t.credits)} '
        'cost=${fmtCost(t.cost)} models=${t.models.length} agents=${t.agents.length} '
        'series=${t.series.length} first=${t.series.isEmpty ? "-" : t.series.first.label}');
    final rows = await api.recent(limit: 5);
    print('requests: ${rows.length}');
    for (final r in rows) {
      print('  ${r.time} ${r.agentName}/${r.agent} ${r.providerName}/${r.provider} '
          '${r.requested} -> ${r.model} st=${r.status} ${r.ttft}ms ${r.ms}ms ${r.credits}分');
    }
    final q = await api.quotas();
    print('quotas: ${q.length}');
    for (final e in q) {
      print('  ${e.provider} name=${e.name} plan=${e.plan} user=${e.user} bal=${e.balance} windows=${e.windows.length}');
      for (final w in e.windows) {
        print('    - ${w.name}: ${w.display ?? "${compactQty(w.usedAmount)}/${compactQty(w.cap)}"} '
            'pct=${w.percent} reset=${w.resetsAt}');
      }
    }
    final meta = await api.meta();
    print('meta: agents=${meta.agents.length} providers=${meta.providers.length} '
        'sample=${meta.agents.entries.take(3).map((e) => "${e.key}=${e.value}").join(", ")}');
  } catch (e) {
    stderr.writeln('FAILED: $e');
    exitCode = 1;
  } finally {
    api.close();
  }
}