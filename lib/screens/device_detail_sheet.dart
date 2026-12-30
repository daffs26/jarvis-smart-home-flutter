import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/smart_home_models.dart';
import '../state/device_state.dart';
import '../state/jarvis_app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/smart_switch.dart';

/// Layar kontrol detail perangkat bergaya referensi (dial melingkar di panel
/// putih, carousel perangkat seruangan di atas, dan 3 kartu aksi biru di bawah).
class DeviceDetailScreen extends StatefulWidget {
  const DeviceDetailScreen({
    super.key,
    required this.deviceId,
    required this.appState,
  });

  final String deviceId;
  final JarvisAppState appState;

  @override
  State<DeviceDetailScreen> createState() => _DeviceDetailScreenState();
}

class _DeviceDetailScreenState extends State<DeviceDetailScreen> {
  late String _currentDeviceId;

  @override
  void initState() {
    super.initState();
    _currentDeviceId = widget.deviceId;
  }

  Future<void> _toggleSmartLock(SmartDevice device) async {
    if (device.isLocked) {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Buka Kunci Pintu?'),
          content: Text(
            'Pastikan Anda memang ingin membuka ${device.name}. Aktivitas ini akan dicatat di log.',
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
    final remote = widget.appState.homeProfileState.remoteAccessEnabled;
    widget.appState.deviceState.toggleDevice(
      device.id,
      sourceLabel: remote ? 'Jarak Jauh' : null,
    );
  }

  void _cyclePrimaryAction(SmartDevice device) {
    final deviceState = widget.appState.deviceState;
    switch (device.category) {
      case DeviceCategory.lamp:
        final next = device.brightness < 50
            ? 65
            : device.brightness < 90
                ? 100
                : 30;
        deviceState.updateLampBrightness(device.id, next, log: true);
      case DeviceCategory.ac:
        final modes = AcMode.values;
        final nextIndex = (modes.indexOf(device.acMode) + 1) % modes.length;
        deviceState.updateAcSettings(device.id, acMode: modes[nextIndex]);
      case DeviceCategory.fan:
        final nextSpeed = (device.fanSpeed % 3) + 1;
        deviceState.updateFanSpeed(device.id, nextSpeed);
      case DeviceCategory.smartLock:
        _toggleSmartLock(device);
      default:
        deviceState.toggleDevice(
          device.id,
          sourceLabel: widget.appState.homeProfileState.remoteAccessEnabled
              ? 'Jarak Jauh'
              : null,
        );
    }
  }

  String _primaryTileLabel(SmartDevice device) {
    return switch (device.category) {
      DeviceCategory.lamp => device.brightness >= 90
          ? 'Terang'
          : device.brightness >= 50
              ? 'Normal'
              : 'Redup',
      DeviceCategory.ac => device.acMode.label,
      DeviceCategory.fan => 'Level ${device.fanSpeed}',
      DeviceCategory.smartLock => device.isLocked ? 'Terkunci' : 'Terbuka',
      _ => device.isOn ? 'Aktif' : 'Mati',
    };
  }

  String _primaryTileSublabel(SmartDevice device) {
    return switch (device.category) {
      DeviceCategory.lamp => 'Preset',
      DeviceCategory.ac => 'Mode AC',
      DeviceCategory.fan => 'Kecepatan',
      DeviceCategory.smartLock => 'Keamanan',
      _ => 'Status',
    };
  }

  void _showQuickTimerSheet(SmartDevice device) {
    final selectedTime = TimeOfDay(
      hour: (DateTime.now().hour + 1) % 24,
      minute: 0,
    );
    final activeTimer =
        widget.appState.scheduleState.activeCountdownForDevice(device.id);
    final isLock = device.category == DeviceCategory.smartLock;
    final defaultTurnOn = isLock ? !device.isLocked : !device.isOn;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => _QuickTimerSheet(
        device: device,
        initialTime: selectedTime,
        defaultTurnOn: defaultTurnOn,
        activeTimer: activeTimer,
        onStartCountdown: (duration, turnOn) {
          widget.appState.scheduleState.startCountdown(
            deviceId: device.id,
            duration: duration,
            targetIsOn: turnOn,
          );
          if (mounted) {
            final verb = isLock
                ? (turnOn ? 'mengunci' : 'membuka')
                : (turnOn ? 'menyalakan' : 'mematikan');
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(
                  content: Text(
                    'Timer aktif untuk $verb ${device.name}.',
                  ),
                ),
              );
          }
        },
        onCancelCountdown: () {
          widget.appState.scheduleState.cancelCountdownForDevice(device.id);
          if (mounted) {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                const SnackBar(
                  content: Text('Timer hitung mundur dibatalkan.'),
                ),
              );
          }
        },
        onSave: (title, time, turnOn) {
          final err = widget.appState.scheduleState.addSchedule(
            title: title,
            hour: time.hour,
            minute: time.minute,
            activeDays: const [1, 2, 3, 4, 5, 6, 7],
            targetType: ScheduleTargetType.device,
            deviceId: device.id,
            targetIsOn: turnOn,
          );
          if (err == null && mounted) {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(content: Text('Jadwal "$title" ditambahkan.')),
              );
          }
          return err;
        },
      ),
    );
  }

  void _showEditSheet(SmartDevice device) {
    if (!widget.appState.homeProfileState.homeManagementEnabled) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Izin Kelola Rumah nonaktif. Aktifkan di tab Profil untuk mengubah atau menghapus perangkat.',
            ),
          ),
        );
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _EditDeviceSheet(
        device: device,
        appState: widget.appState,
        onDeleted: () {
          if (mounted) Navigator.of(context).pop();
        },
      ),
    );
  }

  void _handleDialChanged(SmartDevice device, double normalized) {
    final deviceState = widget.appState.deviceState;
    if (device.category == DeviceCategory.lamp) {
      final brightness = (10 + normalized * 90).round();
      deviceState.updateLampBrightness(device.id, brightness);
    } else if (device.category == DeviceCategory.ac) {
      final temp = (16 + normalized * 14).round();
      deviceState.updateAcSettings(device.id, temperatureC: temp);
    } else if (device.category == DeviceCategory.fan) {
      final speed = (1 + normalized * 2).round();
      deviceState.updateFanSpeed(device.id, speed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final deviceState = widget.appState.deviceState;
    final homeState = widget.appState.homeProfileState;
    final scheduleState = widget.appState.scheduleState;
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ListenableBuilder(
      listenable: Listenable.merge([deviceState, homeState, scheduleState]),
      builder: (context, _) {
        final device = deviceState.deviceById(_currentDeviceId);
        if (device == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Detail Perangkat')),
            body: const Center(child: Text('Perangkat tidak ditemukan.')),
          );
        }

        final isLock = device.category == DeviceCategory.smartLock;
        final isActive = isLock ? device.isLocked : device.isOn;
        final activeTimer = scheduleState.activeCountdownForDevice(device.id);
        final now = DateTime.now();
        final roomDevices = deviceState.devices
            .where((d) => d.roomId == device.roomId)
            .toList(growable: false);
        final currentIndex = roomDevices.indexWhere((d) => d.id == device.id);
        final prevDevice =
            currentIndex > 0 ? roomDevices[currentIndex - 1] : null;
        final nextDevice =
            currentIndex >= 0 && currentIndex < roomDevices.length - 1
                ? roomDevices[currentIndex + 1]
                : null;

        final dailyKwh = (device.currentWatt * 8) / 1000;
        final (dialValue, dialNumber, dialUnit, dialSubtitle, isAdjustable) =
            switch (device.category) {
          DeviceCategory.lamp => (
              (device.brightness - 10) / 90,
              '${device.brightness}',
              '%',
              '${FormatHelper.watt(device.currentWatt)} · ${dailyKwh.toStringAsFixed(2)} kWh/hari',
              true,
            ),
          DeviceCategory.ac => (
              (device.temperatureC - 16) / 14,
              '${device.temperatureC}',
              '°C',
              'Mode ${device.acMode.label} · ${FormatHelper.watt(device.currentWatt)}',
              true,
            ),
          DeviceCategory.fan => (
              (device.fanSpeed - 1) / 2,
              '${device.fanSpeed}',
              'Lv',
              '${FormatHelper.watt(device.currentWatt)} · ${dailyKwh.toStringAsFixed(2)} kWh/hari',
              true,
            ),
          DeviceCategory.smartLock => (
              device.isLocked ? 1.0 : 0.12,
              device.isLocked ? 'Kunci' : 'Buka',
              '',
              'Standby ${FormatHelper.watt(device.currentWatt)}',
              false,
            ),
          _ => (
              device.isOn ? 0.72 : 0.08,
              device.currentWatt.toStringAsFixed(
                device.currentWatt == device.currentWatt.roundToDouble() ? 0 : 1,
              ),
              'W',
              '${dailyKwh.toStringAsFixed(2)} kWh/hari estimasi',
              false,
            ),
        };

        return Scaffold(
          appBar: AppBar(
            leading: IconButton(
              tooltip: 'Kembali',
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.chevron_left_rounded, size: 28),
            ),
            title: Text(
              device.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: SmartToggle(
                  value: isActive,
                  semanticsLabel: 'Ubah status ${device.name}',
                  onChanged: (_) => isLock
                      ? _toggleSmartLock(device)
                      : deviceState.toggleDevice(
                          device.id,
                          sourceLabel: homeState.remoteAccessEnabled
                              ? 'Jarak Jauh'
                              : null,
                        ),
                ),
              ),
            ],
          ),
          body: Column(
            children: [
              // Strip carousel perangkat seruangan (Image 2 bagian atas).
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: prevDevice == null
                            ? const SizedBox.shrink()
                            : _MiniSiblingDevice(
                                device: prevDevice,
                                onTap: () => setState(
                                  () => _currentDeviceId = prevDevice.id,
                                ),
                              ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Column(
                          children: [
                            Icon(
                              device.category.icon,
                              size: 36,
                              color: isActive
                                  ? scheme.primary
                                  : scheme.onSurfaceVariant,
                            ),
                            const SizedBox(height: 6),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.bolt_rounded,
                                  size: 14,
                                  color: scheme.primary,
                                ),
                                const SizedBox(width: 2),
                                Text(
                                  '${dailyKwh.toStringAsFixed(2)} kWh',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              homeState.roomNameById(device.roomId),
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
                      Expanded(
                        child: nextDevice == null
                            ? const SizedBox.shrink()
                            : _MiniSiblingDevice(
                                device: nextDevice,
                                onTap: () => setState(
                                  () => _currentDeviceId = nextDevice.id,
                                ),
                              ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // Panel putih bulat penuh di bagian bawah dengan dial + 3 kartu biru.
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: scheme.surface,
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(32)),
                    border: isDark
                        ? const Border(
                            top: BorderSide(color: AppColors.borderDark),
                          )
                        : null,
                    boxShadow: AppShadows.card(context),
                  ),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 520),
                        child: Column(
                          children: [
                            // Dial melingkar interaktif.
                            _RadialDeviceDial(
                              value: dialValue.clamp(0.0, 1.0),
                              displayValue: dialNumber,
                              unit: dialUnit,
                              subtitle: dialSubtitle,
                              interactive: isAdjustable,
                              activeColor: isActive
                                  ? scheme.primary
                                  : scheme.onSurfaceVariant,
                              onChanged: (val) =>
                                  _handleDialChanged(device, val),
                            ),
                            if (isAdjustable) ...[
                              const SizedBox(height: 16),
                              _QuickAdjustmentControl(
                                device: device,
                                deviceState: deviceState,
                              ),
                            ] else ...[
                              const SizedBox(height: 16),
                              Text(
                                '${device.integrationMethod.label} · Kode ${device.pairingCode}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                            if (activeTimer != null) ...[
                              const SizedBox(height: 16),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: scheme.primary.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color:
                                        scheme.primary.withValues(alpha: 0.28),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.timer_outlined,
                                      size: 18,
                                      color: scheme.primary,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        '${activeTimer.targetIsOn ? (isLock ? "Kunci" : "Nyalakan") : (isLock ? "Buka" : "Matikan")} dalam ${activeTimer.formattedRemaining(now)}',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: scheme.primary,
                                        ),
                                      ),
                                    ),
                                    TextButton(
                                      style: TextButton.styleFrom(
                                        foregroundColor: AppColors.danger,
                                        minimumSize: const Size(0, 32),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                        ),
                                        tapTargetSize:
                                            MaterialTapTargetSize.shrinkWrap,
                                      ),
                                      onPressed: () => scheduleState
                                          .cancelCountdownForDevice(device.id),
                                      child: const Text('Batal'),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            const SizedBox(height: 28),

                            // 3 kartu aksi biru di bagian bawah (Image 2).
                            Row(
                              children: [
                                Expanded(
                                  child: _BlueActionTile(
                                    icon: device.category == DeviceCategory.lamp
                                        ? Icons.wb_sunny_outlined
                                        : device.category == DeviceCategory.ac
                                            ? Icons.tune_rounded
                                            : device.category ==
                                                    DeviceCategory.fan
                                                ? Icons.air_rounded
                                                : Icons.power_settings_new,
                                    label: _primaryTileSublabel(device),
                                    value: _primaryTileLabel(device),
                                    onTap: () => _cyclePrimaryAction(device),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _BlueActionTile(
                                    icon: activeTimer != null
                                        ? Icons.timer_outlined
                                        : Icons.alarm_outlined,
                                    label: activeTimer != null
                                        ? 'Timer Aktif'
                                        : 'Atur',
                                    value: activeTimer != null
                                        ? activeTimer.formattedRemaining(now)
                                        : 'Timer',
                                    onTap: () => _showQuickTimerSheet(device),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _BlueActionTile(
                                    icon: homeState.homeManagementEnabled
                                        ? Icons.tune_outlined
                                        : Icons.lock_outline,
                                    label: homeState.homeManagementEnabled
                                        ? 'Kelola'
                                        : 'Terkunci',
                                    value: 'Edit Info',
                                    onTap: () => _showEditSheet(device),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            TextButton.icon(
                              onPressed: () =>
                                  deviceState.toggleFavorite(device.id),
                              icon: Icon(
                                device.isFavorite
                                    ? Icons.star_rounded
                                    : Icons.star_outline_rounded,
                                color: device.isFavorite
                                    ? AppColors.warning
                                    : scheme.onSurfaceVariant,
                              ),
                              label: Text(
                                device.isFavorite
                                    ? 'Disimpan di Favorit'
                                    : 'Tandai sebagai Favorit',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _MiniSiblingDevice extends StatelessWidget {
  const _MiniSiblingDevice({
    required this.device,
    required this.onTap,
  });

  final SmartDevice device;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        child: Opacity(
          opacity: 0.52,
          child: Column(
            children: [
              Icon(device.category.icon, size: 22, color: scheme.onSurface),
              const SizedBox(height: 6),
              Text(
                device.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RadialDeviceDial extends StatelessWidget {
  const _RadialDeviceDial({
    required this.value,
    required this.displayValue,
    required this.unit,
    required this.subtitle,
    required this.interactive,
    required this.activeColor,
    required this.onChanged,
  });

  final double value;
  final String displayValue;
  final String unit;
  final String subtitle;
  final bool interactive;
  final Color activeColor;
  final ValueChanged<double> onChanged;

  void _updateFromLocalPosition(Offset local, double size) {
    if (!interactive) return;
    final center = Offset(size / 2, size / 2);
    final dx = local.dx - center.dx;
    final dy = local.dy - center.dy;
    var angle = math.atan2(dy, dx);
    // Mulai dari 135 deg (bawah kiri) hingga 405 deg (bawah kanan), rentang 270 deg.
    if (angle < math.pi / 2) {
      angle += math.pi * 2;
    }
    const start = math.pi * 0.75;
    const sweep = math.pi * 1.5;
    final normalized = ((angle - start) / sweep).clamp(0.0, 1.0);
    onChanged(normalized);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    const dialSize = 230.0;

    return GestureDetector(
      onPanUpdate: interactive
          ? (details) => _updateFromLocalPosition(details.localPosition, dialSize)
          : null,
      onTapDown: interactive
          ? (details) => _updateFromLocalPosition(details.localPosition, dialSize)
          : null,
      child: SizedBox(
        width: dialSize,
        height: dialSize,
        child: CustomPaint(
          painter: _RadialDialPainter(
            progress: value,
            activeColor: activeColor,
            trackColor: isDark
                ? AppColors.surfaceElevatedDark
                : AppColors.primarySoftLight,
          ),
          child: Center(
            child: Container(
              width: 152,
              height: 152,
              decoration: BoxDecoration(
                color: scheme.surface,
                shape: BoxShape.circle,
                boxShadow: AppShadows.card(context),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        displayValue,
                        style: TextStyle(
                          fontSize: 34,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -1,
                          color: scheme.onSurface,
                        ),
                      ),
                      if (unit.isNotEmpty) ...[
                        const SizedBox(width: 4),
                        Text(
                          unit,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 6),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Text(
                      subtitle,
                      maxLines: 2,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11,
                        height: 1.3,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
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

class _RadialDialPainter extends CustomPainter {
  _RadialDialPainter({
    required this.progress,
    required this.activeColor,
    required this.trackColor,
  });

  final double progress;
  final Color activeColor;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final haloRadius = size.width * 0.44;
    final ringRadius = size.width * 0.37;
    const startAngle = math.pi * 0.75;
    const totalSweep = math.pi * 1.5;

    // Halo lembut di luar cincin utama.
    final haloPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 22
      ..color = trackColor;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: haloRadius),
      0,
      math.pi * 2,
      false,
      haloPaint,
    );

    // Track tipis abu-biru.
    final baseTrack = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..color = activeColor.withValues(alpha: 0.16);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: ringRadius),
      startAngle,
      totalSweep,
      false,
      baseTrack,
    );

    // Busur aktif biru + titik pegangan di awal dan ujung.
    final activeSweep = (totalSweep * progress).clamp(0.05, totalSweep);
    final activePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..color = activeColor;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: ringRadius),
      startAngle,
      activeSweep,
      false,
      activePaint,
    );

    final startDot = Offset(
      center.dx + ringRadius * math.cos(startAngle),
      center.dy + ringRadius * math.sin(startAngle),
    );
    final endAngle = startAngle + activeSweep;
    final endDot = Offset(
      center.dx + ringRadius * math.cos(endAngle),
      center.dy + ringRadius * math.sin(endAngle),
    );

    final dotPaint = Paint()..color = activeColor;
    canvas.drawCircle(startDot, 4.5, dotPaint);
    canvas.drawCircle(endDot, 6, dotPaint);
  }

  @override
  bool shouldRepaint(covariant _RadialDialPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.activeColor != activeColor ||
        oldDelegate.trackColor != trackColor;
  }
}

class _QuickAdjustmentControl extends StatelessWidget {
  const _QuickAdjustmentControl({
    required this.device,
    required this.deviceState,
  });

  final SmartDevice device;
  final DeviceState deviceState;

  @override
  Widget build(BuildContext context) {
    if (device.category == DeviceCategory.lamp) {
      return Slider(
        value: device.brightness.toDouble(),
        min: 10,
        max: 100,
        divisions: 9,
        label: '${device.brightness}%',
        onChanged: (value) =>
            deviceState.updateLampBrightness(device.id, value.round()),
        onChangeEnd: (value) => deviceState.updateLampBrightness(
          device.id,
          value.round(),
          log: true,
        ),
      );
    }

    if (device.category == DeviceCategory.ac) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton.outlined(
            tooltip: 'Turunkan suhu',
            onPressed: () => deviceState.updateAcSettings(
              device.id,
              temperatureC: device.temperatureC - 1,
            ),
            icon: const Icon(Icons.remove),
          ),
          const SizedBox(width: 24),
          Text(
            '${device.temperatureC}°C',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(width: 24),
          IconButton.outlined(
            tooltip: 'Naikkan suhu',
            onPressed: () => deviceState.updateAcSettings(
              device.id,
              temperatureC: device.temperatureC + 1,
            ),
            icon: const Icon(Icons.add),
          ),
        ],
      );
    }

    return SegmentedButton<int>(
      segments: const [
        ButtonSegment(value: 1, label: Text('Lv 1')),
        ButtonSegment(value: 2, label: Text('Lv 2')),
        ButtonSegment(value: 3, label: Text('Lv 3')),
      ],
      selected: {device.fanSpeed},
      onSelectionChanged: (values) =>
          deviceState.updateFanSpeed(device.id, values.first),
    );
  }
}

class _BlueActionTile extends StatelessWidget {
  const _BlueActionTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SoftSurfaceCard(
      isPrimary: true,
      borderRadius: 18,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Colors.white, size: 22),
          const SizedBox(height: 18),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              color: Colors.white.withValues(alpha: 0.78),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickTimerSheet extends StatefulWidget {
  const _QuickTimerSheet({
    required this.device,
    required this.initialTime,
    required this.defaultTurnOn,
    required this.onStartCountdown,
    required this.onCancelCountdown,
    required this.onSave,
    this.activeTimer,
  });

  final SmartDevice device;
  final TimeOfDay initialTime;
  final bool defaultTurnOn;
  final CountdownTimer? activeTimer;
  final void Function(Duration duration, bool turnOn) onStartCountdown;
  final VoidCallback onCancelCountdown;
  final String? Function(String title, TimeOfDay time, bool turnOn) onSave;

  @override
  State<_QuickTimerSheet> createState() => _QuickTimerSheetState();
}

class _QuickTimerSheetState extends State<_QuickTimerSheet> {
  static const _presets = [
    (label: '10 dtk (Demo)', duration: Duration(seconds: 10)),
    (label: '15 mnt', duration: Duration(minutes: 15)),
    (label: '30 mnt', duration: Duration(minutes: 30)),
    (label: '1 jam', duration: Duration(hours: 1)),
    (label: '2 jam', duration: Duration(hours: 2)),
  ];

  bool _isCountdownMode = true;
  Duration _selectedDuration = const Duration(seconds: 10);
  late TimeOfDay _time;
  late bool _turnOn;
  String? _error;

  @override
  void initState() {
    super.initState();
    _time = widget.initialTime;
    _turnOn = widget.defaultTurnOn;
  }

  @override
  Widget build(BuildContext context) {
    final isLock = widget.device.category == DeviceCategory.smartLock;
    final label =
        '${_time.hour.toString().padLeft(2, '0')}:${_time.minute.toString().padLeft(2, '0')}';

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Timer & Jadwal: ${widget.device.name}',
                style:
                    const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 14),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(
                    value: true,
                    icon: Icon(Icons.timer_outlined, size: 18),
                    label: Text('Hitung Mundur'),
                  ),
                  ButtonSegment(
                    value: false,
                    icon: Icon(Icons.alarm_outlined, size: 18),
                    label: Text('Jam Tetap'),
                  ),
                ],
                selected: {_isCountdownMode},
                onSelectionChanged: (values) => setState(() {
                  _isCountdownMode = values.first;
                  _error = null;
                }),
              ),
              const SizedBox(height: 16),
              if (_isCountdownMode) ...[
                const Text(
                  'Pilih Durasi',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _presets.map((preset) {
                    return ChoiceChip(
                      label: Text(preset.label),
                      selected: _selectedDuration == preset.duration,
                      onSelected: (_) => setState(
                        () => _selectedDuration = preset.duration,
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 10),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Aksi saat timer habis'),
                  subtitle: Text(
                    isLock
                        ? (_turnOn ? 'Kunci Pintu' : 'Buka Kunci')
                        : (_turnOn ? 'Nyalakan' : 'Matikan'),
                  ),
                  value: _turnOn,
                  onChanged: (v) => setState(() => _turnOn = v),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: () {
                    widget.onStartCountdown(_selectedDuration, _turnOn);
                    Navigator.of(context).pop();
                  },
                  icon: const Icon(Icons.play_arrow_rounded, size: 20),
                  label: const Text('Mulai Timer'),
                ),
                if (widget.activeTimer != null) ...[
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.danger,
                      side: BorderSide(
                        color: AppColors.danger.withValues(alpha: 0.4),
                      ),
                    ),
                    onPressed: () {
                      widget.onCancelCountdown();
                      Navigator.of(context).pop();
                    },
                    icon: const Icon(Icons.close, size: 18),
                    label: const Text('Batalkan Timer Aktif'),
                  ),
                ],
              ] else ...[
                OutlinedButton.icon(
                  onPressed: () async {
                    final picked = await showTimePicker(
                      context: context,
                      initialTime: _time,
                    );
                    if (picked != null) setState(() => _time = picked);
                  },
                  icon: const Icon(Icons.access_time),
                  label: Text('Jam Eksekusi: $label'),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Aksi saat waktu tiba'),
                  subtitle: Text(
                    isLock
                        ? (_turnOn ? 'Kunci Pintu' : 'Buka Kunci')
                        : (_turnOn ? 'Nyalakan' : 'Matikan'),
                  ),
                  value: _turnOn,
                  onChanged: (v) => setState(() => _turnOn = v),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 8),
                  StatusBanner(
                    icon: Icons.error_outline,
                    title: 'Periksa kembali',
                    message: _error!,
                    color: AppColors.danger,
                  ),
                ],
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () {
                    final verb = _turnOn
                        ? (isLock ? 'Kunci' : 'Nyalakan')
                        : (isLock ? 'Buka' : 'Matikan');
                    final err = widget.onSave(
                      '$verb ${widget.device.name}',
                      _time,
                      _turnOn,
                    );
                    if (err != null) {
                      setState(() => _error = err);
                    } else {
                      Navigator.of(context).pop();
                    }
                  },
                  child: const Text('Simpan Jadwal'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _EditDeviceSheet extends StatefulWidget {
  const _EditDeviceSheet({
    required this.device,
    required this.appState,
    required this.onDeleted,
  });

  final SmartDevice device;
  final JarvisAppState appState;
  final VoidCallback onDeleted;

  @override
  State<_EditDeviceSheet> createState() => _EditDeviceSheetState();
}

class _EditDeviceSheetState extends State<_EditDeviceSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _wattController;
  late String _selectedRoomId;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.device.name);
    _wattController = TextEditingController(
      text: widget.device.watt.toStringAsFixed(0),
    );
    _selectedRoomId = widget.device.roomId;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _wattController.dispose();
    super.dispose();
  }

  Future<void> _confirmDelete() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Perangkat?'),
        content: Text(
          '${widget.device.name} dan jadwal yang menargetkan perangkat ini akan dihapus.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      widget.appState.scheduleState.pruneDeletedDevice(widget.device.id);
      widget.appState.deviceState.deleteDevice(widget.device.id);
      if (mounted) {
        Navigator.of(context).pop();
        widget.onDeleted();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final rooms = widget.appState.homeProfileState.rooms;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          bottom: MediaQuery.viewInsetsOf(context).bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Edit Info Perangkat',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'Nama Perangkat'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _selectedRoomId,
                decoration: const InputDecoration(labelText: 'Ruangan'),
                items: rooms
                    .map(
                      (r) => DropdownMenuItem(value: r.id, child: Text(r.name)),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) setState(() => _selectedRoomId = value);
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _wattController,
                keyboardType: TextInputType.number,
                decoration:
                    const InputDecoration(labelText: 'Daya Nominal (Watt)'),
              ),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: () {
                  final parsedWatt =
                      double.tryParse(_wattController.text.trim()) ??
                          widget.device.watt;
                  widget.appState.deviceState.updateDeviceInfo(
                    deviceId: widget.device.id,
                    name: _nameController.text,
                    roomId: _selectedRoomId,
                    watt: parsedWatt,
                  );
                  Navigator.of(context).pop();
                },
                child: const Text('Simpan Perubahan'),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.danger,
                  side: BorderSide(
                    color: AppColors.danger.withValues(alpha: 0.4),
                  ),
                ),
                onPressed: _confirmDelete,
                icon: const Icon(Icons.delete_outline, size: 18),
                label: const Text('Hapus Perangkat'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
