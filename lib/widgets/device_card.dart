import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/smart_home_models.dart';
import '../theme/app_theme.dart';
import 'common_widgets.dart';
import 'smart_switch.dart';

/// Kartu perangkat pada Beranda bergaya referensi 1:1:
/// Kotak sudut membulat lembut, ikon outline di kiri atas, toggle kapsul
/// di kanan atas, dan dua baris teks (nama + info ringkas) di kiri bawah.
class DeviceCard extends StatelessWidget {
  const DeviceCard({
    super.key,
    required this.device,
    required this.roomName,
    required this.wifiOk,
    required this.onToggle,
    required this.onTap,
  });

  final SmartDevice device;
  final String roomName;
  final bool wifiOk;
  final VoidCallback onToggle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isLock = device.category == DeviceCategory.smartLock;
    final isActive = isLock ? device.isLocked : device.isOn;

    final titleColor = isActive ? Colors.white : scheme.onSurface;
    final subtitleColor = isActive
        ? Colors.white.withValues(alpha: 0.78)
        : scheme.onSurfaceVariant;
    final iconColor = isActive ? Colors.white : scheme.onSurface;
    final subtitleText = isActive
        ? '${device.statusLabel} · ${FormatHelper.watt(device.currentWatt)}'
        : '$roomName · ${FormatHelper.watt(device.watt)}';

    return SoftSurfaceCard(
      isPrimary: isActive,
      borderRadius: 24,
      padding: const EdgeInsets.all(18),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (device.category == DeviceCategory.lamp)
                _BulbRaysIcon(size: 36, color: iconColor)
              else
                Icon(
                  isLock
                      ? (device.isLocked
                          ? Icons.lock_outline_rounded
                          : Icons.lock_open_rounded)
                      : device.category.icon,
                  color: iconColor,
                  size: 34,
                ),
              const Spacer(),
              SmartToggle(
                value: isActive,
                onSolidPrimary: isActive,
                semanticsLabel: 'Ubah status ${device.name}',
                onChanged: (_) => onToggle(),
              ),
            ],
          ),
          const Spacer(),
          Row(
            children: [
              Expanded(
                child: Text(
                  device.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                    color: titleColor,
                  ),
                ),
              ),
              if (!wifiOk)
                Padding(
                  padding: const EdgeInsets.only(left: 4),
                  child: Tooltip(
                    message: 'Sinyal Wi-Fi ruangan ini lemah',
                    child: Icon(
                      Icons.wifi_off,
                      size: 13,
                      color: isActive ? Colors.white : AppColors.warning,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            subtitleText,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w400,
              color: subtitleColor,
            ),
          ),
        ],
      ),
    );
  }
}

/// Ikon bola lampu tipis dengan garis sinar kecil sesuai kartu aktif referensi.
class _BulbRaysIcon extends StatelessWidget {
  const _BulbRaysIcon({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _BulbRaysPainter(color),
    );
  }
}

class _BulbRaysPainter extends CustomPainter {
  _BulbRaysPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.65
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final cx = size.width * 0.5;
    final cy = size.height * 0.44;
    final r = size.width * 0.24;

    // Garis sinar di sekitar lampu.
    const rayAngles = [-2.55, -2.05, -1.57, -1.09, -0.59];
    for (final angle in rayAngles) {
      final inner = Offset(
        cx + (r + size.width * 0.08) * math.cos(angle),
        cy + (r + size.width * 0.08) * math.sin(angle),
      );
      final outer = Offset(
        cx + (r + size.width * 0.16) * math.cos(angle),
        cy + (r + size.width * 0.16) * math.sin(angle),
      );
      canvas.drawLine(inner, outer, stroke);
    }

    // Kaca bohlam.
    final bulbPath = Path()
      ..moveTo(cx - r * 0.52, cy + r * 0.92)
      ..cubicTo(
        cx - r * 0.55,
        cy + r * 0.55,
        cx - r * 1.1,
        cy + r * 0.35,
        cx - r,
        cy - r * 0.1,
      )
      ..arcToPoint(
        Offset(cx + r, cy - r * 0.1),
        radius: Radius.circular(r),
        clockwise: true,
      )
      ..cubicTo(
        cx + r * 1.1,
        cy + r * 0.35,
        cx + r * 0.55,
        cy + r * 0.55,
        cx + r * 0.52,
        cy + r * 0.92,
      )
      ..close();
    canvas.drawPath(bulbPath, stroke);

    // Ulir dasar lampu.
    final baseY1 = cy + r * 1.16;
    final baseY2 = cy + r * 1.4;
    canvas.drawLine(
      Offset(cx - r * 0.42, baseY1),
      Offset(cx + r * 0.42, baseY1),
      stroke,
    );
    canvas.drawLine(
      Offset(cx - r * 0.28, baseY2),
      Offset(cx + r * 0.28, baseY2),
      stroke,
    );
  }

  @override
  bool shouldRepaint(covariant _BulbRaysPainter oldDelegate) =>
      oldDelegate.color != color;
}
