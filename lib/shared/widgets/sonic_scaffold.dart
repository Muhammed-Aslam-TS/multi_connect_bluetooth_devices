import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_colors.dart';

/// Primary bottom-navigation shell hosting the 5 core SonicSync tabs.
class SonicScaffold extends StatelessWidget {
  const SonicScaffold({
    super.key,
    required this.navigationShell,
  });

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: navigationShell,
      bottomNavigationBar: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Container(
            decoration: const BoxDecoration(
              color: Color(0xE60B1220),
              border: Border(
                top: BorderSide(color: AppColors.border, width: 1),
              ),
            ),
            child: SafeArea(
              top: false,
              child: NavigationBar(
                height: 68,
                backgroundColor: Colors.transparent,
                elevation: 0,
                indicatorColor: AppColors.primaryCyan.withValues(alpha: 0.15),
                selectedIndex: navigationShell.currentIndex,
                labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
                onDestinationSelected: (index) {
                  navigationShell.goBranch(
                    index,
                    initialLocation: index == navigationShell.currentIndex,
                  );
                },
                destinations: const [
                  NavigationDestination(
                    icon: Icon(Icons.dashboard_outlined, color: AppColors.textMuted),
                    selectedIcon: Icon(Icons.dashboard_rounded, color: AppColors.primaryCyan),
                    label: 'Home',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.radar_outlined, color: AppColors.textMuted),
                    selectedIcon: Icon(Icons.radar_rounded, color: AppColors.primaryCyan),
                    label: 'Discover',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.speaker_outlined, color: AppColors.textMuted),
                    selectedIcon: Icon(Icons.speaker_rounded, color: AppColors.primaryCyan),
                    label: 'Speakers',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.speaker_group_outlined, color: AppColors.textMuted),
                    selectedIcon: Icon(Icons.speaker_group_rounded, color: AppColors.primaryCyan),
                    label: 'Groups',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.graphic_eq_outlined, color: AppColors.textMuted),
                    selectedIcon: Icon(Icons.graphic_eq_rounded, color: AppColors.primaryCyan),
                    label: 'Audio',
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
