import 'package:flutter/material.dart';

import 'core/app_settings.dart';
import 'pages/home_page.dart';
import 'state/app_state.dart';
import 'ui/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final settings = await AppSettings.load();
  runApp(PulseApp(initial: settings));
}

class PulseApp extends StatefulWidget {
  final AppSettings initial;

  const PulseApp({super.key, required this.initial});

  @override
  State<PulseApp> createState() => _PulseAppState();
}

class _PulseAppState extends State<PulseApp> {
  late final AppState _state = AppState(widget.initial);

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