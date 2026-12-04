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

  final List<Widget> _pages = [
    const DashboardPage(),
    const TransactionsPage(),
    const SavingsPage(),
    const ReportsPage(),
    const ProfilePage(),
  ];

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
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: RetroColors.bgRoot,
      body: SafeArea(
        child: IndexedStack(
          index: _currentIndex,
          children: _pages,
        ),
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: RetroColors.gray,
          border: Border(
            top: BorderSide(color: RetroColors.black, width: 3),
          ),
        ),
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: List.generate(5, (index) {
            final isSelected = _currentIndex == index;
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4.0),
                child: GestureDetector(
                  onTap: () {
                    setState(() {
                      _currentIndex = index;
                    });
                  },
                  child: Container(
                    height: 52,
                    decoration: BoxDecoration(
                      color: isSelected ? RetroColors.white : RetroColors.grayLight,
                      border: Border.all(
                        color: RetroColors.black,
                        width: 2.5,
                      ),
                      boxShadow: isSelected
                          ? [] // Sunken look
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
                          color: isSelected ? RetroColors.blueDark : RetroColors.black,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _titles[index].toUpperCase(),
                          style: RetroTextStyles.pixel(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: isSelected ? RetroColors.blueDark : RetroColors.black,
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
    );
  }
}
