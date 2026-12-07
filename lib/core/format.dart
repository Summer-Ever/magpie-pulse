import 'dart:math' as math;

/// Compact number: 1.2k / 12.9k / 1.05M, used where width is scarce.
String compactNum(num n) {
  final v = n.toDouble();
  if (!v.isFinite) return '—';
  final abs = v.abs();
  String trim(double x, int digits) {
    var s = x.toStringAsFixed(digits);
    if (s.contains('.')) {
      s = s.replaceFirst(RegExp(r'0+$'), '');
      s = s.replaceFirst(RegExp(r'\.$'), '');
    }
    return s;
  }

  final sign = v < 0 ? '-' : '';
  if (abs >= 1e9) return '$sign${trim(abs / 1e9, 2)}B';
  if (abs >= 1e6) return '$sign${trim(abs / 1e6, 2)}M';
  // Keep k below M, but don't let 999,95xk round into "1000k".
  if (abs >= 999950) return '$sign${trim(abs / 1e6, 2)}M';
  if (abs >= 1000) return '$sign${trim(abs / 1000, 1)}k';
  if (abs >= 100) return '$sign${trim(abs, 0)}';
  if (abs >= 10) return '$sign${trim(abs, 1)}';
  return '$sign${trim(abs, 1)}';
}

String compactTokens(int n) {
  if (n.abs() < 1000) return '$n';
  return compactNum(n);
}

String fullNum(num n) {
  if (n is int || n == n.roundToDouble()) {
    return _group(n.round());
  }
  final whole = n.floor();
  final frac = (n - whole);
  return '${_group(whole)}${frac == 0 ? '' : n.toString().split('.').last}';
}

String _group(int n) {
  final s = n.abs().toString();
  final buf = StringBuffer(n < 0 ? '-' : '');
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
    buf.write(s[i]);
  }
  return buf.toString();
}

/// Usage periods the gateway accepts, in selector order.
const periodLabels = <String, String>{
  'today': '今日',
  '7d': '近 7 天',
  '30d': '近 30 天',
  'all': '全部',
};

String periodLabel(String period) => periodLabels[period] ?? period;

/// Short unit for a series bucket, used beside a bar's label.
String bucketUnit(String bucket) => switch (bucket) {
      'hour' => '时',
      'week' => '周',
      _ => '日',
    };

/// Long unit for a series bucket, used in a caption.
String bucketName(String bucket) => switch (bucket) {
      'hour' => '小时',
      'week' => '周',
      _ => '天',
    };

String fmtCredits(double v) {
  if (!v.isFinite) return '—';
  if (v.abs() >= 1e5) return compactNum(v);
  if (v.abs() >= 1000) return _group(v.round());
  var s = v.toStringAsFixed(1);
  if (s.endsWith('.0')) s = s.substring(0, s.length - 2);
  return s;
}

String fmtCost(double v) {
  if (!v.isFinite) return '—';
  if (v.abs() >= 1000) return '\$${compactNum(v)}';
  if (v.abs() >= 100) return '\$${v.toStringAsFixed(0)}';
  if (v.abs() >= 10) return '\$${v.toStringAsFixed(1)}';
  return '\$${v.toStringAsFixed(2)}';
}

/// A quantity like 360.65 or 1900: grouped, at most two decimals.
String compactQty(double v) {
  if (!v.isFinite) return '—';
  if (v.abs() >= 100000) return compactNum(v);
  final neg = v < 0;
  final parts = v.abs().toStringAsFixed(2).split('.');
  var frac = parts[1].replaceFirst(RegExp(r'0+$'), '');
  final whole = _group(int.parse(parts[0]));
  return '${neg ? '-' : ''}$whole${frac.isEmpty ? '' : '.$frac'}';
}

String fmtMs(num? ms) {
  if (ms == null) return '—';
  final v = ms.toDouble();
  if (!v.isFinite || v <= 0) return '—';
  if (v < 1000) return '${v.round()}ms';
  if (v < 60000) return '${(v / 1000).toStringAsFixed(1)}s';
  return '${(v / 60000).toStringAsFixed(1)}min';
}

String two(int v) => v < 10 ? '0$v' : '$v';

String clock(DateTime t) {
  final l = t.toLocal();
  return '${two(l.hour)}:${two(l.minute)}:${two(l.second)}';
}

String clockShort(DateTime t) {
  final l = t.toLocal();
  return '${two(l.hour)}:${two(l.minute)}';
}

String dayMonth(DateTime t) {
  final l = t.toLocal();
  return '${l.month}/${l.day}';
}

String monthDayTime(DateTime t) {
  final l = t.toLocal();
  final now = DateTime.now();
  if (l.year == now.year && l.month == now.month && l.day == now.day) return clockShort(l);
  if (l.year == now.year) return '${l.month}/${l.day} ${two(l.hour)}:${two(l.minute)}';
  return '${l.year}/${l.month}/${l.day}';
}

String ago(DateTime? t, {DateTime? now}) {
  if (t == null) return '—';
  final d = (now ?? DateTime.now()).difference(t);
  if (d.inSeconds < 0) return '刚刚';
  if (d.inSeconds < 5) return '刚刚';
  if (d.inSeconds < 60) return '${d.inSeconds}s 前';
  if (d.inMinutes < 60) return '${d.inMinutes} 分前';
  if (d.inHours < 24) return '${d.inHours} 小时前';
  return '${d.inDays} 天前';
}

String resetLabel(DateTime? at, {DateTime? now}) {
  if (at == null) return '';
  final n = now ?? DateTime.now();
  final d = at.difference(n);
  if (d.isNegative) return '已到重置时间';
  if (d.inMinutes < 60) return '${math.max(1, d.inMinutes)} 分钟后重置';
  if (d.inHours < 36) return '${d.inHours} 小时后重置';
  return '${d.inDays} 天后重置';
}

double ratio(num used, num limit) {
  if (limit <= 0) return 0;
  return (used / limit).clamp(0.0, 1.0);
}

const providerLabels = <String, String>{
  'workbuddy': 'WorkBuddy',
  'workbuddy-ai': 'WorkBuddy AI',
  'codearts': 'CodeArts',
  'trae-cn': 'Trae CN',
  'miaomux': 'Miaomux',
  'myvigna': 'MyVigna',
  'qwen-cn': 'Qwen',
  'deepseek-cn': 'DeepSeek',
  'kimi': 'Kimi',
  'zhipu': 'Zhipu',
  'visual': 'Visual',
};

String prettyId(String? id) {
  if (id == null || id.isEmpty) return '—';
  final known = providerLabels[id];
  if (known != null) return known;
  final cleaned = id.replaceAll(RegExp(r'[#_]+'), ' ').replaceAll('-', ' ');
  return cleaned
      .split(' ')
      .where((w) => w.isNotEmpty)
      .map((w) => w.length <= 3 ? w.toUpperCase() : w[0].toUpperCase() + w.substring(1))
      .join(' ');
}

/// The readable account handle from a gateway value: `iam::…:user:name`
/// becomes `name`; empty and the `..` placeholder mean unknown.
String accountName(String raw) {
  final s = raw.trim();
  if (s.isEmpty || s == '..') return '';
  if (s.startsWith('iam::')) {
    final i = s.lastIndexOf(':');
    if (i >= 0 && i + 1 < s.length) return s.substring(i + 1);
  }
  return s;
}

/// Fully masks an account name: every character becomes a dot.
String maskAll(String raw) {
  final s = raw.trim();
  if (s.isEmpty) return '';
  return List.filled(s.runes.length, '•').join();
}