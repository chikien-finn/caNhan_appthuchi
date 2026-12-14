import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/providers/app_providers.dart';
import 'core/update/update_dialog.dart';
import 'core/update/update_service.dart';
import 'features/budgets/budget_screen.dart';
import 'features/lock/lock_screen.dart';
import 'features/salary/salary_screen.dart';
import 'features/settings/settings_screen.dart';
import 'features/transactions/home_screen.dart';
import 'styles/index.dart';

class SoThuChiApp extends ConsumerStatefulWidget {
  const SoThuChiApp({super.key});

  @override
  ConsumerState<SoThuChiApp> createState() => _SoThuChiAppState();
}

class _SoThuChiAppState extends ConsumerState<SoThuChiApp> {
  bool _checkingLock = true;
  bool _locked = false;

  @override
  void initState() {
    super.initState();
    _checkLock();
  }

  Future<void> _checkLock() async {
    final enabled = await ref.read(lockServiceProvider).isLockEnabled();
    if (!mounted) return;
    setState(() {
      _locked = enabled;
      _checkingLock = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp(
      title: 'Sổ Thu Chi',
      debugShowCheckedModeBanner: false,
      themeMode: themeMode,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      home: _checkingLock
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : _locked
              ? LockScreen(
                  onUnlocked: () => setState(() => _locked = false),
                )
              : const MainShell(),
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _checkAppUpdate();
  }

  Future<void> _checkAppUpdate() async {
    final res = await UpdateService.checkForUpdate();
    if (!mounted || res.availableUpdate == null) return;
    await UpdateDialog.show(
      context,
      info: res.availableUpdate!,
      currentVersion: res.currentVersion,
    );
  }

  static const _pages = [
    HomeScreen(),
    BudgetScreen(),
    SalaryScreen(),
    SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _index, children: _pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
            label: 'Sổ thu chi',
          ),
          NavigationDestination(
            icon: Icon(Icons.pie_chart_outline),
            selectedIcon: Icon(Icons.pie_chart),
            label: 'Ngân sách',
          ),
          NavigationDestination(
            icon: Icon(Icons.calculate_outlined),
            selectedIcon: Icon(Icons.calculate),
            label: 'Tính lương',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Cài đặt',
          ),
        ],
      ),
    );
  }
}
