import 'dart:async';

import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../ui/theme.dart';
import 'live_page.dart';
import 'overview_page.dart';
import 'quotas_page.dart';
import 'setup_page.dart';

class HomePage extends StatefulWidget {
  final AppState state;

  const HomePage({super.key, required this.state});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with WidgetsBindingObserver {
  static const _titles = ['概览', '实时路由', '额度', '设置'];

  int _tab = 0;
  Timer? _timer;
  int _tick = 0;
  int _lastInterval = 0;
  bool _paused = false;

  AppState get s => widget.state;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _lastInterval = s.settings.liveSeconds;
    s.addListener(_onState);
    if (s.ready) {
      WidgetsBinding.instance.addPostFrameCallback((_) => s.refreshAll());
    }
    _startTimer();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    s.removeListener(_onState);
    _timer?.cancel();
    super.dispose();
  }

  void _onState() {
    if (!mounted) return;
    if (!s.ready) {
      _timer?.cancel();
      _timer = null;
    } else if (!_paused && (_timer == null || s.settings.liveSeconds != _lastInterval)) {
      _lastInterval = s.settings.liveSeconds;
      _startTimer();
    }
    setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _paused = false;
      _startTimer();
      _refreshTab();
    } else if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      _paused = true;
      _timer?.cancel();
      _timer = null;
    }
  }

  void _startTimer() {
    _timer?.cancel();
    if (!s.ready) {
      _timer = null;
      return;
    }
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _beat());
  }

  void _beat() {
    if (!mounted || !s.ready) return;
    _tick++;
    // While on the backup endpoint, retry the LAN one every 30s and switch
    // back as soon as it answers.
    if (_tick % 30 == 0) s.probePrimary();
    final iv = s.settings.liveSeconds;
    if (iv <= 0) return;
    if (_tab == 1) {
      if (_tick % iv == 0) s.loadRecent();
    } else if (_tab == 2) {
      if (_tick % 30 == 0) s.loadQuotas();
    } else if (_tab == 0) {
      if (_tick % 15 == 0) {
        s.loadToday();
        s.loadRecent();
      }
    } else if (_tab == 3) {
      if (_tick % 15 == 0) s.loadToday();
    }
  }

  void _refreshTab() {
    if (!s.ready) return;
    switch (_tab) {
      case 0:
        s.loadToday();
        s.loadRecent();
      case 1:
        s.loadRecent();
      case 2:
        s.loadQuotas();
      case 3:
        s.loadToday();
      default:
        break;
    }
  }

  void _go(int tab) {
    if (_tab == tab) return;
    setState(() {
      _tab = tab;
      _tick = 0;
    });
    _refreshTab();
  }

  @override
  Widget build(BuildContext context) {
    // 概览数据能拿到就算连上；某个子请求偶发失败不该把整页标成断开。
    final connected = s.ready && s.today != null && s.todayError == null;
    final latestError = s.todayError ?? s.connectError;
    final Color dotColor;
    final String status;
    if (!s.ready) {
      dotColor = context.subColor;
      status = '未连接 · 去设置里填写地址';
    } else if (connected) {
      dotColor = context.good;
      final via = s.api.hasBackup ? (s.api.onBackup ? '公网备用' : '内网') : '';
      status = '已连接${via.isEmpty ? '' : ' · $via'} · 每 ${s.settings.liveSeconds}s 自动刷新';
    } else {
      dotColor = context.bad;
      status = latestError ?? '连接异常';
    }

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 20,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_titles[_tab]),
            const SizedBox(height: 3),
            Row(
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
                ),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    status,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 11, fontWeight: FontWeight.w400, color: context.subColor),
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: s.hideAccounts ? '显示账号名' : '隐藏账号名',
            onPressed: s.toggleAccounts,
            icon: Icon(
              s.hideAccounts ? Icons.visibility_rounded : Icons.visibility_off_rounded,
              size: 21,
              color: context.subColor,
            ),
          ),
          IconButton(
            tooltip: '刷新',
            onPressed: s.ready ? _refreshTab : () => _go(3),
            icon: Icon(
              s.ready ? Icons.refresh_rounded : Icons.settings_rounded,
              size: 21,
              color: context.subColor,
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: IndexedStack(
        index: _tab,
        children: [
          OverviewPage(
            state: s,
            onOpenLive: () => _go(1),
            onOpenSetup: () => _go(3),
          ),
          LivePage(state: s, onOpenSetup: () => _go(3)),
          QuotasPage(state: s, onOpenSetup: () => _go(3)),
          SetupPage(state: s),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: _go,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard_rounded),
            label: '概览',
          ),
          NavigationDestination(
            icon: Icon(Icons.bolt_outlined),
            selectedIcon: Icon(Icons.bolt_rounded),
            label: '路由',
          ),
          NavigationDestination(
            icon: Icon(Icons.donut_large_outlined),
            selectedIcon: Icon(Icons.donut_large_rounded),
            label: '额度',
          ),
          NavigationDestination(
            icon: Icon(Icons.tune_rounded),
            selectedIcon: Icon(Icons.tune_rounded),
            label: '设置',
          ),
        ],
      ),
    );
  }
}