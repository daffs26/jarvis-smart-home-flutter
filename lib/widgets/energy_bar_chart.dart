import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'common_widgets.dart';

/// Satu titik data pada grafik batang vertikal energi.
class EnergyBarPoint {
  const EnergyBarPoint({
    required this.label,
    required this.value,
    required this.tooltip,
  });

  final String label;
  final double value;
  final String tooltip;
}

/// Grafik batang vertikal interaktif dengan pil indikator biru di atas bar aktif.
/// 100% Flutter murni tanpa package chart eksternal.
class EnergyBarChart extends StatefulWidget {
  const EnergyBarChart({
    super.key,
    required this.points,
    this.height = 175,
  });

  final List<EnergyBarPoint> points;
  final double height;

  @override
  State<EnergyBarChart> createState() => _EnergyBarChartState();
}

class _EnergyBarChartState extends State<EnergyBarChart> {
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _pickHighestIndex();
  }

  @override
  void didUpdateWidget(covariant EnergyBarChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.points.length != widget.points.length ||
        _selectedIndex >= widget.points.length) {
      _pickHighestIndex();
    }
  }

  void _pickHighestIndex() {
    if (widget.points.isEmpty) {
      _selectedIndex = 0;
      return;
    }
    int best = 0;
    for (int i = 1; i < widget.points.length; i++) {
      if (widget.points[i].value > widget.points[best].value) {
        best = i;
      }
    }
    _selectedIndex = best;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final points = widget.points;

    if (points.isEmpty) {
      return const SoftSurfaceCard(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Center(child: Text('Belum ada data grafik.')),
        ),
      );
    }

    final maxVal = points.fold<double>(
      1,
      (prev, e) => e.value > prev ? e.value : prev,
    );
    final selectedIdx = _selectedIndex.clamp(0, points.length - 1);

    return SoftSurfaceCard(
      borderRadius: 24,
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
      child: Column(
        children: [
          SizedBox(
            height: widget.height + 36,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(points.length, (i) {
                final point = points[i];
                final isSelected = i == selectedIdx;
                final ratio = (point.value / maxVal).clamp(0.1, 1.0);
                final barColor = isSelected
                    ? scheme.primary
                    : (isDark
                        ? AppColors.surfaceElevatedDark
                        : AppColors.primarySoftLight);

                return Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => setState(() => _selectedIndex = i),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        if (isSelected)
                          Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: scheme.primary,
                              borderRadius: BorderRadius.circular(999),
                              boxShadow: AppShadows.primaryCard(context),
                            ),
                            child: Text(
                              point.tooltip,
                              maxLines: 1,
                              softWrap: false,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          )
                        else
                          const SizedBox(height: 28),
                        Expanded(
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: TweenAnimationBuilder<double>(
                              tween: Tween(begin: 0.1, end: ratio),
                              duration: const Duration(milliseconds: 280),
                              curve: Curves.easeOutCubic,
                              builder: (context, animatedRatio, _) {
                                return FractionallySizedBox(
                                  heightFactor: animatedRatio,
                                  child: Container(
                                    width: 24,
                                    decoration: BoxDecoration(
                                      color: barColor,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          point.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: isSelected
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: isSelected
                                ? scheme.onSurface
                                : scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}

/// Grafik bar horizontal ringan murni Flutter untuk distribusi 5 ruangan target.
class RoomEnergyBars extends StatelessWidget {
  const RoomEnergyBars({
    super.key,
    required this.wattByRoom,
    required this.safeWattLimit,
  });

  final Map<String, double> wattByRoom;
  final double safeWattLimit;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final entries = wattByRoom.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final maxWatt = entries.fold<double>(
      1,
      (prev, e) => e.value > prev ? e.value : prev,
    );

    return SoftSurfaceCard(
      borderRadius: 22,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (int i = 0; i < entries.length; i++) ...[
            Row(
              children: [
                Expanded(
                  child: Text(
                    entries[i].key,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Text(
                  FormatHelper.watt(entries[i].value),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: entries[i].value > safeWattLimit * 0.5
                        ? AppColors.warning
                        : (entries[i].value > 0
                            ? scheme.primary
                            : scheme.onSurfaceVariant),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: Container(
                height: 8,
                width: double.infinity,
                color: scheme.onSurface.withValues(alpha: 0.08),
                alignment: Alignment.centerLeft,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(
                    begin: 0,
                    end: (entries[i].value / maxWatt).clamp(0.0, 1.0),
                  ),
                  duration: const Duration(milliseconds: 280),
                  curve: Curves.easeOutCubic,
                  builder: (context, animatedValue, _) {
                    return FractionallySizedBox(
                      widthFactor: animatedValue,
                      child: Container(
                        decoration: BoxDecoration(
                          color: entries[i].value > safeWattLimit * 0.5
                              ? AppColors.warning
                              : scheme.primary,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            if (i < entries.length - 1) const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}
