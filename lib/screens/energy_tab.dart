import 'package:flutter/material.dart';

import '../models/smart_home_models.dart';
import '../state/device_state.dart';
import '../state/jarvis_app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/energy_bar_chart.dart';
import 'connected_devices_screen.dart';

enum _EnergyPeriod {
  today('Hari Ini'),
  week('Minggu'),
  month('Bulan');

  const _EnergyPeriod(this.label);
  final String label;
}

/// Tab 3: Penggunaan Listrik & Log Aktivitas Otomatis.
/// Mengikuti gaya referensi: tab periode bergaris bawah biru, grafik batang
/// vertikal berpil tooltip, dua kartu metrik (biru solid & putih), serta CTA bawah.
class EnergyTab extends StatefulWidget {
  const EnergyTab({super.key, required this.appState});

  final JarvisAppState appState;

  @override
  State<EnergyTab> createState() => _EnergyTabState();
}

class _EnergyTabState extends State<EnergyTab> {
  _EnergyPeriod _period = _EnergyPeriod.month;

  List<EnergyBarPoint> _buildChartPoints(DeviceState deviceState) {
    final dailyKwh = deviceState.estimatedDailyKwh.clamp(0.4, 999.0);
    return switch (_period) {
      _EnergyPeriod.today => [
          EnergyBarPoint(
            label: '06',
            value: dailyKwh * 0.14,
            tooltip: '${(dailyKwh * 0.14).toStringAsFixed(1)} kWh',
          ),
          EnergyBarPoint(
            label: '09',
            value: dailyKwh * 0.12,
            tooltip: '${(dailyKwh * 0.12).toStringAsFixed(1)} kWh',
          ),
          EnergyBarPoint(
            label: '12',
            value: dailyKwh * 0.18,
            tooltip: '${(dailyKwh * 0.18).toStringAsFixed(1)} kWh',
          ),
          EnergyBarPoint(
            label: '15',
            value: dailyKwh * 0.16,
            tooltip: '${(dailyKwh * 0.16).toStringAsFixed(1)} kWh',
          ),
          EnergyBarPoint(
            label: '18',
            value: dailyKwh * 0.24,
            tooltip: '${(dailyKwh * 0.24).toStringAsFixed(1)} kWh',
          ),
          EnergyBarPoint(
            label: '21',
            value: dailyKwh * 0.29,
            tooltip: '${(dailyKwh * 0.29).toStringAsFixed(1)} kWh',
          ),
          EnergyBarPoint(
            label: '24',
            value: dailyKwh * 0.10,
            tooltip: '${(dailyKwh * 0.10).toStringAsFixed(1)} kWh',
          ),
        ],
      _EnergyPeriod.week => [
          ('Sen', 0.92),
          ('Sel', 0.85),
          ('Rab', 1.04),
          ('Kam', 0.88),
          ('Jum', 1.12),
          ('Sab', 1.24),
          ('Min', 1.08),
        ].map((item) {
          final kwh = dailyKwh * item.$2;
          return EnergyBarPoint(
            label: item.$1,
            value: kwh,
            tooltip: '${kwh.toStringAsFixed(1)} kWh',
          );
        }).toList(),
      _EnergyPeriod.month => [
          ('Jan', 0.82),
          ('Feb', 1.14),
          ('Mar', 0.94),
          ('Apr', 0.72),
          ('Mei', 1.02),
          ('Jun', 0.86),
          ('Jul', 0.96),
        ].map((item) {
          final kwh = dailyKwh * 30 * item.$2;
          return EnergyBarPoint(
            label: item.$1,
            value: kwh,
            tooltip: '${kwh.round()} kWh',
          );
        }).toList(),
    };
  }

  @override
  Widget build(BuildContext context) {
    final deviceState = widget.appState.deviceState;
    final homeState = widget.appState.homeProfileState;
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Penggunaan Listrik'),
      ),
      body: ListenableBuilder(
        listenable: Listenable.merge([deviceState, homeState]),
        builder: (context, _) {
          final plnVa = homeState.homeProfile?.plnCapacityVa ?? 1300;
          final safeLimit = homeState.homeProfile?.safeWattLimit ?? 1040;
          final alert = deviceState.powerAlertLevel(plnVa);
          final statusColor = switch (alert) {
            PowerAlertLevel.safe => AppColors.success,
            PowerAlertLevel.warning => AppColors.warning,
            PowerAlertLevel.overload => AppColors.danger,
          };
          final ratio = (deviceState.totalCurrentWatt / plnVa).clamp(0.0, 1.0);

          final (periodKwh, periodCost, periodLabel) = switch (_period) {
            _EnergyPeriod.today => (
                deviceState.estimatedDailyKwh,
                deviceState.estimatedMonthlyCost() / 30,
                'Hari Ini',
              ),
            _EnergyPeriod.week => (
                deviceState.estimatedDailyKwh * 7,
                deviceState.estimatedMonthlyCost() / 4,
                'Mingguan',
              ),
            _EnergyPeriod.month => (
                deviceState.estimatedDailyKwh * 30,
                deviceState.estimatedMonthlyCost(),
                'Bulanan',
              ),
          };

          final topConsumers = deviceState.topConsumers;
          final logs = deviceState.filteredLogs;

          return SingleChildScrollView(
            child: ResponsiveContainer(
              maxWidth: 820,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Tab periode bergaris bawah biru (Image 3).
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.surfaceDark
                          : AppColors.surfaceMutedLight,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: _EnergyPeriod.values.map((period) {
                        final selected = _period == period;
                        return Expanded(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () => setState(() => _period = period),
                            child: Column(
                              children: [
                                Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 12),
                                  child: Text(
                                    period.label,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: selected
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                      color: selected
                                          ? scheme.primary
                                          : scheme.onSurface,
                                    ),
                                  ),
                                ),
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 180),
                                  height: 3,
                                  width: selected ? 44 : 0,
                                  decoration: BoxDecoration(
                                    color: scheme.primary,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Grafik batang vertikal interaktif.
                  EnergyBarChart(points: _buildChartPoints(deviceState)),
                  const SizedBox(height: 16),

                  // Dua kartu metrik berdampingan (biru solid & putih bersih, Image 3).
                  Row(
                    children: [
                      Expanded(
                        child: MetricCard(
                          label: 'Biaya Listrik\n($periodLabel)',
                          value: FormatHelper.rupiah(periodCost),
                          helper: 'Beban ${(ratio * 100).round()}% dari $plnVa VA',
                          icon: Icons.payments_outlined,
                          isPrimary: true,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: MetricCard(
                          label: 'Pemakaian\n($periodLabel)',
                          value: '${periodKwh.toStringAsFixed(periodKwh >= 10 ? 0 : 1)} kWh',
                          helper: 'Aktif ${FormatHelper.watt(deviceState.totalCurrentWatt)}',
                          icon: Icons.electric_meter_outlined,
                          accentColor: statusColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Kartu CTA "Lihat Semua Perangkat" (Image 3).
                  SoftSurfaceCard(
                    borderRadius: 24,
                    padding: const EdgeInsets.all(14),
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(double.infinity, 52),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        textStyle: const TextStyle(
                          fontFamily: 'DMSans',
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => ConnectedDevicesScreen(
                              appState: widget.appState,
                            ),
                          ),
                        );
                      },
                      child: const Text('Lihat Semua Perangkat'),
                    ),
                  ),
                  const SizedBox(height: 22),

                  // Progress beban PLN aktual.
                  SoftSurfaceCard(
                    borderRadius: 22,
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Kapasitas Beban PLN Saat Ini',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Text(
                              '${(ratio * 100).round()}% / $plnVa VA',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: statusColor,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: ratio,
                            minHeight: 10,
                            color: statusColor,
                            backgroundColor:
                                scheme.onSurface.withValues(alpha: 0.08),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Batas aman (80%): ${FormatHelper.watt(safeLimit)} · Tarif simulasi R1 PLN',
                          style: TextStyle(
                            fontSize: 12,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  const SectionHeader(
                    title: 'Distribusi Daya per Ruangan',
                    subtitle: '5 ruangan target J.A.R.V.I.S',
                  ),
                  const SizedBox(height: 10),
                  RoomEnergyBars(
                    wattByRoom: deviceState.wattByRoom(homeState.rooms),
                    safeWattLimit: safeLimit,
                  ),
                  const SizedBox(height: 20),

                  const SectionHeader(
                    title: 'Perangkat Paling Boros Saat Ini',
                    subtitle: 'Diurutkan dari daya aktual tertinggi',
                  ),
                  const SizedBox(height: 10),
                  SoftSurfaceCard(
                    borderRadius: 22,
                    padding: EdgeInsets.zero,
                    child: topConsumers.isEmpty
                        ? const Padding(
                            padding: EdgeInsets.all(20),
                            child: Text(
                              'Semua perangkat sedang mati atau tidak mengonsumsi daya.',
                              textAlign: TextAlign.center,
                            ),
                          )
                        : Column(
                            children: [
                              for (int i = 0; i < topConsumers.length; i++) ...[
                                ListTile(
                                  leading: IconSquareTile(
                                    icon: topConsumers[i].category.icon,
                                    size: 40,
                                  ),
                                  title: Text(
                                    topConsumers[i].name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  subtitle: Text(
                                    homeState
                                        .roomNameById(topConsumers[i].roomId),
                                  ),
                                  trailing: Text(
                                    FormatHelper.watt(
                                      topConsumers[i].currentWatt,
                                    ),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                if (i < topConsumers.length - 1)
                                  const Divider(),
                              ],
                            ],
                          ),
                  ),
                  const SizedBox(height: 22),

                  SectionHeader(
                    title: 'Log Aktivitas Otomatis',
                    subtitle: 'Mencatat aksi manual, scene, jadwal, dan sistem',
                    trailing: TextButton(
                      onPressed: deviceState.logs.isEmpty
                          ? null
                          : deviceState.clearLogs,
                      child: const Text('Bersihkan'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: FilterChip(
                            label: const Text('Semua'),
                            selected: deviceState.logFilter == null,
                            onSelected: (_) => deviceState.setLogFilter(null),
                          ),
                        ),
                        ...TriggerSource.values.map((source) {
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: FilterChip(
                              label: Text(source.label),
                              selected: deviceState.logFilter == source,
                              onSelected: (_) =>
                                  deviceState.setLogFilter(source),
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  SoftSurfaceCard(
                    borderRadius: 22,
                    padding: EdgeInsets.zero,
                    child: logs.isEmpty
                        ? const Padding(
                            padding: EdgeInsets.all(20),
                            child: Text(
                              'Belum ada aktivitas pada filter ini.',
                              textAlign: TextAlign.center,
                            ),
                          )
                        : Column(
                            children: [
                              for (int i = 0; i < logs.length; i++) ...[
                                ListTile(
                                  dense: true,
                                  leading: IconSquareTile(
                                    icon: _sourceIcon(logs[i].triggerSource),
                                    size: 34,
                                  ),
                                  title: Text(logs[i].actionSummary),
                                  subtitle: Text(
                                    '${logs[i].triggerSource.label} · ${FormatHelper.timeWithSeconds(logs[i].timestamp)}',
                                  ),
                                ),
                                if (i < logs.length - 1) const Divider(),
                              ],
                            ],
                          ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  IconData _sourceIcon(TriggerSource source) {
    return switch (source) {
      TriggerSource.manual => Icons.touch_app_outlined,
      TriggerSource.scene => Icons.layers_outlined,
      TriggerSource.schedule => Icons.schedule_outlined,
      TriggerSource.system => Icons.info_outline,
    };
  }
}
