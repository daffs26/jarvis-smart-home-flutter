import 'package:flutter/material.dart';

import '../data/default_seed.dart';
import '../models/smart_home_models.dart';
import '../state/device_state.dart';
import '../state/home_profile_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

/// Modal sheet untuk menambah / pairing perangkat baru:
/// 1) Input kode pairing manual
/// 2) Simulasi deteksi perangkat Wi-Fi 2.4 GHz terdekat
class PairingSheet extends StatefulWidget {
  const PairingSheet({
    super.key,
    required this.homeProfileState,
    required this.deviceState,
  });

  final HomeProfileState homeProfileState;
  final DeviceState deviceState;

  @override
  State<PairingSheet> createState() => _PairingSheetState();
}

class _PairingSheetState extends State<PairingSheet> {
  bool _useWifiScan = false;
  bool _isScanning = false;
  bool _hasScanned = false;

  late String _selectedRoomId;
  DeviceCatalogItem _selectedCatalog = DefaultSeed.compatibleCatalog.first;
  final _nameController = TextEditingController();
  final _codeController = TextEditingController(text: 'SH-NEW-01');
  final _wattController = TextEditingController(text: '15');
  String? _error;

  @override
  void initState() {
    super.initState();
    _selectedRoomId = widget.homeProfileState.rooms.first.id;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _codeController.dispose();
    _wattController.dispose();
    super.dispose();
  }

  Future<void> _simulateScan() async {
    setState(() {
      _isScanning = true;
      _error = null;
    });
    await Future<void>.delayed(const Duration(milliseconds: 800));
    if (!mounted) return;
    setState(() {
      _isScanning = false;
      _hasScanned = true;
    });
  }

  void _addManual() {
    final watt = double.tryParse(_wattController.text.trim()) ??
        _selectedCatalog.defaultWatt;
    final error = widget.deviceState.addDevice(
      name: _nameController.text,
      roomId: _selectedRoomId,
      catalogItem: _selectedCatalog,
      pairingCode: _codeController.text,
      customWatt: watt,
    );
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Perangkat berhasil ditambahkan ke rumah.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  void _addDetected(Map<String, Object> item) {
    final catalogId = item['catalogId']! as String;
    final catalog = DefaultSeed.compatibleCatalog.firstWhere(
      (c) => c.id == catalogId,
      orElse: () => DefaultSeed.compatibleCatalog.first,
    );
    final error = widget.deviceState.addDevice(
      name: item['name']! as String,
      roomId: _selectedRoomId,
      catalogItem: catalog,
      pairingCode: item['pairingCode']! as String,
      customWatt: item['watt']! as double,
    );
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('${item['name']} terhubung via Wi-Fi 2.4 GHz.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final rooms = widget.homeProfileState.rooms;
    final hasWifi = widget.homeProfileState.compatibility?.hasWifi24Ghz ?? true;

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        bottom: MediaQuery.viewInsetsOf(context).bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Tambah / Pairing Perangkat',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(
                  value: false,
                  label: Text('Kode Pairing'),
                  icon: Icon(Icons.qr_code, size: 18),
                ),
                ButtonSegment(
                  value: true,
                  label: Text('Deteksi Wi-Fi'),
                  icon: Icon(Icons.wifi_find, size: 18),
                ),
              ],
              selected: {_useWifiScan},
              onSelectionChanged: (values) => setState(() {
                _useWifiScan = values.first;
                _error = null;
              }),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _selectedRoomId,
              decoration: const InputDecoration(labelText: 'Ruangan Target'),
              items: rooms
                  .map(
                    (r) => DropdownMenuItem(
                      value: r.id,
                      child: Text(
                        r.wifiSignalOk ? r.name : '${r.name} (Sinyal lemah)',
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) setState(() => _selectedRoomId = value);
              },
            ),
            const SizedBox(height: 12),
            if (!_useWifiScan) ...[
              DropdownButtonFormField<DeviceCatalogItem>(
                initialValue: _selectedCatalog,
                decoration:
                    const InputDecoration(labelText: 'Jenis Elektronik'),
                items: DefaultSeed.compatibleCatalog
                    .map(
                      (c) => DropdownMenuItem(
                        value: c,
                        child: Text(c.title),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _selectedCatalog = value;
                      _wattController.text =
                          value.defaultWatt.toStringAsFixed(0);
                    });
                  }
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Nama Perangkat',
                  hintText: 'Contoh: Lampu Teras Samping',
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: TextField(
                      controller: _codeController,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(
                        labelText: 'Kode Pairing',
                        hintText: 'SH-LT-20',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _wattController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Watt'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'Metode integrasi: ${_selectedCatalog.integrationMethod.label}. ${_selectedCatalog.safetyNote}',
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: _addManual,
                child: const Text('Hubungkan Perangkat'),
              ),
            ] else ...[
              if (!hasWifi) ...[
                const StatusBanner(
                  icon: Icons.wifi_off,
                  title: 'Wi-Fi 2.4 GHz belum aktif',
                  message:
                      'Hasil pemindaian berjalan dalam mode simulasi. Aktifkan Wi-Fi 2.4 GHz pada router untuk penggunaan nyata.',
                  color: AppColors.warning,
                ),
                const SizedBox(height: 12),
              ],
              OutlinedButton.icon(
                onPressed: _isScanning ? null : _simulateScan,
                icon: _isScanning
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.search),
                label: Text(
                  _isScanning
                      ? 'Mencari perangkat di 2.4 GHz...'
                      : 'Pindai Perangkat Terdekat (Simulasi)',
                ),
              ),
              if (_hasScanned) ...[
                const SizedBox(height: 12),
                for (final item in DefaultSeed.simulatedNearbyDevices)
                  Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      title: Text(
                        item['name']! as String,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        'Kode: ${item['pairingCode']} • ${FormatHelper.watt(item['watt']! as double)}',
                      ),
                      trailing: FilledButton(
                        onPressed: () => _addDetected(item),
                        child: const Text('Hubungkan'),
                      ),
                    ),
                  ),
              ],
            ],
            if (_error != null) ...[
              const SizedBox(height: 12),
              StatusBanner(
                icon: Icons.error_outline,
                title: 'Pairing gagal',
                message: _error!,
                color: AppColors.danger,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
