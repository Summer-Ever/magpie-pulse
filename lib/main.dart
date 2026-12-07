import 'package:flutter/material.dart';

import 'core/app_settings.dart';
import 'core/quota_prefs.dart';
import 'pages/home_page.dart';
import 'state/app_state.dart';
import 'ui/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final settings = await AppSettings.load();
  final quotaPrefs = await QuotaPrefs.load();
  final hideAccounts = await AppState.loadHideAccounts();
  final period = await AppState.loadPeriod();
  runApp(PulseApp(
    initial: settings,
    quotaPrefs: quotaPrefs,
    hideAccounts: hideAccounts,
    period: period,
  ));
}

class PulseApp extends StatefulWidget {
  final AppSettings initial;
  final QuotaPrefs quotaPrefs;
  final bool hideAccounts;
  final String period;

  const PulseApp({
    super.key,
    required this.initial,
    required this.quotaPrefs,
    required this.hideAccounts,
    this.period = 'today',
  });

  @override
  State<PulseApp> createState() => _PulseAppState();
}

class _PulseAppState extends State<PulseApp> {
  late final AppState _state = AppState(
    widget.initial,
    quotaPrefs: widget.quotaPrefs,
    hideAccounts: widget.hideAccounts,
    period: widget.period,
  );

  @override
  void dispose() {
    _state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Magpie 看板',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.system,
      home: HomePage(state: _state),
    );
  }
}