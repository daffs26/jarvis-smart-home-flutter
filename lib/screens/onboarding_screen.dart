import 'package:flutter/material.dart';

import '../data/default_seed.dart';
import '../models/smart_home_models.dart';
import '../state/home_profile_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

/// Wizard 3 langkah untuk registrasi profil rumah & cek kompatibilitas:
/// 1) Profil rumah & daya listrik PLN (standar minimal 1300 VA)
/// 2) Wi-Fi 2.4 GHz, sinyal di 5 ruangan target, & kesiapan Smart Switch
/// 3) Pilihan elektronik terintegrasi & hasil evaluasi kelayakan otomatis
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    super.key,
    required this.homeProfileState,
    this.isRecheck = false,
  });

  final HomeProfileState homeProfileState;
  final bool isRecheck;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  int _step = 0;

  late final TextEditingController _homeNameController;
  late ResidenceType _residenceType;
  late int _plnCapacityVa;
  late bool _hasWifi24Ghz;
  late SmartSwitchStatus _smartSwitchStatus;
  late Map<String, bool> _wifiByRoomId;
  final Set<String> _selectedCatalogIds = {
    'cat-lamp',
    'cat-ac',
    'cat-fan',
    'cat-lock',
  };

  @override
  void initState() {
    super.initState();
    final existingHome = widget.homeProfileState.homeProfile;
    final existingCheck = widget.homeProfileState.compatibility;
    _homeNameController = TextEditingController(
      text: existingHome?.homeName ?? 'Rumah Utama',
    );
    _residenceType = existingHome?.residenceType ?? ResidenceType.rumah;
    _plnCapacityVa = existingHome?.plnCapacityVa ?? 1300;
    _hasWifi24Ghz = existingCheck?.hasWifi24Ghz ?? true;
    _smartSwitchStatus =
        existingCheck?.smartSwitchStatus ?? SmartSwitchStatus.neutral;
    _wifiByRoomId = {
      for (final room in widget.homeProfileState.rooms)
        room.id: room.wifiSignalOk,
    };
  }

  @override
  void dispose() {
    _homeNameController.dispose();
    super.dispose();
  }

  CompatibilityCheck _previewCompatibility() {
    final previewRooms = widget.homeProfileState.rooms
        .map((r) => r.copyWith(wifiSignalOk: _wifiByRoomId[r.id] ?? false))
        .toList(growable: false);
    return HomeProfileState.evaluateCompatibility(
      plnCapacityVa: _plnCapacityVa,
      hasWifi24Ghz: _hasWifi24Ghz,
      smartSwitchStatus: _smartSwitchStatus,
      rooms: previewRooms,
    );
  }

  void _finish() {
    widget.homeProfileState.saveOnboarding(
      homeName: _homeNameController.text,
      residenceType: _residenceType,
      plnCapacityVa: _plnCapacityVa,
      hasWifi24Ghz: _hasWifi24Ghz,
      smartSwitchStatus: _smartSwitchStatus,
      wifiSignalByRoomId: _wifiByRoomId,
    );
    if (widget.isRecheck && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final progress = (_step + 1) / 3;
    final preview = _previewCompatibility();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.isRecheck
              ? 'Cek Ulang Kompatibilitas'
              : 'Setup Rumah J.A.R.V.I.S',
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Text(
                'Langkah ${_step + 1} dari 3',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            LinearProgressIndicator(value: progress, minHeight: 3),
            Expanded(
              child: SingleChildScrollView(
                child: ResponsiveContainer(
                  maxWidth: 720,
                  padding: const EdgeInsets.all(20),
                  child: switch (_step) {
                    0 => _buildStepOne(context),
                    1 => _buildStepTwo(context),
                    _ => _buildStepThree(context, preview),
                  },
                ),
              ),
            ),
            Container(
              decoration: BoxDecoration(
                color: scheme.surface,
                border: Border(top: BorderSide(color: scheme.outline)),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: Row(
                    children: [
                      if (_step > 0)
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => setState(() => _step--),
                            child: const Text('Kembali'),
                          ),
                        ),
                      if (_step > 0) const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: FilledButton(
                          onPressed: () {
                            if (_step < 2) {
                              setState(() => _step++);
                            } else {
                              _finish();
                            }
                          },
                          child: Text(
                            _step < 2
                                ? 'Lanjut'
                                : (preview.resultStatus ==
                                        CompatibilityStatus.incompatible
                                    ? 'Masuk Mode Simulasi'
                                    : 'Simpan & Masuk Dashboard'),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepOne(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final safeLimit = (_plnCapacityVa * 0.8).round();
    final isPlnOk = _plnCapacityVa >= 1300;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionHeader(
              title: 'Profil Rumah & Daya Listrik PLN',
              subtitle:
                  'Standar minimal smart home J.A.R.V.I.S adalah 1300 VA.',
            ),
            const SizedBox(height: 18),
            TextField(
              controller: _homeNameController,
              decoration: const InputDecoration(
                labelText: 'Nama Rumah',
                hintText: 'Contoh: Rumah Meruya',
                prefixIcon: Icon(Icons.home_outlined),
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Tipe Hunian',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: ResidenceType.values.map((type) {
                return ChoiceChip(
                  label: Text(type.label),
                  selected: _residenceType == type,
                  onSelected: (_) => setState(() => _residenceType = type),
                );
              }).toList(),
            ),
            const SizedBox(height: 18),
            const Text(
              'Kapasitas Listrik PLN',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: DefaultSeed.plnOptionsVa.map((va) {
                final label = va == 3500 ? '3500+ VA' : '$va VA';
                return ChoiceChip(
                  label: Text(label),
                  selected: _plnCapacityVa == va,
                  onSelected: (_) => setState(() => _plnCapacityVa = va),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            StatusBanner(
              icon: isPlnOk
                  ? Icons.bolt_outlined
                  : Icons.warning_amber_rounded,
              title: isPlnOk
                  ? 'Batas aman daya: $safeLimit Watt'
                  : 'Di bawah standar minimum (1300 VA)',
              message: isPlnOk
                  ? 'Perhitungan peringatan overload di Beranda otomatis menggunakan 80% dari kapasitas $_plnCapacityVa VA.'
                  : 'Kapasitas 900 VA rentan trip saat perangkat besar seperti AC dan kipas aktif bersamaan.',
              color: isPlnOk ? scheme.primary : AppColors.danger,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepTwo(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final rooms = widget.homeProfileState.rooms;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionHeader(
              title: 'Jaringan Wi-Fi & Kesiapan Smart Switch',
              subtitle:
                  'Pilih ruangan target yang sudah terjangkau sinyal Wi-Fi 2.4 GHz.',
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Jaringan Wi-Fi 2.4 GHz tersedia',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                'Wajib aktif agar perangkat smart home dapat terhubung ke router.',
                style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
              ),
              value: _hasWifi24Ghz,
              onChanged: (value) => setState(() => _hasWifi24Ghz = value),
            ),
            const Divider(height: 24),
            const Text(
              'Jangkauan Sinyal di 5 Ruangan Target',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 4),
            Text(
              'Tidak harus seluruh rumah terjangkau. Centang ruangan yang sudah mendapat sinyal.',
              style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 8),
            for (final room in rooms)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: _wifiByRoomId[room.id] ?? false,
                onChanged: (value) =>
                    setState(() => _wifiByRoomId[room.id] = value ?? false),
                title: Text(room.name),
                secondary: Icon(
                  (_wifiByRoomId[room.id] ?? false)
                      ? Icons.wifi
                      : Icons.wifi_off,
                  color: (_wifiByRoomId[room.id] ?? false)
                      ? AppColors.success
                      : AppColors.warning,
                ),
              ),
            const Divider(height: 24),
            const Text(
              'Status Instalasi Smart Switch',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: SmartSwitchStatus.values.map((status) {
                return ChoiceChip(
                  label: Text(status.label),
                  selected: _smartSwitchStatus == status,
                  onSelected: (_) =>
                      setState(() => _smartSwitchStatus = status),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepThree(BuildContext context, CompatibilityCheck preview) {
    final scheme = Theme.of(context).colorScheme;
    final estimatedWatt = DefaultSeed.compatibleCatalog
        .where((c) => _selectedCatalogIds.contains(c.id))
        .fold<double>(0, (sum, c) => sum + c.defaultWatt);

    final bannerColor = switch (preview.resultStatus) {
      CompatibilityStatus.compatible => AppColors.success,
      CompatibilityStatus.partial => AppColors.warning,
      CompatibilityStatus.incompatible => AppColors.danger,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionHeader(
                  title: 'Pilih Elektronik yang Akan Diintegrasikan',
                  subtitle:
                      'Memperkirakan beban awal terhadap daya PLN yang dipilih.',
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: DefaultSeed.compatibleCatalog.map((item) {
                    final selected = _selectedCatalogIds.contains(item.id);
                    return FilterChip(
                      label: Text('${item.title} (${FormatHelper.watt(item.defaultWatt)})'),
                      selected: selected,
                      onSelected: (value) {
                        setState(() {
                          if (value) {
                            _selectedCatalogIds.add(item.id);
                          } else {
                            _selectedCatalogIds.remove(item.id);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                Text(
                  'Estimasi beban pilihan: ${FormatHelper.watt(estimatedWatt)} dari batas aman ${FormatHelper.watt(_plnCapacityVa * 0.8)}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Hasil Evaluasi Kompatibilitas',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    CompatibilityBadge(status: preview.resultStatus),
                  ],
                ),
                const SizedBox(height: 14),
                for (final rec in preview.recommendations) ...[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        preview.resultStatus == CompatibilityStatus.compatible
                            ? Icons.check_circle_outline
                            : Icons.info_outline,
                        size: 18,
                        color: bannerColor,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          rec,
                          style: const TextStyle(fontSize: 13, height: 1.4),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
