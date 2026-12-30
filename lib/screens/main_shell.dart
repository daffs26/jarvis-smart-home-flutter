import 'package:flutter/material.dart';

import '../state/jarvis_app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'energy_tab.dart';
import 'home_tab.dart';
import 'pairing_sheet.dart';
import 'profile_tab.dart';
import 'schedule_tab.dart';

/// Kerangka navigasi utama dengan layout adaptif:
/// NavigationBar untuk layar sempit (<720px) dan sidebar NavigationRail bersih
/// bernuansa putih lembut untuk layar lebar (>=720px).
class MainShell extends StatefulWidget {
  const MainShell({super.key, required this.appState});

  final JarvisAppState appState;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selectedIndex = 0;

  static const _destinations = [
    (
      label: 'Beranda',
      icon: Icons.home_outlined,
      selectedIcon: Icons.home_rounded,
    ),
    (
      label: 'Jadwal',
      icon: Icons.schedule_outlined,
      selectedIcon: Icons.schedule_rounded,
    ),
    (
      label: 'Energi',
      icon: Icons.bolt_outlined,
      selectedIcon: Icons.bolt_rounded,
    ),
    (
      label: 'Profil',
      icon: Icons.settings_outlined,
      selectedIcon: Icons.settings_rounded,
    ),
  ];

  void _openPairingSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => PairingSheet(
        homeProfileState: widget.appState.homeProfileState,
        deviceState: widget.appState.deviceState,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final pages = [
      HomeTab(appState: widget.appState, onOpenPairing: _openPairingSheet),
      ScheduleTab(appState: widget.appState),
      EnergyTab(appState: widget.appState),
      ProfileTab(appState: widget.appState),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 720;

        if (isWide) {
          return Scaffold(
            body: Row(
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: scheme.surface,
                    border: isDark
                        ? const Border(
                            right: BorderSide(color: AppColors.borderDark),
                          )
                        : null,
                    boxShadow: isDark
                        ? null
                        : const [
                            BoxShadow(
                              color: Color(0x0A24324B),
                              blurRadius: 16,
                              offset: Offset(4, 0),
                            ),
                          ],
                  ),
                  child: NavigationRail(
                    selectedIndex: _selectedIndex,
                    onDestinationSelected: (index) =>
                        setState(() => _selectedIndex = index),
                    labelType: NavigationRailLabelType.all,
                    minWidth: 84,
                    leading: const Padding(
                      padding: EdgeInsets.only(top: 18, bottom: 20),
                      child: BrandMark(size: 40),
                    ),
                    destinations: _destinations
                        .map(
                          (d) => NavigationRailDestination(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            icon: Icon(d.icon),
                            selectedIcon: Icon(d.selectedIcon),
                            label: Text(d.label),
                          ),
                        )
                        .toList(),
                  ),
                ),
                Expanded(
                  child: IndexedStack(
                    index: _selectedIndex,
                    children: pages,
                  ),
                ),
              ],
            ),
          );
        }

        return Scaffold(
          body: IndexedStack(
            index: _selectedIndex,
            children: pages,
          ),
          bottomNavigationBar: Container(
            decoration: BoxDecoration(
              color: scheme.surface,
              border: isDark
                  ? const Border(
                      top: BorderSide(color: AppColors.borderDark),
                    )
                  : null,
              boxShadow: isDark
                  ? null
                  : const [
                      BoxShadow(
                        color: Color(0x0F24324B),
                        blurRadius: 18,
                        offset: Offset(0, -4),
                      ),
                    ],
            ),
            child: NavigationBar(
              selectedIndex: _selectedIndex,
              onDestinationSelected: (index) =>
                  setState(() => _selectedIndex = index),
              destinations: _destinations
                  .map(
                    (d) => NavigationDestination(
                      icon: Icon(d.icon),
                      selectedIcon: Icon(d.selectedIcon),
                      label: d.label,
                    ),
                  )
                  .toList(),
            ),
          ),
        );
      },
    );
  }
}
