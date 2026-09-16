import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../navigation/app_tab_controller.dart';
import '../../providers/assets_provider.dart';
import '../../providers/dashboard_provider.dart';
import '../../providers/home_tasks_provider.dart';
import '../../providers/spending_provider.dart';
import '../assets/assets_screen.dart';
import '../home/home_screen.dart';
import '../maintenance/maintenance_screen.dart';
import '../settings/settings_screen.dart';
import '../spending/spending_screen.dart';
import '../tasks/home_tasks_screen.dart';

/// Root shell with Material 3 bottom navigation.
class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  late final AppTabController _tabs;
  VoidCallback? _tabsListener;

  @override
  void initState() {
    super.initState();
    _tabs = context.read<AppTabController>();
    _tabsListener = () {
      if (!mounted) return;
      _softReloadFor(_tabs.index);
      setState(() {});
    };
    _tabs.addListener(_tabsListener!);
  }

  @override
  void dispose() {
    if (_tabsListener != null) {
      _tabs.removeListener(_tabsListener!);
    }
    super.dispose();
  }

  void _onDestinationSelected(int index) {
    if (index == _tabs.index) {
      _softReloadFor(index);
      return;
    }
    _tabs.goTo(index);
  }

  void _softReloadFor(int index) {
    if (index == AppTabController.home) {
      context.read<DashboardProvider>().load(showLoading: false);
    } else if (index == AppTabController.assets) {
      context.read<AssetsProvider>().load(showLoading: false);
    } else if (index == AppTabController.tasks) {
      context.read<HomeTasksProvider>().load(showLoading: false);
    } else if (index == AppTabController.spending) {
      context.read<SpendingProvider>().load(showLoading: false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final index = _tabs.index;
    const tabs = <Widget>[
      HomeScreen(),
      AssetsScreen(),
      HomeTasksScreen(),
      MaintenanceScreen(),
      SpendingScreen(),
      SettingsScreen(),
    ];

    return Scaffold(
      body: IndexedStack(
        index: index,
        children: tabs,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: _onDestinationSelected,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.devices_other_outlined),
            selectedIcon: Icon(Icons.devices_other_rounded),
            label: 'Assets',
          ),
          NavigationDestination(
            icon: Icon(Icons.checklist_outlined),
            selectedIcon: Icon(Icons.checklist_rounded),
            label: 'Tasks',
          ),
          NavigationDestination(
            icon: Icon(Icons.build_outlined),
            selectedIcon: Icon(Icons.build_rounded),
            label: 'Maintenance',
          ),
          NavigationDestination(
            icon: Icon(Icons.payments_outlined),
            selectedIcon: Icon(Icons.payments_rounded),
            label: 'Spending',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings_rounded),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
