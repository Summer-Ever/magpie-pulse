import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/app_settings.dart';
import '../data/api.dart';
import '../data/models.dart';

class AppState extends ChangeNotifier {
  AppState(this.settings) : api = MagpieApi(settings.server, settings.key);

  AppSettings settings;
  MagpieApi api;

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
      final errs = [todayError, liveError, quotasError].whereType<String>();
      if (errs.isNotEmpty) connectError = errs.first;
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
      today = await api.today();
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
    final normalized = next.copyWith(server: AppSettings.normalizeServer(next.server));
    await normalized.save();
    final sameHost = normalized.server == settings.server && normalized.key == settings.key;
    settings = normalized;
    if (!sameHost || !ready) {
      api.close();
      api = MagpieApi(settings.server, settings.key);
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

  String agentName(String id) => names.agents[id] ?? id;
  String providerName(String id) => names.providers[id] ?? id;

  @override
  void dispose() {
    api.close();
    super.dispose();
  }
}
