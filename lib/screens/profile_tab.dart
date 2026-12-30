import 'package:flutter/material.dart';

import '../data/default_seed.dart';
import '../models/smart_home_models.dart';
import '../state/jarvis_app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/smart_switch.dart';
import 'connected_devices_screen.dart';
import 'onboarding_screen.dart';

/// Tab 4: Profil & Pengaturan mengikuti desain referensi:
/// avatar bulat di tengah, nama + tombol biru Edit Profil, kartu grup Izin
/// (terhubung langsung ke HomeProfileState global), dan kartu grup Akses.
class ProfileTab extends StatelessWidget {
  const ProfileTab({super.key, required this.appState});

  final JarvisAppState appState;

  String _initials(String name) {
    final parts =
        name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return 'JV';
    if (parts.length == 1) {
      final word = parts.first;
      return word.substring(0, word.length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  void _openEditProfileSheet(BuildContext context) {
    final homeState = appState.homeProfileState;
    final nameController = TextEditingController(
      text: homeState.currentUser?.name ?? '',
    );
    final homeController = TextEditingController(
      text: homeState.homeProfile?.homeName ?? '',
    );
    final scheme = Theme.of(context).colorScheme;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: scheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              bottom: MediaQuery.viewInsetsOf(sheetContext).bottom + 20,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Edit Profil',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'Nama Lengkap',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: homeController,
                  decoration: const InputDecoration(
                    labelText: 'Nama Rumah',
                  ),
                ),
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: () {
                    homeState.updateProfile(
                      userName: nameController.text,
                      homeName: homeController.text,
                    );
                    Navigator.of(sheetContext).pop();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(
                          const SnackBar(
                            content: Text('Profil berhasil diperbarui.'),
                          ),
                        );
                    }
                  },
                  child: const Text('Simpan Perubahan'),
                ),
              ],
            ),
          ),
        );
      },
    ).whenComplete(() {
      nameController.dispose();
      homeController.dispose();
    });
  }

  Future<void> _confirmReset(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Reset Data Default?'),
        content: const Text(
          'Semua perubahan perangkat, jadwal, dan log akan dikembalikan ke data awal simulasi.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      appState.resetAllData();
      if (context.mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text('Data simulasi dikembalikan ke default.'),
            ),
          );
      }
    }
  }

  void _showSafetyGuideSheet(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: scheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Alat yang Tidak Disarankan Otomatis',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  for (final item in DefaultSeed.unsupportedCatalog) ...[
                    SoftSurfaceCard(
                      borderRadius: 16,
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const IconSquareTile(
                            icon: Icons.warning_amber_rounded,
                            size: 40,
                            accentColor: AppColors.warning,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.title,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  item.safetyNote,
                                  style: TextStyle(
                                    fontSize: 12,
                                    height: 1.4,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _showCompatibilitySheet(BuildContext context) {
    final homeState = appState.homeProfileState;
    final check = homeState.compatibility;
    final home = homeState.homeProfile;
    final scheme = Theme.of(context).colorScheme;
    if (check == null) return;

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: scheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Status Kompatibilitas',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    CompatibilityBadge(status: check.resultStatus),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  '${home?.homeName ?? "Rumah"} · PLN ${home?.plnCapacityVa ?? 1300} VA · Wi-Fi 2.4 GHz: ${check.hasWifi24Ghz ? "Aktif" : "Tidak aktif"}',
                  style: TextStyle(
                    fontSize: 12,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                for (final rec in check.recommendations) ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      '• $rec',
                      style: const TextStyle(fontSize: 13, height: 1.4),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () {
                    Navigator.of(sheetContext).pop();
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => OnboardingScreen(
                          homeProfileState: homeState,
                          isRecheck: true,
                        ),
                      ),
                    );
                  },
                  child: const Text('Cek Ulang Kompatibilitas'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showToggleFeedback(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          duration: const Duration(seconds: 2),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final homeState = appState.homeProfileState;
    final themeState = appState.themeState;
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil'),
      ),
      body: ListenableBuilder(
        listenable: Listenable.merge([homeState, themeState]),
        builder: (context, _) {
          final user = homeState.currentUser;
          final home = homeState.homeProfile;
          final check = homeState.compatibility;
          final displayName = user?.name ?? 'Pengguna';

          return SingleChildScrollView(
            child: ResponsiveContainer(
              maxWidth: 680,
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Avatar bulat, nama pengguna, dan tombol biru Edit Profil.
                  Center(
                    child: Container(
                      width: 96,
                      height: 96,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isDark
                            ? AppColors.surfaceElevatedDark
                            : AppColors.primarySoftLight,
                        border: Border.all(
                          color: isDark ? AppColors.borderDark : Colors.white,
                          width: 3,
                        ),
                        boxShadow: AppShadows.card(context),
                      ),
                      child: Center(
                        child: Text(
                          _initials(displayName),
                          style: TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5,
                            color: scheme.primary,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    displayName,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                  if (home != null) ...[
                    const SizedBox(height: 3),
                    Text(
                      '${home.homeName} · PLN ${home.plnCapacityVa} VA · ${homeState.connectionModeLabel}',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  Center(
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: AppShadows.primaryCard(context),
                      ),
                      child: FilledButton(
                        onPressed: () => _openEditProfileSheet(context),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(148, 42),
                          padding: const EdgeInsets.symmetric(horizontal: 26),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          textStyle: const TextStyle(
                            fontFamily: 'DMSans',
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        child: const Text('Edit Profil'),
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),

                  // Seksi 1: Izin (terhubung langsung ke HomeProfileState & ThemeState).
                  Text(
                    'Izin',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SoftSurfaceCard(
                    borderRadius: 22,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    child: Column(
                      children: [
                        _ProfileToggleRow(
                          icon: Icons.home_outlined,
                          label: 'Kelola Rumah',
                          subtitle: homeState.homeManagementEnabled
                              ? 'Tambah, edit, dan hapus perangkat aktif'
                              : 'Mode kontrol saja (edit & pairing dikunci)',
                          value: homeState.homeManagementEnabled,
                          onChanged: (v) {
                            homeState.setHomeManagementEnabled(v);
                            _showToggleFeedback(
                              context,
                              v
                                  ? 'Izin Kelola Rumah diaktifkan.'
                                  : 'Izin Kelola Rumah dimatikan. Edit & pairing dikunci.',
                            );
                          },
                        ),
                        _ProfileToggleRow(
                          icon: Icons.phonelink_setup_outlined,
                          label: 'Akses Jarak Jauh',
                          subtitle:
                              'Mode koneksi: ${homeState.connectionModeLabel}',
                          value: homeState.remoteAccessEnabled,
                          onChanged: (v) {
                            homeState.setRemoteAccessEnabled(v);
                            _showToggleFeedback(
                              context,
                              v
                                  ? 'Simulasi beralih ke mode Jarak Jauh.'
                                  : 'Simulasi beralih ke mode Lokal (Wi-Fi).',
                            );
                          },
                        ),
                        _ProfileToggleRow(
                          icon: Icons.notifications_none_rounded,
                          label: 'Notifikasi',
                          subtitle: homeState.notificationsEnabled
                              ? 'Badge peringatan & pesan status aktif'
                              : 'Badge peringatan & pesan status disembunyikan',
                          value: homeState.notificationsEnabled,
                          onChanged: (v) {
                            homeState.setNotificationsEnabled(v);
                            _showToggleFeedback(
                              context,
                              v
                                  ? 'Notifikasi diaktifkan.'
                                  : 'Notifikasi dimatikan.',
                            );
                          },
                        ),
                        _ProfileToggleRow(
                          icon: themeState.isDarkMode
                              ? Icons.dark_mode_outlined
                              : Icons.light_mode_outlined,
                          label: 'Mode Gelap',
                          subtitle: themeState.isDarkMode
                              ? 'Tampilan gelap aktif'
                              : 'Tampilan terang aktif',
                          value: themeState.isDarkMode,
                          onChanged: (_) => themeState.toggleTheme(),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Seksi 2: Akses (grouped card dengan chevron kanan).
                  Text(
                    'Akses',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SoftSurfaceCard(
                    borderRadius: 22,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    child: Column(
                      children: [
                        _ProfileLinkRow(
                          icon: Icons.meeting_room_outlined,
                          label: 'Ruangan & Perangkat',
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => ConnectedDevicesScreen(
                                  appState: appState,
                                ),
                              ),
                            );
                          },
                        ),
                        _ProfileLinkRow(
                          icon: Icons.verified_user_outlined,
                          label: 'Kompatibilitas Rumah',
                          badgeText: check?.resultStatus ==
                                  CompatibilityStatus.compatible
                              ? 'Siap'
                              : check?.resultStatus ==
                                      CompatibilityStatus.partial
                                  ? 'Sebagian'
                                  : null,
                          onTap: () => _showCompatibilitySheet(context),
                        ),
                        _ProfileLinkRow(
                          icon: Icons.shield_outlined,
                          label: 'Layanan & Keamanan Alat',
                          onTap: () => _showSafetyGuideSheet(context),
                        ),
                        _ProfileLinkRow(
                          icon: Icons.restart_alt_rounded,
                          label: 'Reset Data Default',
                          onTap: () => _confirmReset(context),
                        ),
                        _ProfileLinkRow(
                          icon: Icons.logout_rounded,
                          label: 'Keluar Akun',
                          isDestructive: true,
                          onTap: homeState.logout,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  Text(
                    'J.A.R.V.I.S Smart Home · Projek UAS Pemrograman Mobile (Semester 5)',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ProfileIconBox extends StatelessWidget {
  const _ProfileIconBox({
    required this.icon,
    this.isDestructive = false,
  });

  final IconData icon;
  final bool isDestructive;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDestructive
        ? AppColors.danger.withValues(alpha: 0.1)
        : (isDark
            ? AppColors.surfaceElevatedDark
            : AppColors.primarySoftLight);
    final fg = isDestructive ? AppColors.danger : scheme.onSurface;

    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, size: 20, color: fg),
    );
  }
}

class _ProfileToggleRow extends StatelessWidget {
  const _ProfileToggleRow({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String label;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => onChanged(!value),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        child: Row(
          children: [
            _ProfileIconBox(icon: icon),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            SmartToggle(
              value: value,
              semanticsLabel: label,
              onChanged: onChanged,
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileLinkRow extends StatelessWidget {
  const _ProfileLinkRow({
    required this.icon,
    required this.label,
    required this.onTap,
    this.badgeText,
    this.isDestructive = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final String? badgeText;
  final bool isDestructive;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        child: Row(
          children: [
            _ProfileIconBox(icon: icon, isDestructive: isDestructive),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: isDestructive ? AppColors.danger : scheme.onSurface,
                ),
              ),
            ),
            if (badgeText != null) ...[
              Text(
                badgeText!,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 6),
            ],
            Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: isDestructive
                  ? AppColors.danger
                  : scheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}
