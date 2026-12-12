import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'screens/bonus_tab.dart';
import 'screens/home_tab.dart';
import 'screens/rank_tab.dart';
import 'screens/settings_tab.dart';
import 'state/app_state.dart';
import 'theme/neyhra_theme.dart';
import 'widgets/liquid_glass_navbar.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  runApp(const NeyhraApp());
}

class NeyhraApp extends StatefulWidget {
  const NeyhraApp({super.key});

  @override
  State<NeyhraApp> createState() => _NeyhraAppState();
}

class _NeyhraAppState extends State<NeyhraApp> {
  final AppState _state = AppState();

  @override
  void initState() {
    super.initState();
    _state.addListener(_onStateChanged);
    _state.init();
  }

  void _onStateChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _state.removeListener(_onStateChanged);
    _state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Neyhra Chat',
      debugShowCheckedModeBanner: false,
      theme: buildNeyhraTheme(Brightness.light),
      darkTheme: buildNeyhraTheme(Brightness.dark),
      themeMode: _state.themeMode,
      home: MainShell(state: _state),
    );
  }
}

class MainShell extends StatefulWidget {
  final AppState state;
  const MainShell({super.key, required this.state});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _tab = 0;

  static const _tabs = [
    LiquidTabItem(label: 'Beranda', icon: Icons.home_outlined, activeIcon: Icons.home_rounded),
    LiquidTabItem(label: 'Bonus', icon: Icons.card_giftcard_outlined, activeIcon: Icons.card_giftcard_rounded),
    LiquidTabItem(label: 'Rank', icon: Icons.emoji_events_outlined, activeIcon: Icons.emoji_events_rounded),
    LiquidTabItem(label: 'Pengaturan', icon: Icons.settings_outlined, activeIcon: Icons.settings_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    final c = NeyhraColors.of(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: c.isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: c.bg,
        body: Stack(
          children: [
            IndexedStack(
              index: _tab,
              children: [
                HomeTab(state: widget.state),
                BonusTab(state: widget.state),
                RankTab(state: widget.state),
                SettingsTab(state: widget.state),
              ],
            ),
            LiquidGlassNavbar(
              currentIndex: _tab,
              items: _tabs,
              onChanged: (i) => setState(() => _tab = i),
            ),
          ],
        ),
      ),
    );
  }
}
