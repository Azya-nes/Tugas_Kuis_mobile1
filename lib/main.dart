import 'package:flutter/material.dart';

import 'features/kamera/kamera.dart';
import 'features/lokasi/lokasi.dart';
import 'features/mikrophone/mikrophone.dart';
import 'shared/app_theme.dart';

const _appTitle = 'Kuis Kelompok 4 Pertanian';

void main() {
  runApp(const KuisApp());
}

class KuisApp extends StatelessWidget {
  const KuisApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: _appTitle,
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: const MainShell(),
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  int _selectedIndex = 0;

  static const _tabs = [
    _FeatureTab(label: 'Kamera', icon: Icons.camera_alt_outlined),
    _FeatureTab(label: 'Lokasi', icon: Icons.location_on_outlined),
    _FeatureTab(label: 'Mikrophone', icon: Icons.mic_none),
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabs.length, vsync: this)
      ..addListener(_handleTabChange);
  }

  void _handleTabChange() {
    if (_selectedIndex != _tabController.index) {
      setState(() => _selectedIndex = _tabController.index);
    }
  }

  void _selectTab(int index) {
    _tabController.animateTo(index);
  }

  @override
  void dispose() {
    _tabController
      ..removeListener(_handleTabChange)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(_appTitle),
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            for (final tab in _tabs) Tab(text: tab.label),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          KameraPage(
            key: const ValueKey('kamera-page'),
            isActive: _selectedIndex == 0,
          ),
          LokasiPage(key: const ValueKey('lokasi-page')),
          MikrophonePage(
            key: const ValueKey('mikrophone-page'),
            isActive: _selectedIndex == 2,
          ),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        key: const ValueKey('bottom-navigation-bar'),
        currentIndex: _selectedIndex,
        onTap: _selectTab,
        items: [
          for (final tab in _tabs)
            BottomNavigationBarItem(icon: Icon(tab.icon), label: tab.label),
        ],
      ),
    );
  }
}

class _FeatureTab {
  const _FeatureTab({required this.label, required this.icon});

  final String label;
  final IconData icon;
}
