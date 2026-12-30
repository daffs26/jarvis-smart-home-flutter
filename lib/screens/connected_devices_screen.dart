import 'package:flutter/material.dart';

import '../models/smart_home_models.dart';
import '../state/jarvis_app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/smart_switch.dart';
import 'device_detail_sheet.dart';
import 'pairing_sheet.dart';

/// Layar Perangkat Terhubung (menggabungkan pola kategori ikon kotak & daftar
/// terkelompok dengan badge jumlah biru serta toggle per kategori).
class ConnectedDevicesScreen extends StatefulWidget {
  const ConnectedDevicesScreen({
    super.key,
    required this.appState,
    this.initialCategory,
  });

  final JarvisAppState appState;
  final DeviceCategory? initialCategory;

  @override
  State<ConnectedDevicesScreen> createState() => _ConnectedDevicesScreenState();
}

class _ConnectedDevicesScreenState extends State<ConnectedDevicesScreen> {
  DeviceCategory? _selectedCategory;

  static const _categories = [
    DeviceCategory.lamp,
    DeviceCategory.ac,
    DeviceCategory.fan,
    DeviceCategory.tv,
    DeviceCategory.smartLock,
    DeviceCategory.cctv,
    DeviceCategory.exhaust,
  ];

  @override
  void initState() {
    super.initState();
    _selectedCategory = widget.initialCategory;
  }

  void _openPairing() {
    if (!widget.appState.homeProfileState.homeManagementEnabled) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Izin Kelola Rumah nonaktif. Aktifkan di tab Profil untuk menambah perangkat.',
            ),
          ),
        );
      return;
    }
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

  Future<void> _toggleCategoryGroup(
    DeviceCategory category,
    List<SmartDevice> devices,
    bool targetActive,
  ) async {
    if (category == DeviceCategory.smartLock && !targetActive) {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Buka Semua Kunci Pintu?'),
          content: const Text(
            'Pastikan Anda memang ingin membuka kunci seluruh Smart Lock yang terhubung.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Buka Kunci'),
            ),
          ],
        ),
      );
      if (confirm != true) return;
    }

    for (final d in devices) {
      final remote = widget.appState.homeProfileState.remoteAccessEnabled;
      widget.appState.deviceState.setDevicePower(
        d.id,
        targetActive,
        source: TriggerSource.manual,
        sourceLabel: remote
            ? 'Kategori ${category.label}, Jarak Jauh'
            : 'Kategori ${category.label}',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final deviceState = widget.appState.deviceState;
    final homeState = widget.appState.homeProfileState;
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Kembali',
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.chevron_left_rounded, size: 28),
        ),
        title: const Text('Perangkat Terhubung'),
        actions: [
          ListenableBuilder(
            listenable: widget.appState.homeProfileState,
            builder: (context, _) {
              final canManage =
                  widget.appState.homeProfileState.homeManagementEnabled;
              return IconButton(
                tooltip: canManage
                    ? 'Tambah Perangkat'
                    : 'Izin Kelola Rumah nonaktif',
                onPressed: _openPairing,
                icon: IconSquareTile(
                  icon: canManage ? Icons.add : Icons.lock_outline,
                  size: 38,
                  isActive: canManage,
                ),
              );
            },
          ),
          const SizedBox(width: 10),
        ],
      ),
      body: ListenableBuilder(
        listenable: Listenable.merge([deviceState, homeState]),
        builder: (context, _) {
          final allDevices = deviceState.devices;
          final grouped = <DeviceCategory, List<SmartDevice>>{};
          for (final d in allDevices) {
            if (_selectedCategory != null && d.category != _selectedCategory) {
              continue;
            }
            grouped.putIfAbsent(d.category, () => []).add(d);
          }

          return SingleChildScrollView(
            child: ResponsiveContainer(
              maxWidth: 760,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Strip filter kategori bergaya kotak ikon bulat (Image 4).
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.surface,
                      borderRadius: BorderRadius.circular(24),
                      border: isDark
                          ? Border.all(color: AppColors.borderDark)
                          : null,
                      boxShadow: AppShadows.card(context),
                    ),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _CategoryIconButton(
                            icon: Icons.grid_view_rounded,
                            label: 'Semua',
                            isSelected: _selectedCategory == null,
                            onTap: () =>
                                setState(() => _selectedCategory = null),
                          ),
                          const SizedBox(width: 12),
                          for (final cat in _categories) ...[
                            _CategoryIconButton(
                              icon: cat.icon,
                              label: cat.label,
                              isSelected: _selectedCategory == cat,
                              onTap: () => setState(
                                () => _selectedCategory =
                                    _selectedCategory == cat ? null : cat,
                              ),
                            ),
                            const SizedBox(width: 12),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  if (grouped.isEmpty)
                    SoftSurfaceCard(
                      padding: const EdgeInsets.all(28),
                      child: Column(
                        children: [
                          Icon(
                            Icons.devices_outlined,
                            size: 32,
                            color: scheme.onSurfaceVariant,
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Belum ada perangkat di kategori ini.',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 12),
                          FilledButton.icon(
                            onPressed: _openPairing,
                            icon: const Icon(Icons.add, size: 18),
                            label: const Text('Tambah Perangkat'),
                          ),
                        ],
                      ),
                    )
                  else
                    for (final entry in grouped.entries) ...[
                      _ConnectedCategoryCard(
                        category: entry.key,
                        devices: entry.value,
                        roomNames: entry.value
                            .map((d) => homeState.roomNameById(d.roomId))
                            .toSet()
                            .toList(),
                        onToggleGroup: (val) =>
                            _toggleCategoryGroup(entry.key, entry.value, val),
                        onOpenDevice: (device) {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => DeviceDetailScreen(
                                deviceId: device.id,
                                appState: widget.appState,
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 14),
                    ],
                  const SizedBox(height: 16),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _CategoryIconButton extends StatelessWidget {
  const _CategoryIconButton({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        width: 64,
        child: Column(
          children: [
            IconSquareTile(
              icon: icon,
              size: 52,
              isActive: isSelected,
            ),
            const SizedBox(height: 6),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? scheme.onSurface : scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ConnectedCategoryCard extends StatelessWidget {
  const _ConnectedCategoryCard({
    required this.category,
    required this.devices,
    required this.roomNames,
    required this.onToggleGroup,
    required this.onOpenDevice,
  });

  final DeviceCategory category;
  final List<SmartDevice> devices;
  final List<String> roomNames;
  final ValueChanged<bool> onToggleGroup;
  final ValueChanged<SmartDevice> onOpenDevice;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isLock = category == DeviceCategory.smartLock;
    final activeCount = devices.where((d) => isLock ? d.isLocked : d.isOn).length;
    final isConnected = activeCount > 0;
    final totalWatt = devices.fold<double>(0, (sum, d) => sum + d.currentWatt);

    return SoftSurfaceCard(
      borderRadius: 22,
      padding: const EdgeInsets.all(14),
      onTap: () => onOpenDevice(devices.first),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Badge vertikal biru dengan ikon + jumlah unit (Image 5).
          Container(
            width: 58,
            height: 76,
            decoration: BoxDecoration(
              color: isConnected
                  ? scheme.primary
                  : (isDark
                      ? AppColors.surfaceElevatedDark
                      : AppColors.primarySoftLight),
              borderRadius: BorderRadius.circular(16),
              boxShadow: isConnected ? AppShadows.primaryCard(context) : null,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  category.icon,
                  color: isConnected ? Colors.white : scheme.onSurfaceVariant,
                  size: 24,
                ),
                const SizedBox(height: 6),
                Text(
                  '${devices.length}',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: isConnected ? Colors.white : scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isConnected
                      ? 'Terhubung · $activeCount/${devices.length} aktif · ${FormatHelper.watt(totalWatt)}'
                      : 'Nonaktif · ${devices.length} unit',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: isConnected
                        ? scheme.primary
                        : scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  category.label,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: roomNames.map((room) {
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: scheme.outline),
                      ),
                      child: Text(
                        room,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          SmartToggle(
            value: isConnected,
            semanticsLabel: 'Ubah semua ${category.label}',
            onChanged: onToggleGroup,
          ),
        ],
      ),
    );
  }
}
