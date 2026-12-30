import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Toggle switch kapsul sesuai referensi:
/// - Di atas kartu biru (aktif): trek putih transparan, kenop putih di kanan.
/// - Di atas kartu putih (nonaktif): trek biru lembut, kenop biru di kiri.
class SmartToggle extends StatelessWidget {
  const SmartToggle({
    super.key,
    required this.value,
    required this.onChanged,
    this.onSolidPrimary = false,
    this.semanticsLabel,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final bool onSolidPrimary;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final Color trackColor;
    final Color thumbColor;
    if (onSolidPrimary) {
      trackColor = Colors.white.withValues(alpha: value ? 0.30 : 0.18);
      thumbColor = Colors.white;
    } else if (value) {
      trackColor = scheme.primary.withValues(alpha: isDark ? 0.38 : 0.22);
      thumbColor = scheme.primary;
    } else {
      trackColor = isDark
          ? AppColors.surfaceElevatedDark
          : AppColors.surfaceMutedLight;
      thumbColor = scheme.primary;
    }

    return Semantics(
      toggled: value,
      label: semanticsLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onChanged(!value),
        child: SizedBox(
          width: 44,
          height: 28,
          child: Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              width: 38,
              height: 20,
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: trackColor,
                borderRadius: BorderRadius.circular(999),
              ),
              child: AnimatedAlign(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOutCubic,
                alignment: value ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    color: thumbColor,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
