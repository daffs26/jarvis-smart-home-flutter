import 'package:flutter/material.dart';

import '../models/smart_home_models.dart';
import '../screens/onboarding_screen.dart';
import '../state/device_state.dart';
import '../state/jarvis_app_state.dart';
import '../theme/app_theme.dart';

enum _NotifPeriod {
  today('Hari Ini'),
  thisWeek('Minggu Ini'),
  earlier('Sebelumnya');

  const _NotifPeriod(this.label);
  final String label;
}

class _NotifItem {
  const _NotifItem({
    required this.icon,
    required this.dotColor,
    required this.title,
    required this.timeLabel,
    required this.bodySpans,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final Color dotColor;
  final String title;
  final String timeLabel;
  final List<InlineSpan> bodySpans;
  final String? actionLabel;
  final VoidCallback? onAction;
}

/// Bottom sheet notifikasi bergaya feed bersih dengan 3 tab periode:
/// Hari Ini, Minggu Ini, dan Sebelumnya.
class NotificationsSheet extends StatefulWidget {
  const NotificationsSheet({super.key, required this.appState});

  final JarvisAppState appState;

  static Future<void> show(BuildContext context, JarvisAppState appState) {
    final scheme = Theme.of(context).colorScheme;
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: scheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => NotificationsSheet(appState: appState),
    );
  }

  @override
  State<NotificationsSheet> createState() => _NotificationsSheetState();
}

class _NotificationsSheetState extends State<NotificationsSheet> {
  _NotifPeriod _period = _NotifPeriod.today;

  String _relativeTime(DateTime timestamp) {
    final diff = DateTime.now().difference(timestamp);
    if (diff.inSeconds < 60) return 'Baru saja';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m lalu';
    if (diff.inHours < 24) return '${diff.inHours}j lalu';
    if (diff.inDays < 7) return '${diff.inDays}h lalu';
    return FormatHelper.shortDate(timestamp);
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  InlineSpan _bold(String text, Color color) => TextSpan(
        text: text,
        style: TextStyle(fontWeight: FontWeight.w700, color: color),
      );

  List<_NotifItem> _buildItems(BuildContext context) {
    final homeState = widget.appState.homeProfileState;
    final deviceState = widget.appState.deviceState;
    final scheduleState = widget.appState.scheduleState;
    final scheme = Theme.of(context).colorScheme;
    final now = DateTime.now();

    final plnVa = homeState.homeProfile?.plnCapacityVa ?? 1300;
    final safeLimit = homeState.homeProfile?.safeWattLimit ?? 1040;
    final alertLevel = deviceState.powerAlertLevel(plnVa);
    final weakRooms = homeState.weakSignalRooms;
    final activeCount = deviceState.activeDeviceCount;
    final totalDevices = deviceState.devices.length;
    final totalWatt = FormatHelper.watt(deviceState.totalCurrentWatt);

    final items = <_NotifItem>[];

    if (_period == _NotifPeriod.today) {
      // Status daya PLN saat ini.
      if (alertLevel == PowerAlertLevel.overload) {
        items.add(
          _NotifItem(
            icon: Icons.bolt_outlined,
            dotColor: AppColors.danger,
            title: 'Overload Daya PLN',
            timeLabel: 'Sekarang',
            bodySpans: [
              const TextSpan(text: 'Total beban aktif mencapai '),
              _bold(totalWatt, scheme.onSurface),
              const TextSpan(text: ' dan melewati kapasitas '),
              _bold('$plnVa VA', scheme.onSurface),
              const TextSpan(text: '. Matikan sebagian alat.'),
            ],
          ),
        );
      } else if (alertLevel == PowerAlertLevel.warning) {
        items.add(
          _NotifItem(
            icon: Icons.bolt_outlined,
            dotColor: AppColors.warning,
            title: 'Beban Mendekati Batas Aman',
            timeLabel: 'Sekarang',
            bodySpans: [
              const TextSpan(text: 'Pemakaian '),
              _bold(totalWatt, scheme.onSurface),
              const TextSpan(text: ' melewati '),
              _bold('80%', scheme.onSurface),
              TextSpan(text: ' dari daya $plnVa VA. Pertimbangkan mode Away.'),
            ],
          ),
        );
      } else {
        items.add(
          _NotifItem(
            icon: Icons.bolt_outlined,
            dotColor: scheme.primary,
            title: 'Status Daya Stabil',
            timeLabel: 'Sekarang',
            bodySpans: [
              _bold('$activeCount/$totalDevices', scheme.onSurface),
              const TextSpan(text: ' alat aktif dengan beban '),
              _bold(totalWatt, scheme.onSurface),
              TextSpan(
                text: ' (batas aman ${FormatHelper.watt(safeLimit)}).',
              ),
            ],
          ),
        );
      }

      // Peringatan sinyal Wi-Fi lemah di ruangan target.
      if (weakRooms.isNotEmpty) {
        items.add(
          _NotifItem(
            icon: Icons.wifi_off_outlined,
            dotColor: AppColors.warning,
            title: 'Sinyal Wi-Fi Lemah',
            timeLabel: 'Aktif',
            bodySpans: [
              const TextSpan(text: 'Jangkauan belum stabil di '),
              _bold(
                weakRooms.map((r) => r.name).join(', '),
                scheme.onSurface,
              ),
              const TextSpan(text: '. Tambahkan repeater bila diperlukan.'),
            ],
            actionLabel: 'Perbarui Kompatibilitas',
            onAction: () {
              Navigator.of(context).pop();
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => OnboardingScreen(
                    homeProfileState: homeState,
                    isRecheck: true,
                  ),
                ),
              );
            },
          ),
        );
      }

      // Log aktivitas hari ini.
      final todayLogs =
          deviceState.logs.where((l) => _isSameDay(l.timestamp, now));
      for (final log in todayLogs) {
        items.add(
          _NotifItem(
            icon: _logIcon(log.triggerSource),
            dotColor: _logDotColor(log.triggerSource, scheme.primary),
            title: _logTitle(log.triggerSource),
            timeLabel: _relativeTime(log.timestamp),
            bodySpans: [TextSpan(text: log.actionSummary)],
          ),
        );
      }
    } else if (_period == _NotifPeriod.thisWeek) {
      final weekKwh = (deviceState.estimatedDailyKwh * 7).toStringAsFixed(1);
      items.add(
        _NotifItem(
          icon: Icons.show_chart_rounded,
          dotColor: scheme.primary,
          title: 'Ringkasan Energi Mingguan',
          timeLabel: 'Minggu ini',
          bodySpans: [
            const TextSpan(text: 'Estimasi pemakaian rumah '),
            _bold('$weekKwh kWh', scheme.onSurface),
            TextSpan(
              text: ' pada profil daya PLN $plnVa VA.',
            ),
          ],
        ),
      );
      items.add(
        _NotifItem(
          icon: Icons.schedule_outlined,
          dotColor: scheme.primary,
          title: 'Jadwal Otomatis Terpasang',
          timeLabel: 'Aktif',
          bodySpans: [
            const TextSpan(text: 'Terdapat '),
            _bold('${scheduleState.enabledCount}', scheme.onSurface),
            TextSpan(
              text:
                  ' dari ${scheduleState.schedules.length} jadwal yang aktif berjalan otomatis.',
            ),
          ],
        ),
      );

      final weekLogs = deviceState.logs.where((l) {
        final days = now.difference(l.timestamp).inDays;
        return !_isSameDay(l.timestamp, now) && days < 7;
      });
      for (final log in weekLogs) {
        items.add(
          _NotifItem(
            icon: _logIcon(log.triggerSource),
            dotColor: _logDotColor(log.triggerSource, scheme.primary),
            title: _logTitle(log.triggerSource),
            timeLabel: _relativeTime(log.timestamp),
            bodySpans: [TextSpan(text: log.actionSummary)],
          ),
        );
      }
    } else {
      final olderLogs =
          deviceState.logs.where((l) => now.difference(l.timestamp).inDays >= 7);
      for (final log in olderLogs) {
        items.add(
          _NotifItem(
            icon: _logIcon(log.triggerSource),
            dotColor: _logDotColor(log.triggerSource, scheme.primary),
            title: _logTitle(log.triggerSource),
            timeLabel: _relativeTime(log.timestamp),
            bodySpans: [TextSpan(text: log.actionSummary)],
          ),
        );
      }

      final check = homeState.compatibility;
      if (check != null && items.isEmpty) {
        items.add(
          _NotifItem(
            icon: Icons.build_outlined,
            dotColor: scheme.primary,
            title: 'Evaluasi Awal Rumah',
            timeLabel: FormatHelper.shortDate(check.checkedAt),
            bodySpans: [
              const TextSpan(text: 'Status rumah tercatat '),
              _bold(check.resultStatus.label, scheme.onSurface),
              TextSpan(
                text:
                    ' dengan Wi-Fi 2.4 GHz ${check.hasWifi24Ghz ? "aktif" : "tidak aktif"}.',
              ),
            ],
          ),
        );
      }
    }

    return items;
  }

  IconData _logIcon(TriggerSource source) {
    return switch (source) {
      TriggerSource.manual => Icons.lightbulb_outline_rounded,
      TriggerSource.scene => Icons.layers_outlined,
      TriggerSource.schedule => Icons.schedule_outlined,
      TriggerSource.system => Icons.build_outlined,
    };
  }

  Color _logDotColor(TriggerSource source, Color primary) {
    return switch (source) {
      TriggerSource.schedule => AppColors.success,
      TriggerSource.system => primary,
      _ => primary,
    };
  }

  String _logTitle(TriggerSource source) {
    return switch (source) {
      TriggerSource.manual => 'Kontrol Perangkat',
      TriggerSource.scene => 'Quick Scene Diaktifkan',
      TriggerSource.schedule => 'Jadwal Otomatis',
      TriggerSource.system => 'Pembaruan Sistem',
    };
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tabTrackBg =
        isDark ? AppColors.surfaceElevatedDark : AppColors.bgLight;
    final activePillBg = isDark ? AppColors.surfaceDark : Colors.white;

    return ListenableBuilder(
      listenable: Listenable.merge([
        widget.appState.homeProfileState,
        widget.appState.deviceState,
        widget.appState.scheduleState,
      ]),
      builder: (context, _) {
        final items = _buildItems(context);

        return ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.78,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Segmented Tab Bar (Hari Ini | Minggu Ini | Sebelumnya).
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: tabTrackBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: _NotifPeriod.values.map((period) {
                      final isSelected = _period == period;
                      return Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => setState(() => _period = period),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            curve: Curves.easeOutCubic,
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? activePillBg
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(9),
                              boxShadow: isSelected && !isDark
                                  ? const [
                                      BoxShadow(
                                        color: Color(0x1024324B),
                                        blurRadius: 8,
                                        offset: Offset(0, 2),
                                      ),
                                    ]
                                  : null,
                            ),
                            child: Text(
                              period.label,
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: isSelected
                                    ? scheme.onSurface
                                    : scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 10),
                // Ringkasan mode koneksi & status izin notifikasi dari tab Profil.
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: widget.appState.homeProfileState
                                .remoteAccessEnabled
                            ? scheme.primary.withValues(alpha: 0.12)
                            : tabTrackBg,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            widget.appState.homeProfileState
                                    .remoteAccessEnabled
                                ? Icons.cloud_done_outlined
                                : Icons.wifi_rounded,
                            size: 13,
                            color: widget.appState.homeProfileState
                                    .remoteAccessEnabled
                                ? scheme.primary
                                : scheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            'Koneksi: ${widget.appState.homeProfileState.connectionModeLabel}',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: widget.appState.homeProfileState
                                      .remoteAccessEnabled
                                  ? scheme.primary
                                  : scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!widget.appState.homeProfileState
                        .notificationsEnabled) ...[
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Notifikasi dimatikan',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.warning,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 6),

                // Daftar notifikasi bersih dengan ikon bulat & divider tipis.
                Flexible(
                  child: items.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.symmetric(vertical: 36),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.notifications_none_rounded,
                                size: 32,
                                color: scheme.onSurfaceVariant,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Belum ada notifikasi di periode ini.',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        )
                      : ListView.separated(
                          shrinkWrap: true,
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          itemCount: items.length,
                          separatorBuilder: (_, _) => Divider(
                            color: scheme.outline.withValues(alpha: 0.7),
                            height: 1,
                          ),
                          itemBuilder: (context, index) =>
                              _NotificationTile(item: items[index]),
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.item});

  final _NotifItem item;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: scheme.surface,
              shape: BoxShape.circle,
              border: Border.all(
                color: scheme.outline.withValues(alpha: 0.85),
              ),
            ),
            child: Icon(
              item.icon,
              size: 20,
              color: scheme.onSurface,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: item.dotColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: scheme.onSurface,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      item.timeLabel,
                      style: TextStyle(
                        fontSize: 12,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Text.rich(
                  TextSpan(
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.45,
                      color: scheme.onSurfaceVariant,
                    ),
                    children: item.bodySpans,
                  ),
                ),
                if (item.actionLabel != null && item.onAction != null) ...[
                  const SizedBox(height: 6),
                  GestureDetector(
                    onTap: item.onAction,
                    child: Text(
                      item.actionLabel!,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: scheme.primary,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
