import '../core/format.dart';

double _n(dynamic v) => v is num ? v.toDouble() : double.tryParse('$v') ?? 0;
int _i(dynamic v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;
String? _s(dynamic v) => v == null ? null : '$v';
DateTime? _time(dynamic v) {
  if (v == null) return null;
  return DateTime.tryParse('$v');
}

class SeriesPoint {
  final String label;
  final int calls;
  final int errors;
  final int input;
  final int output;
  final double cost;

  const SeriesPoint({
    required this.label,
    required this.calls,
    required this.errors,
    required this.input,
    required this.output,
    required this.cost,
  });

  factory SeriesPoint.fromJson(Map<String, dynamic> j) => SeriesPoint(
        label: _s(j['label']) ?? '',
        calls: _i(j['calls']),
        errors: _i(j['errors']),
        input: _i(j['input']),
        output: _i(j['output']),
        cost: _n(j['cost']),
      );
}

class Breakdown {
  final String name;
  final String provider;
  final String account;
  final int calls;
  final double credits;
  final double cost;
  final int input;
  final int output;
  final int cacheRead;
  final int cacheWrite;
  final double? ttft;

  const Breakdown({
    required this.name,
    required this.calls,
    required this.credits,
    required this.cost,
    required this.input,
    required this.output,
    this.cacheRead = 0,
    this.cacheWrite = 0,
    this.provider = '',
    this.account = '',
    this.ttft,
  });

  int get cacheTokens => cacheRead + cacheWrite;
  int get tokensWithoutCache => input + output;
  int get tokensWithCache => input + output + cacheRead + cacheWrite;

  factory Breakdown.fromJson(Map<String, dynamic> j) {
    final rawName = _s(j['name']) ?? _s(j['model']) ?? _s(j['agent']) ?? _s(j['id']) ?? '—';
    final t = j['ttft'] ?? j['ttft_ms'];
    return Breakdown(
      name: rawName,
      provider: _s(j['provider']) ?? '',
      account: _s(j['host'] ?? j['account']) ?? '',
      calls: _i(j['calls']),
      credits: _n(j['credits']),
      cost: _n(j['cost']),
      input: _i(j['input'] ?? j['in']),
      output: _i(j['output'] ?? j['out']),
      cacheRead: _i(j['cache_read'] ?? j['cacheRead']),
      cacheWrite: _i(j['cache_write'] ?? j['cacheWrite']),
      ttft: t is num ? t.toDouble() : double.tryParse('$t'),
    );
  }
}

class AccountStat {
  final String provider;
  final String account;
  final int calls;

  const AccountStat({required this.provider, required this.account, required this.calls});

  factory AccountStat.fromJson(Map<String, dynamic> j) => AccountStat(
        provider: _s(j['provider']) ?? '',
        account: _s(j['account']) ?? '',
        calls: _i(j['calls']),
      );
}

class UsageSummary {
  final int calls;
  final int errors;
  final int retried;
  final int canceled;
  final double credits;
  final double cost;
  final int input;
  final int output;
  final int cacheRead;
  final int cacheWrite;
  /// The series bucket: `hour`, `day` or `week`.
  final String bucket;
  final List<SeriesPoint> series;
  final List<Breakdown> agents;
  final List<Breakdown> models;
  final List<Breakdown> providers;
  final List<AccountStat> accounts;
  final DateTime at;

  const UsageSummary({
    required this.calls,
    required this.errors,
    required this.retried,
    required this.canceled,
    required this.credits,
    required this.cost,
    required this.input,
    required this.output,
    this.cacheRead = 0,
    this.cacheWrite = 0,
    this.bucket = 'hour',
    required this.series,
    required this.agents,
    required this.models,
    required this.providers,
    this.accounts = const [],
    required this.at,
  });

  /// Cache-hit tokens that the plain `input` count leaves out.
  int get cacheTokens => cacheRead + cacheWrite;

  factory UsageSummary.fromJson(Map<String, dynamic> j) {
    List<Breakdown> list(dynamic v) {
      if (v is! List) return const [];
      return v
          .whereType<Map>()
          .map((m) => Breakdown.fromJson(m.cast<String, dynamic>()))
          .toList();
    }

    final series = <SeriesPoint>[];
    final rawSeries = j['series'];
    if (rawSeries is List) {
      for (final e in rawSeries) {
        if (e is Map) series.add(SeriesPoint.fromJson(e.cast<String, dynamic>()));
      }
    }

    final accounts = <AccountStat>[];
    final rawAccounts = j['accounts'];
    if (rawAccounts is List) {
      for (final e in rawAccounts) {
        if (e is Map) accounts.add(AccountStat.fromJson(e.cast<String, dynamic>()));
      }
    }

    return UsageSummary(
      calls: _i(j['calls']),
      errors: _i(j['errors']),
      retried: _i(j['retried']),
      canceled: _i(j['canceled']),
      credits: _n(j['credits']),
      cost: _n(j['cost']),
      input: _i(j['input']),
      output: _i(j['output']),
      cacheRead: _i(j['cache_read']),
      cacheWrite: _i(j['cache_write']),
      bucket: _s(j['bucket']) ?? 'hour',
      series: series,
      agents: list(j['agents']),
      models: list(j['models']),
      providers: list(j['providers']),
      accounts: accounts,
      at: DateTime.now(),
    );
  }
}

class RequestRow {
  final String? routeId;
  final DateTime? time;
  final String agent;
  final String agentName;
  final String provider;
  final String providerName;
  final String account;
  final String model;
  final String requested;
  final String? status;
  final String? error;
  final int input;
  final int output;
  final double credits;
  final int? ms;
  final int? ttft;

  const RequestRow({
    this.routeId,
    this.time,
    required this.agent,
    required this.agentName,
    required this.provider,
    required this.providerName,
    required this.account,
    required this.model,
    required this.requested,
    this.status,
    this.error,
    required this.input,
    required this.output,
    required this.credits,
    this.ms,
    this.ttft,
  });

  bool get bad {
    if (error != null && error!.isNotEmpty) return true;
    final code = int.tryParse(status ?? '');
    return code != null && code >= 400;
  }

  factory RequestRow.fromJson(Map<String, dynamic> j) => RequestRow(
        routeId: _s(j['route_id']),
        time: _time(j['t']),
        agent: _s(j['agent']) ?? '',
        agentName: _s(j['agentName']) ?? '',
        provider: _s(j['provider']) ?? '',
        providerName: _s(j['providerName']) ?? '',
        account: _s(j['providerAccount'] ?? j['account']) ?? '',
        model: _s(j['served'] ?? j['model']) ?? '',
        requested: _s(j['req'] ?? j['model']) ?? '',
        status: _s(j['status']),
        error: _s(j['err'] ?? j['error']),
        input: _i(j['in']),
        output: _i(j['out']),
        credits: _n(j['credits']),
        ms: (j['ms'] is num) ? (j['ms'] as num).toInt() : int.tryParse('${j['ms']}'),
        ttft: (j['ttft_ms'] is num) ? (j['ttft_ms'] as num).toInt() : int.tryParse('${j['ttft_ms']}'),
      );
}

class QuotaWindow {
  final String name;
  /// Percent of the window used, 0..100 (the API's `used`).
  final double percent;
  /// Amount used in the window's own unit (the API's `amount`).
  final double amount;
  final double limit;
  final String? display;
  final String? unit;
  final DateTime? resetsAt;
  final String? period;

  const QuotaWindow({
    required this.name,
    required this.percent,
    required this.amount,
    required this.limit,
    this.display,
    this.unit,
    this.resetsAt,
    this.period,
  });

  double get usedAmount {
    if (amount > 0) return amount;
    if (limit > 0 && percent > 0) return percent / 100 * limit;
    return 0;
  }

  double get cap => limit > 0 ? limit : usedAmount;

  factory QuotaWindow.fromJson(Map<String, dynamic> j) => QuotaWindow(
        name: _s(j['name']) ?? '',
        percent: _n(j['used']),
        amount: _n(j['amount']),
        limit: _n(j['limit']),
        display: _s(j['display']),
        unit: _s(j['unit']),
        resetsAt: _time(j['resetsAt']),
        period: _s(j['period']),
      );
}

class QuotaEntry {
  final String provider;
  final String name;
  final String? plan;
  final String? user;
  final String? balance;
  final List<QuotaWindow> windows;
  final DateTime? readAt;

  const QuotaEntry({
    required this.provider,
    required this.name,
    this.plan,
    this.user,
    this.balance,
    required this.windows,
    this.readAt,
  });

  /// Stable id for remembering order and visibility across restarts.
  /// Hashed so account identifiers never land in local storage.
  String get key => 'q${_fnv([provider, user ?? '', plan ?? '', name].join('|'))}';

  static String _fnv(String s) {
    var h = 0x811c9dc5;
    for (final c in s.codeUnits) {
      h ^= c;
      h = (h * 0x01000193) & 0xffffffff;
    }
    return h.toRadixString(16).padLeft(8, '0');
  }

  factory QuotaEntry.fromJson(Map<String, dynamic> j) {
    final wins = <QuotaWindow>[];
    final raw = j['windows'];
    if (raw is List) {
      for (final e in raw) {
        if (e is Map) wins.add(QuotaWindow.fromJson(e.cast<String, dynamic>()));
      }
    }
    final bal = j['balance'];
    return QuotaEntry(
      provider: _s(j['provider']) ?? '',
      name: _s(j['name']) ?? '',
      plan: _s(j['plan']),
      user: _s(j['user']),
      balance: bal == null ? null : (bal is num ? compactQty(bal.toDouble()) : '$bal'),
      windows: wins,
      readAt: _time(j['readAt']),
    );
  }
}

class MetaNames {
  final Map<String, String> agents;
  final Map<String, String> providers;

  const MetaNames({required this.agents, required this.providers});

  static Map<String, String> _names(dynamic v) {
    final out = <String, String>{};
    if (v is Map) {
      v.forEach((k, val) {
        if (val is Map) {
          out['$k'] = _s(val['name']) ?? _s(val['displayName']) ?? _s(val['id']) ?? '$k';
        } else {
          out['$k'] = '$val';
        }
      });
    } else if (v is List) {
      for (final e in v) {
        if (e is! Map) continue;
        final id = _s(e['id']) ?? _s(e['name']);
        if (id == null) continue;
        out[id] = _s(e['name']) ?? _s(e['displayName']) ?? _s(e['label']) ?? id;
      }
    }
    return out;
  }

  factory MetaNames.fromJson(Map<String, dynamic> j) => MetaNames(
        agents: _names(j['agents']),
        providers: _names(j['providers']),
      );

  static const empty = MetaNames(agents: {}, providers: {});
}