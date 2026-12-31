import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../services/auth_service.dart';
import '../services/settings_service.dart';
import 'analyze_screen.dart';
import 'guides_screen.dart';
import 'history_screen.dart';
import 'tools_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    required this.settings,
    required this.auth,
  });

  final SettingsService settings;
  final AuthService auth;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _currentIndex = 0;
  int _historyRefreshTick = 0;

  void _notifyHistoryChanged() {
    setState(() => _historyRefreshTick++);
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      AnalyzeScreen(
        settings: widget.settings,
        auth: widget.auth,
        onCaseCreated: _notifyHistoryChanged,
      ),
      HistoryScreen(
        settings: widget.settings,
        auth: widget.auth,
        refreshTick: _historyRefreshTick,
      ),
      GuidesScreen(
        settings: widget.settings,
        auth: widget.auth,
        onCaseCreated: _notifyHistoryChanged,
      ),
      const ToolsScreen(),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          setState(() {
            _currentIndex = index;
            if (index == 1) _historyRefreshTick++;
          });
        },
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.document_scanner_outlined),
            selectedIcon: const Icon(Icons.document_scanner_rounded),
            label: AppStrings.t('nav_analyze'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.history_outlined),
            selectedIcon: const Icon(Icons.history_rounded),
            label: AppStrings.t('nav_history'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.menu_book_outlined),
            selectedIcon: const Icon(Icons.menu_book_rounded),
            label: AppStrings.t('nav_guides'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.handyman_outlined),
            selectedIcon: const Icon(Icons.handyman_rounded),
            label: AppStrings.t('nav_tools'),
          ),
        ],
      ),
    );
  }
}
