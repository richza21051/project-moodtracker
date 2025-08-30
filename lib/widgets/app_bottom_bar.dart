import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/ui_settings_provider.dart';

class AppBottomBar extends StatelessWidget {
  final int currentIndex;
  final VoidCallback onDashboard;
  final VoidCallback onChart;
  final VoidCallback onGoal;
  final VoidCallback onProfile;

  const AppBottomBar({
    super.key,
    required this.currentIndex,
    required this.onDashboard,
    required this.onChart,
    required this.onGoal,
    required this.onProfile,
  });

  @override
  Widget build(BuildContext context) {
    final ui = context.watch<UiSettingsProvider>();
    final barColor = ui.bottomBarColor;

    final onBar = ThemeData.estimateBrightnessForColor(barColor) == Brightness.dark
        ? Colors.white
        : Colors.black;

    return BottomNavigationBar(
      currentIndex: currentIndex,
      onTap: (index) {
        switch (index) {
          case 0: onDashboard(); break;
          case 1: onChart(); break;
          case 2: onGoal(); break;
          case 3: onProfile(); break;
        }
      },
      backgroundColor: barColor,
      selectedItemColor: onBar,
      unselectedItemColor: onBar.withOpacity(0.6),
      type: BottomNavigationBarType.fixed,
      items: const [
        BottomNavigationBarItem(icon: Icon(Icons.dashboard), label: 'Dashboard'),
        BottomNavigationBarItem(icon: Icon(Icons.bar_chart), label: 'Chart'),
        BottomNavigationBarItem(icon: Icon(Icons.flag), label: 'Goals'),
        BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
      ],
    );
  }
}
