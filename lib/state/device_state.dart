import 'package:flutter/foundation.dart';

import '../data/default_seed.dart';
import '../models/smart_home_models.dart';

/// Level peringatan beban listrik berdasarkan kapasitas PLN.
enum PowerAlertLevel { safe, warning, overload }

/// State controller untuk perangkat smart home, mode (scenes),
/// filter ruangan, kalkulasi daya/energi, serta log aktivitas otomatis.
class DeviceState extends ChangeNotifier {
  DeviceState()
      : _devices = DefaultSeed.devices(),
        _scenes = DefaultSeed.scenes() {
    _logs.add(
      ActivityLog(
        id: 'log-init',
        actionSummary: 'Sistem J.A.R.V.I.S siap dengan 11 perangkat di 5 ruangan.',
        triggerSource: TriggerSource.system,
        timestamp: DateTime.now(),
      ),
    );
  }

  static const int _maxLogs = 50;

  List<SmartDevice> _devices;
  final List<SmartScene> _scenes;
  final List<ActivityLog> _logs = [];
  String? _selectedRoomId; // null berarti tampilkan "Semua"
  String? _activeSceneId = 'scene-home';
  TriggerSource? _logFilter;

  List<SmartDevice> get devices => List.unmodifiable(_devices);
  List<SmartScene> get scenes => List.unmodifiable(_scenes);
  List<ActivityLog> get logs => List.unmodifiable(_logs);
  String? get selectedRoomId => _selectedRoomId;
  String? get activeSceneId => _activeSceneId;
  TriggerSource? get logFilter => _logFilter;

  List<ActivityLog> get filteredLogs {
    if (_logFilter == null) return List.unmodifiable(_logs);
    return _logs
        .where((log) => log.triggerSource == _logFilter)
        .toList(growable: false);
  }

  /// Daftar perangkat terfilter ruangan dan diurutkan (favorit paling atas).
  List<SmartDevice> get filteredDevices {
    final base = _selectedRoomId == null
        ? [..._devices]
        : _devices.where((d) => d.roomId == _selectedRoomId).toList();
    base.sort((a, b) {
      if (a.isFavorite != b.isFavorite) return a.isFavorite ? -1 : 1;
      return a.name.compareTo(b.name);
    });
    return base;
  }

  int get activeDeviceCount => _devices.where((d) {
        if (d.category == DeviceCategory.smartLock) return d.isLocked;
        return d.isOn;
      }).length;

  /// Total daya aktual (Watt) seluruh perangkat saat ini (derived state).
  double get totalCurrentWatt =>
      _devices.fold<double>(0, (sum, device) => sum + device.currentWatt);

  /// Estimasi pemakaian energi per hari (kWh) dengan simulasi rata-rata 8 jam aktif.
  double get estimatedDailyKwh => (totalCurrentWatt * 8) / 1000;

  /// Estimasi biaya listrik per bulan (30 hari) dari pola daya aktif saat ini.
  double estimatedMonthlyCost({
    double ratePerKwh = DefaultSeed.defaultElectricityRatePerKwh,
  }) {
    return estimatedDailyKwh * 30 * ratePerKwh;
  }

  PowerAlertLevel powerAlertLevel(int plnCapacityVa) {
    final current = totalCurrentWatt;
    if (current > plnCapacityVa) return PowerAlertLevel.overload;
    if (current > plnCapacityVa * 0.8) return PowerAlertLevel.warning;
    return PowerAlertLevel.safe;
  }

  /// Distribusi daya (Watt) per ruangan untuk grafik bar ringan.
  Map<String, double> wattByRoom(List<SmartRoom> rooms) {
    final map = <String, double>{};
    for (final room in rooms) {
      final sum = _devices
          .where((d) => d.roomId == room.id)
          .fold<double>(0, (acc, d) => acc + d.currentWatt);
      map[room.name] = sum;
    }
    return map;
  }

  /// Daftar perangkat paling boros yang sedang menggunakan daya.
  List<SmartDevice> get topConsumers {
    final active = _devices.where((d) => d.currentWatt > 0).toList();
    active.sort((a, b) => b.currentWatt.compareTo(a.currentWatt));
    return active.take(5).toList(growable: false);
  }

  SmartDevice? deviceById(String id) {
    for (final device in _devices) {
      if (device.id == id) return device;
    }
    return null;
  }

  SmartScene? sceneById(String id) {
    for (final scene in _scenes) {
      if (scene.id == id) return scene;
    }
    return null;
  }

  void selectRoomFilter(String? roomId) {
    if (_selectedRoomId == roomId) return;
    _selectedRoomId = roomId;
    notifyListeners();
  }

  void setLogFilter(TriggerSource? filter) {
    if (_logFilter == filter) return;
    _logFilter = filter;
    notifyListeners();
  }

  /// Toggle cepat ON/OFF (atau kunci/buka untuk Smart Lock).
  void toggleDevice(
    String deviceId, {
    TriggerSource source = TriggerSource.manual,
    String? sourceLabel,
  }) {
    final index = _devices.indexWhere((d) => d.id == deviceId);
    if (index == -1) return;

    final current = _devices[index];
    final now = DateTime.now();
    SmartDevice updated;
    String actionText;

    if (current.category == DeviceCategory.smartLock) {
      final nextLocked = !current.isLocked;
      updated = current.copyWith(isLocked: nextLocked, updatedAt: now);
      actionText = nextLocked
          ? '${current.name} dikunci'
          : '${current.name} dibuka';
    } else {
      final nextOn = !current.isOn;
      updated = current.copyWith(isOn: nextOn, updatedAt: now);
      actionText = nextOn
          ? '${current.name} dinyalakan'
          : '${current.name} dimatikan';
    }

    _devices[index] = updated;
    _activeSceneId = null;
    _addLog(
      sourceLabel == null ? actionText : '$actionText ($sourceLabel)',
      source,
      deviceId: deviceId,
    );
    notifyListeners();
  }

  /// Set status ON/OFF eksplisit (dipakai oleh jadwal otomatis).
  void setDevicePower(
    String deviceId,
    bool turnOn, {
    TriggerSource source = TriggerSource.schedule,
    String? sourceLabel,
  }) {
    final index = _devices.indexWhere((d) => d.id == deviceId);
    if (index == -1) return;
    final current = _devices[index];
    final now = DateTime.now();

    if (current.category == DeviceCategory.smartLock) {
      _devices[index] = current.copyWith(isLocked: turnOn, updatedAt: now);
      final verb = turnOn ? 'dikunci' : 'dibuka';
      _addLog(
        sourceLabel == null
            ? '${current.name} $verb'
            : '${current.name} $verb ($sourceLabel)',
        source,
        deviceId: deviceId,
      );
    } else {
      _devices[index] = current.copyWith(isOn: turnOn, updatedAt: now);
      final verb = turnOn ? 'dinyalakan' : 'dimatikan';
      _addLog(
        sourceLabel == null
            ? '${current.name} $verb'
            : '${current.name} $verb ($sourceLabel)',
        source,
        deviceId: deviceId,
      );
    }

    _activeSceneId = null;
    notifyListeners();
  }

  void updateLampBrightness(String deviceId, int brightness, {bool log = false}) {
    final index = _devices.indexWhere((d) => d.id == deviceId);
    if (index == -1) return;
    final clamped = brightness.clamp(10, 100);
    _devices[index] = _devices[index].copyWith(
      brightness: clamped,
      isOn: true,
      updatedAt: DateTime.now(),
    );
    if (log) {
      _addLog(
        'Kecerahan ${_devices[index].name} diatur ke $clamped%',
        TriggerSource.manual,
        deviceId: deviceId,
      );
    }
    notifyListeners();
  }

  void updateAcSettings(
    String deviceId, {
    int? temperatureC,
    AcMode? acMode,
  }) {
    final index = _devices.indexWhere((d) => d.id == deviceId);
    if (index == -1) return;
    final current = _devices[index];
    final nextTemp = (temperatureC ?? current.temperatureC).clamp(16, 30);
    final nextMode = acMode ?? current.acMode;
    _devices[index] = current.copyWith(
      temperatureC: nextTemp,
      acMode: nextMode,
      isOn: true,
      updatedAt: DateTime.now(),
    );
    _addLog(
      '${current.name} diatur ke $nextTemp°C (${nextMode.label})',
      TriggerSource.manual,
      deviceId: deviceId,
    );
    notifyListeners();
  }

  void updateFanSpeed(String deviceId, int speed) {
    final index = _devices.indexWhere((d) => d.id == deviceId);
    if (index == -1) return;
    final clamped = speed.clamp(1, 3);
    _devices[index] = _devices[index].copyWith(
      fanSpeed: clamped,
      isOn: true,
      updatedAt: DateTime.now(),
    );
    _addLog(
      'Kecepatan ${_devices[index].name} diatur ke Level $clamped',
      TriggerSource.manual,
      deviceId: deviceId,
    );
    notifyListeners();
  }

  void toggleFavorite(String deviceId) {
    final index = _devices.indexWhere((d) => d.id == deviceId);
    if (index == -1) return;
    final current = _devices[index];
    _devices[index] = current.copyWith(isFavorite: !current.isFavorite);
    notifyListeners();
  }

  /// Menjalankan Quick Scene (batch update banyak perangkat sekaligus).
  void activateScene(
    String sceneId, {
    TriggerSource source = TriggerSource.scene,
    String? sourceLabel,
  }) {
    final scene = sceneById(sceneId);
    if (scene == null) return;
    final now = DateTime.now();

    for (final action in scene.actions) {
      final index = _devices.indexWhere((d) => d.id == action.deviceId);
      if (index == -1) continue;
      final current = _devices[index];
      _devices[index] = current.copyWith(
        isOn: action.targetIsOn,
        brightness: action.targetBrightness ?? current.brightness,
        temperatureC: action.targetTemperatureC ?? current.temperatureC,
        acMode: action.targetAcMode ?? current.acMode,
        fanSpeed: action.targetFanSpeed ?? current.fanSpeed,
        isLocked: action.targetIsLocked ?? current.isLocked,
        updatedAt: now,
      );
    }

    _activeSceneId = scene.id;
    _addLog(
      sourceLabel == null
          ? 'Mode ${scene.name} diaktifkan'
          : 'Mode ${scene.name} diaktifkan ($sourceLabel)',
      source,
    );
    notifyListeners();
  }

  /// Menambah perangkat baru lewat pairing kode atau simulasi Wi-Fi 2.4 GHz.
  /// Mengembalikan pesan error jika validasi gagal, atau null jika berhasil.
  String? addDevice({
    required String name,
    required String roomId,
    required DeviceCatalogItem catalogItem,
    required String pairingCode,
    double? customWatt,
  }) {
    final trimmedName = name.trim();
    final trimmedCode = pairingCode.trim().toUpperCase();

    if (!catalogItem.isRecommendedAuto) {
      return 'Alat ini tidak disarankan untuk otomasi langsung demi keamanan.';
    }
    if (trimmedName.length < 2) {
      return 'Nama perangkat minimal 2 karakter.';
    }
    if (trimmedCode.length < 4) {
      return 'Kode pairing minimal 4 karakter (contoh: SH-LT-20).';
    }
    if (_devices.any((d) => d.pairingCode.toUpperCase() == trimmedCode)) {
      return 'Kode pairing $trimmedCode sudah terdaftar.';
    }

    final newDevice = SmartDevice(
      id: 'dev-${DateTime.now().millisecondsSinceEpoch}',
      roomId: roomId,
      catalogId: catalogItem.id,
      pairingCode: trimmedCode,
      name: trimmedName,
      category: catalogItem.category,
      integrationMethod: catalogItem.integrationMethod,
      isOn: false,
      isFavorite: false,
      watt: (customWatt ?? catalogItem.defaultWatt).clamp(1, 2000),
      updatedAt: DateTime.now(),
    );

    _devices.add(newDevice);
    _addLog(
      'Perangkat baru terhubung: $trimmedName ($trimmedCode)',
      TriggerSource.system,
      deviceId: newDevice.id,
    );
    notifyListeners();
    return null;
  }

  void updateDeviceInfo({
    required String deviceId,
    required String name,
    required String roomId,
    required double watt,
  }) {
    final index = _devices.indexWhere((d) => d.id == deviceId);
    if (index == -1) return;
    final current = _devices[index];
    final nextName = name.trim().isEmpty ? current.name : name.trim();
    _devices[index] = current.copyWith(
      name: nextName,
      roomId: roomId,
      watt: watt.clamp(1, 2000),
      updatedAt: DateTime.now(),
    );
    _addLog(
      'Perangkat $nextName diperbarui',
      TriggerSource.system,
      deviceId: deviceId,
    );
    notifyListeners();
  }

  void deleteDevice(String deviceId) {
    final target = deviceById(deviceId);
    if (target == null) return;
    _devices.removeWhere((d) => d.id == deviceId);
    _addLog(
      'Perangkat ${target.name} dihapus',
      TriggerSource.system,
      deviceId: deviceId,
    );
    notifyListeners();
  }

  void clearLogs() {
    _logs.clear();
    notifyListeners();
  }

  void resetDefaults() {
    _devices = DefaultSeed.devices();
    _selectedRoomId = null;
    _activeSceneId = 'scene-home';
    _logFilter = null;
    _logs
      ..clear()
      ..add(
        ActivityLog(
          id: 'log-reset-${DateTime.now().millisecondsSinceEpoch}',
          actionSummary: 'Semua perangkat dikembalikan ke pengaturan default.',
          triggerSource: TriggerSource.system,
          timestamp: DateTime.now(),
        ),
      );
    notifyListeners();
  }

  void _addLog(String summary, TriggerSource source, {String? deviceId}) {
    _logs.insert(
      0,
      ActivityLog(
        id: 'log-${DateTime.now().microsecondsSinceEpoch}',
        deviceId: deviceId,
        actionSummary: summary,
        triggerSource: source,
        timestamp: DateTime.now(),
      ),
    );
    if (_logs.length > _maxLogs) {
      _logs.removeRange(_maxLogs, _logs.length);
    }
  }
}
