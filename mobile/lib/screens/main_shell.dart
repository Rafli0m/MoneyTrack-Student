import 'package:flutter/material.dart';
import '../widgets/retro_widgets.dart';
import 'dashboard_page.dart';
import 'transactions_page.dart';
import 'savings_page.dart';
import 'reports_page.dart';
import 'profile_page.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;

  // Lazy-instantiate tabs on first visit to prevent a 10-request startup storm
  final List<Widget?> _pages = List<Widget?>.filled(5, null);

  final List<String> _titles = [
    'Dashboard',
    'Transaksi',
    'Celengan',
    'Laporan',
    'Profil',
  ];

  final List<IconData> _icons = [
    Icons.dashboard_outlined,
    Icons.account_balance_wallet_outlined,
    Icons.savings_outlined,
    Icons.analytics_outlined,
    Icons.person_outline,
  ];

  @override
  void initState() {
    super.initState();
    _pages[0] = const DashboardPage();
  }

  Widget _buildTabPage(int index) {
    switch (index) {
      case 0:
        return const DashboardPage();
      case 1:
        return const TransactionsPage();
      case 2:
        return const SavingsPage();
      case 3:
        return const ReportsPage();
      case 4:
        return const ProfilePage();
      default:
        return const DashboardPage();
    }
  }

  void _onSelectTab(int index) {
    setState(() {
      _pages[index] ??= _buildTabPage(index);
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: RetroColors.bgRoot,
      body: SafeArea(
        bottom: false,
        child: IndexedStack(
          index: _currentIndex,
          children: List.generate(
            5,
            (i) => _pages[i] ?? const SizedBox.shrink(),
          ),
        ),
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: RetroColors.gray,
          border: Border(
            top: BorderSide(color: RetroColors.black, width: 3),
          ),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: List.generate(5, (index) {
                final isSelected = _currentIndex == index;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3.0),
                    child: GestureDetector(
                      onTap: () => _onSelectTab(index),
                      child: Container(
                        height: 52,
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? RetroColors.white
                              : RetroColors.grayLight,
                          border: Border.all(
                            color: RetroColors.black,
                            width: 2.5,
                          ),
                          boxShadow: isSelected
                              ? []
                              : const [
                                  BoxShadow(
                                    color: RetroColors.black,
                                    offset: Offset(2.5, 2.5),
                                    blurRadius: 0,
                                  ),
                                ],
                        ),
                        transform: isSelected
                            ? Matrix4.translationValues(2.5, 2.5, 0)
                            : Matrix4.identity(),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              _icons[index],
                              size: 20,
                              color: isSelected
                                  ? RetroColors.blueDark
                                  : RetroColors.black,
                            ),
                            const SizedBox(height: 2),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                _titles[index].toUpperCase(),
                                maxLines: 1,
                                style: RetroTextStyles.pixel(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: isSelected
                                      ? RetroColors.blueDark
                                      : RetroColors.black,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}
