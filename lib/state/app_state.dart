import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/app_settings.dart';
import '../core/format.dart';
import '../core/quota_prefs.dart';
import '../data/api.dart';
import '../data/models.dart';

class AppState extends ChangeNotifier {
  AppState(
    this.settings, {
    this.quotaPrefs = const QuotaPrefs(),
    this.hideAccounts = false,
    this.period = 'today',
  }) : api = MagpieApi(settings.servers, settings.key);

  AppSettings settings;
  MagpieApi api;
  QuotaPrefs quotaPrefs;
  bool hideAccounts;
  String period;

  static Future<bool> loadHideAccounts() async {
    final p = await SharedPreferences.getInstance();
    return p.getBool('hideAccounts') ?? false;
  }

  static Future<String> loadPeriod() async {
    final p = await SharedPreferences.getInstance();
    final v = p.getString('period');
    return periodLabels.containsKey(v) ? v! : 'today';
  }

  Future<void> setPeriod(String next) async {
    if (next == period) return;
    period = next;
    today = null;
    todayAt = null;
    todayError = null;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setString('period', period);
    await loadToday();
  }

  Future<void> toggleAccounts() async {
    hideAccounts = !hideAccounts;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setBool('hideAccounts', hideAccounts);
  }

  UsageSummary? today;
  List<RequestRow> requests = const [];
  List<QuotaEntry> quotas = const [];
  MetaNames names = MetaNames.empty;

  DateTime? todayAt;
  DateTime? liveAt;
  DateTime? quotasAt;

  String? todayError;
  String? liveError;
  String? quotasError;
  String? connectError;

  bool loading = false;
  bool metaLoaded = false;

  bool get ready => settings.ready;

  String _msg(Object e) => e is ApiException ? e.message : '$e';

  Future<void> refreshAll({bool quiet = false}) async {
    if (!ready) return;
    if (!quiet) loading = true;
    connectError = null;
    notifyListeners();
    try {
      await Future.wait([
        _loadMeta(),
        loadToday(),
        loadRecent(),
        loadQuotas(),
      ]);
    } finally {
      loading = false;
      connectError = todayError;
      notifyListeners();
    }
  }

  Future<void> _loadMeta() async {
    if (metaLoaded) return;
    try {
      names = await api.meta();
      metaLoaded = true;
    } catch (_) {
      // names are decoration; the ids are still readable
    }
    notifyListeners();
  }

  Future<void> loadToday() async {
    if (!ready) return;
    try {
      today = await api.usage(period: period);
      todayAt = DateTime.now();
      todayError = null;
      connectError = null;
    } catch (e) {
      todayError = _msg(e);
    }
    notifyListeners();
  }

  Future<void> loadRecent() async {
    if (!ready) return;
    try {
      requests = await api.recent();
      liveAt = DateTime.now();
      liveError = null;
      connectError = null;
    } catch (e) {
      liveError = _msg(e);
    }
    notifyListeners();
  }

  Future<void> loadQuotas() async {
    if (!ready) return;
    try {
      quotas = await api.quotas();
      quotasAt = DateTime.now();
      quotasError = null;
      connectError = null;
    } catch (e) {
      quotasError = _msg(e);
    }
    notifyListeners();
  }

  Future<void> updateSettings(AppSettings next) async {
    final normalized = next.copyWith(
      server: AppSettings.normalizeServer(next.server),
      backup: AppSettings.normalizeServer(next.backup),
    );
    await normalized.save();
    final sameHost = normalized.server == settings.server &&
        normalized.backup == settings.backup &&
        normalized.key == settings.key;
    settings = normalized;
    if (!sameHost || !ready) {
      api.close();
      api = MagpieApi(settings.servers, settings.key);
      today = null;
      requests = const [];
      quotas = const [];
      names = MetaNames.empty;
      metaLoaded = false;
      todayAt = liveAt = quotasAt = null;
      todayError = liveError = quotasError = connectError = null;
    }
    notifyListeners();
    if (ready) await refreshAll();
  }

  /// On backup, retry the LAN endpoint in the background and switch back when
  /// it answers. Runs quietly so the visible refresh is never slowed.
  Future<void> probePrimary() async {
    if (!ready || !api.onBackup) return;
    final back = await api.probePrimary();
    if (back) {
      connectError = null;
      await refreshAll(quiet: true);
    }
  }

  String agentName(String id) => names.agents[id] ?? id;
  String providerName(String id) => names.providers[id] ?? prettyId(id);

  List<QuotaEntry> get visibleQuotas => quotaPrefs.arrange(quotas, (q) => q.key);
  List<QuotaEntry> get hiddenQuotas => [
        for (final q in quotas)
          if (quotaPrefs.isHidden(q.key)) q,
      ];

  Future<void> hideQuota(QuotaEntry q) async {
    quotaPrefs = quotaPrefs.withHidden(q.key, true);
    notifyListeners();
    await quotaPrefs.save();
  }

  Future<void> showQuota(QuotaEntry q) async {
    quotaPrefs = quotaPrefs.withHidden(q.key, false);
    notifyListeners();
    await quotaPrefs.save();
  }

  Future<void> reorderQuotas(int oldIndex, int newIndex) async {
    final list = [...visibleQuotas];
    if (oldIndex < 0 || oldIndex >= list.length) return;
    var to = newIndex;
    if (to > oldIndex) to -= 1;
    to = to.clamp(0, list.length - 1);
    final moved = list.removeAt(oldIndex);
    list.insert(to, moved);
    quotaPrefs = quotaPrefs.withOrder([for (final q in list) q.key]);
    notifyListeners();
    await quotaPrefs.save();
  }

  @override
  void dispose() {
    api.close();
    super.dispose();
  }
}
