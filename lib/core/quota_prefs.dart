import 'package:shared_preferences/shared_preferences.dart';

/// Remembers quota order and hidden entries by their hashed keys.
class QuotaPrefs {
  final List<String> order;
  final Set<String> hidden;

  const QuotaPrefs({this.order = const [], this.hidden = const {}});

  static const _orderKey = 'quotaOrder';
  static const _hiddenKey = 'quotaHidden';

  /// Known keys first in the saved order, then anything new in the given
  /// default order, with hidden entries removed.
  List<T> arrange<T>(List<T> items, String Function(T) keyOf) {
    final index = {for (var i = 0; i < order.length; i++) order[i]: i};
    final sorted = [...items];
    sorted.sort((a, b) {
      final ka = index[keyOf(a)], kb = index[keyOf(b)];
      if (ka == null && kb == null) return 0;
      if (ka == null) return 1;
      if (kb == null) return -1;
      return ka.compareTo(kb);
    });
    return [
      for (final item in sorted)
        if (!hidden.contains(keyOf(item))) item,
    ];
  }

  bool isHidden(String key) => hidden.contains(key);

  QuotaPrefs withOrder(List<String> next) =>
      QuotaPrefs(order: next, hidden: hidden);

  QuotaPrefs withHidden(String key, bool hide) => QuotaPrefs(
        order: order,
        hidden: hide ? {...hidden, key} : ({...hidden}..remove(key)),
      );

  Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    await p.setStringList(_orderKey, order);
    await p.setStringList(_hiddenKey, hidden.toList());
  }

  static Future<QuotaPrefs> load() async {
    final p = await SharedPreferences.getInstance();
    return QuotaPrefs(
      order: p.getStringList(_orderKey) ?? const [],
      hidden: (p.getStringList(_hiddenKey) ?? const []).toSet(),
    );
  }
}
