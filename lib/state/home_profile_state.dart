import 'package:flutter/foundation.dart';

import '../data/default_seed.dart';
import '../models/smart_home_models.dart';

/// State controller untuk autentikasi akun, profil rumah (kapasitas PLN),
/// jangkauan Wi-Fi di 5 ruangan target, serta logika evaluasi kompatibilitas.
class HomeProfileState extends ChangeNotifier {
  HomeProfileState() : _rooms = DefaultSeed.rooms();

  AppUser? _currentUser;
  HomeProfile? _homeProfile;
  CompatibilityCheck? _compatibility;
  List<SmartRoom> _rooms;
  bool _simulationMode = false;
  bool _homeManagementEnabled = true;
  bool _remoteAccessEnabled = false;
  bool _notificationsEnabled = true;

  AppUser? get currentUser => _currentUser;
  HomeProfile? get homeProfile => _homeProfile;
  CompatibilityCheck? get compatibility => _compatibility;
  List<SmartRoom> get rooms => List.unmodifiable(_rooms);
  bool get simulationMode => _simulationMode;
  bool get homeManagementEnabled => _homeManagementEnabled;
  bool get remoteAccessEnabled => _remoteAccessEnabled;
  bool get notificationsEnabled => _notificationsEnabled;
  String get connectionModeLabel =>
      _remoteAccessEnabled ? 'Jarak Jauh' : 'Lokal (Wi-Fi)';

  void setHomeManagementEnabled(bool value) {
    if (_homeManagementEnabled == value) return;
    _homeManagementEnabled = value;
    notifyListeners();
  }

  void setRemoteAccessEnabled(bool value) {
    if (_remoteAccessEnabled == value) return;
    _remoteAccessEnabled = value;
    notifyListeners();
  }

  void setNotificationsEnabled(bool value) {
    if (_notificationsEnabled == value) return;
    _notificationsEnabled = value;
    notifyListeners();
  }

  bool get isAuthenticated => _currentUser != null;
  bool get hasCompletedOnboarding =>
      _homeProfile != null && _compatibility != null;

  int get coveredRoomsCount =>
      _rooms.where((room) => room.wifiSignalOk).length;

  List<SmartRoom> get weakSignalRooms =>
      _rooms.where((room) => !room.wifiSignalOk).toList(growable: false);

  SmartRoom? roomById(String roomId) {
    for (final room in _rooms) {
      if (room.id == roomId) return room;
    }
    return null;
  }

  String roomNameById(String roomId) => roomById(roomId)?.name ?? 'Ruangan';

  /// Simulasi pendaftaran akun baru dengan validasi dasar.
  /// Mengembalikan pesan error jika tidak valid, atau null jika berhasil.
  String? register({
    required String name,
    required String email,
    required String password,
  }) {
    final trimmedName = name.trim();
    final trimmedEmail = email.trim();
    if (trimmedName.length < 2) {
      return 'Nama minimal 2 karakter.';
    }
    if (!_isValidEmail(trimmedEmail)) {
      return 'Format email belum valid.';
    }
    if (password.length < 6) {
      return 'Password minimal 6 karakter.';
    }

    _currentUser = AppUser(
      id: 'usr-${DateTime.now().millisecondsSinceEpoch}',
      name: trimmedName,
      email: trimmedEmail,
      isDemo: false,
      createdAt: DateTime.now(),
    );
    _homeProfile = null;
    _compatibility = null;
    _simulationMode = false;
    notifyListeners();
    return null;
  }

  /// Simulasi login akun.
  String? login({
    required String email,
    required String password,
  }) {
    final trimmedEmail = email.trim();
    if (!_isValidEmail(trimmedEmail)) {
      return 'Masukkan email yang valid.';
    }
    if (password.length < 6) {
      return 'Password minimal 6 karakter.';
    }

    final displayName = trimmedEmail.split('@').first;
    _currentUser = AppUser(
      id: 'usr-login',
      name: displayName[0].toUpperCase() + displayName.substring(1),
      email: trimmedEmail,
      isDemo: false,
      createdAt: DateTime.now(),
    );

    // Untuk login cepat akun lama, isi profil demo agar langsung ke Beranda.
    _homeProfile = HomeProfile(
      id: DefaultSeed.demoHomeId,
      userId: _currentUser!.id,
      homeName: 'Rumah Utama',
      residenceType: ResidenceType.rumah,
      plnCapacityVa: 1300,
      createdAt: DateTime.now(),
    );
    _rooms = DefaultSeed.rooms();
    _compatibility = evaluateCompatibility(
      plnCapacityVa: 1300,
      hasWifi24Ghz: true,
      smartSwitchStatus: SmartSwitchStatus.neutral,
      rooms: _rooms,
    );
    _simulationMode = false;
    notifyListeners();
    return null;
  }

  /// Masuk instan sebagai Mode Demo untuk memudahkan pengujian/penilaian UAS.
  void enterDemoMode() {
    _currentUser = AppUser(
      id: 'usr-demo',
      name: 'Akun Demo',
      email: 'demo@jarvis-home.local',
      isDemo: true,
      createdAt: DateTime.now(),
    );
    _rooms = DefaultSeed.rooms();
    _homeProfile = HomeProfile(
      id: DefaultSeed.demoHomeId,
      userId: _currentUser!.id,
      homeName: 'Rumah J.A.R.V.I.S',
      residenceType: ResidenceType.rumah,
      plnCapacityVa: 1300,
      createdAt: DateTime.now(),
    );
    _compatibility = evaluateCompatibility(
      plnCapacityVa: 1300,
      hasWifi24Ghz: true,
      smartSwitchStatus: SmartSwitchStatus.neutral,
      rooms: _rooms,
    );
    _simulationMode = false;
    notifyListeners();
  }

  /// Menyimpan hasil setup onboarding 3 langkah dan memperbarui status kelayakan.
  CompatibilityCheck saveOnboarding({
    required String homeName,
    required ResidenceType residenceType,
    required int plnCapacityVa,
    required bool hasWifi24Ghz,
    required SmartSwitchStatus smartSwitchStatus,
    required Map<String, bool> wifiSignalByRoomId,
  }) {
    final userId = _currentUser?.id ?? 'usr-demo';
    final homeId = _homeProfile?.id ?? DefaultSeed.demoHomeId;

    _homeProfile = HomeProfile(
      id: homeId,
      userId: userId,
      homeName: homeName.trim().isEmpty ? 'Rumah Saya' : homeName.trim(),
      residenceType: residenceType,
      plnCapacityVa: plnCapacityVa,
      createdAt: _homeProfile?.createdAt ?? DateTime.now(),
    );

    _rooms = _rooms.map((room) {
      final hasSignal = wifiSignalByRoomId[room.id] ?? room.wifiSignalOk;
      final switchReady = smartSwitchStatus == SmartSwitchStatus.none
          ? RoomSwitchReady.missing
          : hasSignal
              ? RoomSwitchReady.ready
              : RoomSwitchReady.optional;
      return room.copyWith(
        wifiSignalOk: hasSignal,
        switchReady: switchReady,
      );
    }).toList();

    _compatibility = evaluateCompatibility(
      plnCapacityVa: plnCapacityVa,
      hasWifi24Ghz: hasWifi24Ghz,
      smartSwitchStatus: smartSwitchStatus,
      rooms: _rooms,
      homeId: homeId,
    );

    _simulationMode =
        _compatibility!.resultStatus == CompatibilityStatus.incompatible;
    notifyListeners();
    return _compatibility!;
  }

  /// Logika inti evaluasi kompatibilitas rumah berdasarkan 5 kriteria.
  static CompatibilityCheck evaluateCompatibility({
    required int plnCapacityVa,
    required bool hasWifi24Ghz,
    required SmartSwitchStatus smartSwitchStatus,
    required List<SmartRoom> rooms,
    String homeId = DefaultSeed.demoHomeId,
  }) {
    final recommendations = <String>[];
    final coveredRooms = rooms.where((r) => r.wifiSignalOk).toList();
    final weakRooms = rooms.where((r) => !r.wifiSignalOk).toList();

    final meetsPln = plnCapacityVa >= 1300;
    if (!meetsPln) {
      recommendations.add(
        'Daya listrik minimal 1300 VA direkomendasikan agar tidak mudah trip saat beban aktif bersamaan.',
      );
    }

    if (!hasWifi24Ghz) {
      recommendations.add(
        'Aktifkan jaringan Wi-Fi 2.4 GHz pada router karena mayoritas perangkat smart home tidak mendukung 5 GHz saja.',
      );
    }

    if (coveredRooms.isEmpty) {
      recommendations.add(
        'Belum ada ruangan target yang terjangkau sinyal Wi-Fi. Tempatkan router lebih dekat atau gunakan Wi-Fi Mesh.',
      );
    } else if (weakRooms.isNotEmpty) {
      final names = weakRooms.map((r) => r.name).join(', ');
      recommendations.add(
        'Sinyal lemah di: $names. Tambahkan Wi-Fi repeater agar kontrol perangkat lebih stabil.',
      );
    }

    if (smartSwitchStatus == SmartSwitchStatus.none) {
      recommendations.add(
        'Pasang Smart Switch untuk kontrol lampu permanen, atau gunakan Smart Bulb sebagai langkah awal.',
      );
    } else if (smartSwitchStatus == SmartSwitchStatus.noNeutral) {
      recommendations.add(
        'Pastikan membeli Smart Switch tipe No-Neutral (tanpa kabel netral) yang sesuai instalasi dinding.',
      );
    }

    final CompatibilityStatus status;
    if (!meetsPln || !hasWifi24Ghz || coveredRooms.isEmpty) {
      status = CompatibilityStatus.incompatible;
    } else if (weakRooms.isNotEmpty ||
        smartSwitchStatus == SmartSwitchStatus.none) {
      status = CompatibilityStatus.partial;
    } else {
      status = CompatibilityStatus.compatible;
      if (recommendations.isEmpty) {
        recommendations.add(
          'Seluruh syarat minimum terpenuhi. Rumah siap digunakan penuh dengan J.A.R.V.I.S.',
        );
      }
    }

    return CompatibilityCheck(
      id: 'chk-${DateTime.now().millisecondsSinceEpoch}',
      homeId: homeId,
      hasWifi24Ghz: hasWifi24Ghz,
      smartSwitchStatus: smartSwitchStatus,
      resultStatus: status,
      recommendations: recommendations,
      checkedAt: DateTime.now(),
    );
  }

  /// Memperbarui nama pengguna dan nama rumah pada sesi aktif.
  void updateProfile({
    required String userName,
    String? homeName,
  }) {
    final current = _currentUser;
    if (current != null && userName.trim().length >= 2) {
      _currentUser = AppUser(
        id: current.id,
        name: userName.trim(),
        email: current.email,
        isDemo: current.isDemo,
        createdAt: current.createdAt,
      );
    }
    final home = _homeProfile;
    if (home != null && homeName != null && homeName.trim().isNotEmpty) {
      _homeProfile = home.copyWith(homeName: homeName.trim());
    }
    notifyListeners();
  }

  /// Reset data profil ke kondisi demo awal (tetap dalam sesi login).
  void resetToDemoDefaults() {
    if (_currentUser == null) return;
    _rooms = DefaultSeed.rooms();
    _homeProfile = HomeProfile(
      id: DefaultSeed.demoHomeId,
      userId: _currentUser!.id,
      homeName: 'Rumah J.A.R.V.I.S',
      residenceType: ResidenceType.rumah,
      plnCapacityVa: 1300,
      createdAt: DateTime.now(),
    );
    _compatibility = evaluateCompatibility(
      plnCapacityVa: 1300,
      hasWifi24Ghz: true,
      smartSwitchStatus: SmartSwitchStatus.neutral,
      rooms: _rooms,
    );
    _simulationMode = false;
    _homeManagementEnabled = true;
    _remoteAccessEnabled = false;
    _notificationsEnabled = true;
    notifyListeners();
  }

  void logout() {
    _currentUser = null;
    _homeProfile = null;
    _compatibility = null;
    _rooms = DefaultSeed.rooms();
    _simulationMode = false;
    _homeManagementEnabled = true;
    _remoteAccessEnabled = false;
    _notificationsEnabled = true;
    notifyListeners();
  }

  static bool _isValidEmail(String email) {
    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email);
  }
}
