import 'package:flutter/material.dart';

import '../models/smart_home_models.dart';
import '../state/device_state.dart';
import '../state/jarvis_app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/device_card.dart';
import '../widgets/notifications_sheet.dart';
import 'connected_devices_screen.dart';
import 'device_detail_sheet.dart';

/// Tab 1: Beranda (Dashboard utama) disusun menyerupai layout referensi 1:1:
/// panel cuaca/Informasi Umum putih menyatu di atas, strip tab ruangan bertitik,
/// grid kartu perangkat 2 kolom biru/putih, diikuti Quick Scenes & banner bawah.
class HomeTab extends StatelessWidget {
  const HomeTab({
    super.key,
    required this.appState,
    required this.onOpenPairing,
  });

  final JarvisAppState appState;
  final VoidCallback onOpenPairing;

  void _openConnectedDevices(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ConnectedDevicesScreen(appState: appState),
      ),
    );
  }

  void _showNotificationsSheet(BuildContext context) {
    NotificationsSheet.show(context, appState);
  }

  @override
  Widget build(BuildContext context) {
    final homeState = appState.homeProfileState;
    final deviceState = appState.deviceState;
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final topInset = MediaQuery.paddingOf(context).top;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // Panel hero putih menyatu ke tepi atas (sesuai referensi).
          SliverToBoxAdapter(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 960),
                child: Container(
                  decoration: BoxDecoration(
                    color: scheme.surface,
                    borderRadius: const BorderRadius.vertical(
                      bottom: Radius.circular(32),
                    ),
                    border: isDark
                        ? const Border(
                            bottom: BorderSide(color: AppColors.borderDark),
                          )
                        : null,
                    boxShadow: AppShadows.card(context),
                  ),
                  padding: EdgeInsets.fromLTRB(24, topInset + 20, 24, 24),
                  child: ListenableBuilder(
                    listenable: Listenable.merge([homeState, deviceState]),
                    builder: (context, _) {
                      final plnVa =
                          homeState.homeProfile?.plnCapacityVa ?? 1300;
                      final alertLevel = deviceState.powerAlertLevel(plnVa);
                      final activeAcTemps = deviceState.devices
                          .where(
                            (d) =>
                                d.category == DeviceCategory.ac && d.isOn,
                          )
                          .map((d) => d.temperatureC)
                          .toList();
                      final indoorTemp = activeAcTemps.isEmpty
                          ? 25
                          : (activeAcTemps.reduce((a, b) => a + b) /
                                  activeAcTemps.length)
                              .round();
                      const outdoorTemp = 20;
                      final hasAlert = homeState.notificationsEnabled &&
                          (alertLevel != PowerAlertLevel.safe ||
                              homeState.weakSignalRooms.isNotEmpty);

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              const _AmberCloudRainIcon(width: 42, height: 34),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      FormatHelper.shortDate(DateTime.now()),
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                        color: scheme.onSurfaceVariant,
                                      ),
                                    ),
                                    const SizedBox(height: 1),
                                    Text(
                                      'Berawan',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: -0.4,
                                        color: scheme.onSurface,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  IconSquareTile(
                                    icon: Icons.notifications_rounded,
                                    size: 46,
                                    isActive: true,
                                    onTap: () =>
                                        _showNotificationsSheet(context),
                                  ),
                                  if (hasAlert)
                                    Positioned(
                                      top: -2,
                                      right: -2,
                                      child: Container(
                                        width: 11,
                                        height: 11,
                                        decoration: BoxDecoration(
                                          color: alertLevel ==
                                                  PowerAlertLevel.overload
                                              ? AppColors.danger
                                              : AppColors.warning,
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: scheme.surface,
                                            width: 2,
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 26),
                          Text(
                            'Informasi Umum',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: scheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 18),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(left: 4),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    _RainDropsOutlineIcon(
                                      size: 26,
                                      color: scheme.onSurface,
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      'Hujan',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: scheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              _TemperatureMetric(
                                value: '$indoorTemp',
                                label: 'Suhu Dalam',
                              ),
                              Padding(
                                padding: const EdgeInsets.only(right: 4),
                                child: _TemperatureMetric(
                                  value: '$outdoorTemp',
                                  label: 'Suhu Luar',
                                ),
                              ),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          ),

          // Langsung strip tab ruangan bertitik & grid 2x2 sesuai foto referensi.
          SliverToBoxAdapter(
            child: ResponsiveContainer(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Tab ruangan dengan indikator titik navy di bawah tab aktif.
                  ListenableBuilder(
                    listenable: Listenable.merge([homeState, deviceState]),
                    builder: (context, _) {
                      final selected = deviceState.selectedRoomId;
                      return SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _RoomDotTab(
                              label: 'Semua',
                              isSelected: selected == null,
                              hasWarning: false,
                              onTap: () => deviceState.selectRoomFilter(null),
                            ),
                            for (final room in homeState.rooms)
                              _RoomDotTab(
                                label: room.name,
                                isSelected: selected == room.id,
                                hasWarning: !room.wifiSignalOk,
                                onTap: () =>
                                    deviceState.selectRoomFilter(room.id),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 14),

                  // Grid Kartu Perangkat (2 kolom mobile, 3 kolom layar lebar).
                  ListenableBuilder(
                    listenable: Listenable.merge([homeState, deviceState]),
                    builder: (context, _) {
                      final devices = deviceState.filteredDevices;
                      if (devices.isEmpty) {
                        return SoftSurfaceCard(
                          padding: const EdgeInsets.all(24),
                          child: Center(
                            child: Column(
                              children: [
                                Icon(
                                  Icons.devices_outlined,
                                  size: 32,
                                  color: scheme.onSurfaceVariant,
                                ),
                                const SizedBox(height: 8),
                                const Text(
                                  'Belum ada perangkat di ruangan ini.',
                                  style: TextStyle(fontWeight: FontWeight.w600),
                                ),
                                const SizedBox(height: 10),
                                OutlinedButton.icon(
                                  onPressed: onOpenPairing,
                                  icon: const Icon(Icons.add),
                                  label: const Text('Tambah Perangkat'),
                                ),
                              ],
                            ),
                          ),
                        );
                      }

                      return LayoutBuilder(
                        builder: (context, constraints) {
                          final columns = constraints.maxWidth >= 760
                              ? 3
                              : constraints.maxWidth >= 320
                                  ? 2
                                  : 1;
                          return GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: devices.length,
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: columns,
                              mainAxisSpacing: 16,
                              crossAxisSpacing: 16,
                              mainAxisExtent: 170,
                            ),
                            itemBuilder: (context, index) {
                              final device = devices[index];
                              final room = homeState.roomById(device.roomId);
                              return DeviceCard(
                                device: device,
                                roomName: room?.name ?? 'Ruangan',
                                wifiOk: room?.wifiSignalOk ?? true,
                                onToggle: () => deviceState.toggleDevice(
                                  device.id,
                                  sourceLabel: homeState.remoteAccessEnabled
                                      ? 'Jarak Jauh'
                                      : null,
                                ),
                                onTap: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => DeviceDetailScreen(
                                        deviceId: device.id,
                                        appState: appState,
                                      ),
                                    ),
                                  );
                                },
                              );
                            },
                          );
                        },
                      );
                    },
                  ),
                  const SizedBox(height: 24),

                  // Banner peringatan daya hanya muncul saat melewati 80% PLN.
                  ListenableBuilder(
                    listenable: Listenable.merge([homeState, deviceState]),
                    builder: (context, _) {
                      final plnVa =
                          homeState.homeProfile?.plnCapacityVa ?? 1300;
                      final alertLevel = deviceState.powerAlertLevel(plnVa);
                      if (alertLevel == PowerAlertLevel.safe) {
                        return const SizedBox.shrink();
                      }
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 18),
                        child: StatusBanner(
                          icon: alertLevel == PowerAlertLevel.overload
                              ? Icons.error_outline
                              : Icons.warning_amber_rounded,
                          title: alertLevel == PowerAlertLevel.overload
                              ? 'Overload Daya PLN ($plnVa VA)'
                              : 'Beban Mendekati Batas Aman',
                          message:
                              'Total aktif ${FormatHelper.watt(deviceState.totalCurrentWatt)} dari batas ${FormatHelper.watt(plnVa * 0.8)}.',
                          color: alertLevel == PowerAlertLevel.overload
                              ? AppColors.danger
                              : AppColors.warning,
                        ),
                      );
                    },
                  ),

                  // Ringkasan perangkat rumah + tombol Pairing (tetap di bawah grid
                  // agar bagian atas layar 100% bersih sesuai referensi).
                  ListenableBuilder(
                    listenable: Listenable.merge([homeState, deviceState]),
                    builder: (context, _) {
                      final plnVa =
                          homeState.homeProfile?.plnCapacityVa ?? 1300;
                      final canManage = homeState.homeManagementEnabled;
                      return SectionHeader(
                        title: 'Perangkat Rumah',
                        subtitle:
                            '${deviceState.activeDeviceCount}/${deviceState.devices.length} aktif · ${FormatHelper.watt(deviceState.totalCurrentWatt)} dari $plnVa VA',
                        trailing: TextButton.icon(
                          onPressed: canManage
                              ? onOpenPairing
                              : () {
                                  ScaffoldMessenger.of(context)
                                    ..hideCurrentSnackBar()
                                    ..showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Izin Kelola Rumah nonaktif. Aktifkan di tab Profil untuk menambah perangkat.',
                                        ),
                                      ),
                                    );
                                },
                          icon: Icon(
                            canManage ? Icons.add : Icons.lock_outline,
                            size: 18,
                            color: canManage
                                ? scheme.primary
                                : scheme.onSurfaceVariant,
                          ),
                          label: Text(
                            canManage ? 'Pairing' : 'Terkunci',
                            style: TextStyle(
                              color: canManage
                                  ? scheme.primary
                                  : scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 18),

                  // Quick Scenes (Home, Sleep, Away, Focus).
                  const SectionHeader(
                    title: 'Quick Scenes',
                    subtitle: 'Ubah banyak perangkat sekaligus dalam 1 ketukan',
                  ),
                  const SizedBox(height: 12),
                  ListenableBuilder(
                    listenable: deviceState,
                    builder: (context, _) {
                      return SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: deviceState.scenes.map((scene) {
                            final isSelected =
                                deviceState.activeSceneId == scene.id;
                            return Padding(
                              padding: const EdgeInsets.only(right: 10),
                              child: SoftSurfaceCard(
                                isPrimary: isSelected,
                                borderRadius: 16,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                onTap: () {
                                  deviceState.activateScene(
                                    scene.id,
                                    sourceLabel: homeState.remoteAccessEnabled
                                        ? 'Jarak Jauh'
                                        : null,
                                  );
                                  if (homeState.notificationsEnabled) {
                                    ScaffoldMessenger.of(context)
                                      ..hideCurrentSnackBar()
                                      ..showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            'Mode ${scene.name} diaktifkan',
                                          ),
                                          duration: const Duration(seconds: 2),
                                        ),
                                      );
                                  }
                                },
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      scene.icon,
                                      size: 18,
                                      color: isSelected
                                          ? Colors.white
                                          : scheme.primary,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      scene.name,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: isSelected
                                            ? Colors.white
                                            : scheme.onSurface,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 22),

                  // Banner biru akses cepat di bagian bawah.
                  SoftSurfaceCard(
                    isPrimary: true,
                    borderRadius: 24,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 18,
                    ),
                    onTap: () => _openConnectedDevices(context),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Akses Cepat Perangkat',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Lihat semua perangkat terhubung per kategori atau tambah alat baru.',
                                style: TextStyle(
                                  fontSize: 12,
                                  height: 1.4,
                                  color: Colors.white.withValues(alpha: 0.85),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 14),
                        Container(
                          width: 46,
                          height: 46,
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.arrow_forward_rounded,
                            color: scheme.primary,
                            size: 22,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TemperatureMetric extends StatelessWidget {
  const _TemperatureMetric({
    required this.value,
    required this.label,
  });

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.w700,
                height: 1,
                letterSpacing: -0.5,
                color: scheme.onSurface,
              ),
            ),
            const SizedBox(width: 2),
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Text(
                '°C',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  height: 1,
                  color: scheme.onSurface,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

/// Ikon awan kuning-oranye dengan titik hujan halus tanpa kotak latar.
class _AmberCloudRainIcon extends StatelessWidget {
  const _AmberCloudRainIcon({required this.width, required this.height});

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(width, height),
      painter: _AmberCloudRainPainter(),
    );
  }
}

class _AmberCloudRainPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cloudPaint = Paint()
      ..color = const Color(0xFFF9A825)
      ..style = PaintingStyle.fill;

    final baseRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        size.width * 0.08,
        size.height * 0.34,
        size.width * 0.84,
        size.height * 0.36,
      ),
      Radius.circular(size.height * 0.2),
    );
    canvas.drawRRect(baseRect, cloudPaint);
    canvas.drawCircle(
      Offset(size.width * 0.35, size.height * 0.36),
      size.width * 0.2,
      cloudPaint,
    );
    canvas.drawCircle(
      Offset(size.width * 0.58, size.height * 0.28),
      size.width * 0.24,
      cloudPaint,
    );
    canvas.drawCircle(
      Offset(size.width * 0.77, size.height * 0.43),
      size.width * 0.14,
      cloudPaint,
    );

    final dropPaint = Paint()
      ..color = const Color(0xFFFBC02D)
      ..style = PaintingStyle.fill;
    final drops = [
      Offset(size.width * 0.26, size.height * 0.82),
      Offset(size.width * 0.42, size.height * 0.90),
      Offset(size.width * 0.56, size.height * 0.81),
      Offset(size.width * 0.70, size.height * 0.90),
      Offset(size.width * 0.80, size.height * 0.80),
    ];
    for (final pt in drops) {
      canvas.drawCircle(pt, 1.8, dropPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Ikon dua tetes air garis tipis (outline) sesuai referensi Informasi Umum.
class _RainDropsOutlineIcon extends StatelessWidget {
  const _RainDropsOutlineIcon({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _RainDropsOutlinePainter(color),
    );
  }
}

class _RainDropsOutlinePainter extends CustomPainter {
  _RainDropsOutlinePainter(this.color);

  final Color color;

  void _drawDrop(Canvas canvas, Offset top, double w, double h, Paint paint) {
    final path = Path()
      ..moveTo(top.dx, top.dy)
      ..cubicTo(
        top.dx + w * 0.9,
        top.dy + h * 0.55,
        top.dx + w * 0.75,
        top.dy + h,
        top.dx,
        top.dy + h,
      )
      ..cubicTo(
        top.dx - w * 0.75,
        top.dy + h,
        top.dx - w * 0.9,
        top.dy + h * 0.55,
        top.dx,
        top.dy,
      )
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.65
      ..strokeJoin = StrokeJoin.round;

    _drawDrop(
      canvas,
      Offset(size.width * 0.35, size.height * 0.2),
      size.width * 0.34,
      size.height * 0.68,
      paint,
    );
    _drawDrop(
      canvas,
      Offset(size.width * 0.72, size.height * 0.14),
      size.width * 0.22,
      size.height * 0.44,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _RainDropsOutlinePainter oldDelegate) =>
      oldDelegate.color != color;
}

class _RoomDotTab extends StatelessWidget {
  const _RoomDotTab({
    required this.label,
    required this.isSelected,
    required this.hasWarning,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final bool hasWarning;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(2, 6, 22, 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected
                        ? scheme.onSurface
                        : scheme.onSurfaceVariant,
                  ),
                ),
                if (hasWarning) ...[
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.wifi_off,
                    size: 12,
                    color: AppColors.warning,
                  ),
                ],
              ],
            ),
            const SizedBox(height: 7),
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: isSelected ? 5 : 0,
              height: 5,
              decoration: BoxDecoration(
                color: isSelected ? scheme.onSurface : Colors.transparent,
                shape: BoxShape.circle,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
