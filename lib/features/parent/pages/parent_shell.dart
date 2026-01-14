import 'package:flutter/material.dart';

import '../../../core/constants/colors.dart';
import 'parent_dashboard_page.dart';
import 'parent_rewards_page.dart';
import 'parent_settings_page.dart';

class ParentShell extends StatefulWidget {
  const ParentShell({super.key});

  @override
  State<ParentShell> createState() => _ParentShellState();
}

class _ParentShellState extends State<ParentShell> {
  int index = 0;

  late final List<Widget> pages = const <Widget>[
    ParentDashboardPage(), // Home
    ParentRewardsPage(),   // Rewards
    ParentSettingsPage(),  // Settings
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgTop,

      // ✅ Keep pages state
      body: IndexedStack(
        index: index,
        children: pages,
      ),

      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: AppColors.surface.withOpacity(0.96),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
            border: Border.all(color: AppColors.fieldBorder, width: 1),
            boxShadow: [
              BoxShadow(
                blurRadius: 18,
                offset: const Offset(0, -10),
                color: Colors.black.withOpacity(0.06),
              ),
            ],
          ),
          child: NavigationBarTheme(
            data: NavigationBarThemeData(
              height: 74,
              backgroundColor: Colors.transparent,
              elevation: 0,

              // ✅ indicator uses new palette
              indicatorColor: AppColors.accent.withOpacity(0.22),

              labelTextStyle: WidgetStateProperty.resolveWith((states) {
                final selected = states.contains(WidgetState.selected);
                return TextStyle(
                  fontSize: 12,
                  height: 1.0,
                  fontWeight: selected ? FontWeight.w900 : FontWeight.w700,
                  color: selected ? AppColors.textDark : AppColors.textMuted,
                );
              }),

              iconTheme: WidgetStateProperty.resolveWith((states) {
                final selected = states.contains(WidgetState.selected);
                return IconThemeData(
                  size: 22,
                  color: selected ? AppColors.textDark : AppColors.textMuted,
                );
              }),
            ),
            child: NavigationBar(
              selectedIndex: index,
              onDestinationSelected: (i) => setState(() => index = i),

              labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.dashboard_rounded),
                  selectedIcon: Icon(Icons.dashboard_rounded),
                  label: 'Home',
                ),
                NavigationDestination(
                  icon: Icon(Icons.card_giftcard_rounded),
                  selectedIcon: Icon(Icons.card_giftcard_rounded),
                  label: 'Rewards',
                ),
                NavigationDestination(
                  icon: Icon(Icons.settings_rounded),
                  selectedIcon: Icon(Icons.settings_rounded),
                  label: 'Settings',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
