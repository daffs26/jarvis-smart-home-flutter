import 'package:flutter/material.dart';

/// Enum jenis hunian rumah pada profil pengguna.
enum ResidenceType {
  rumah('Rumah'),
  apartemen('Apartemen'),
  kost('Kost');

  const ResidenceType(this.label);
  final String label;
}

/// Status kesiapan instalasi Smart Switch di dinding.
enum SmartSwitchStatus {
  neutral('Tersedia Kabel Netral'),
  noNeutral('Pakai Tipe No-Neutral'),
  none('Belum Terpasang');

  const SmartSwitchStatus(this.label);
  final String label;
}

/// Hasil evaluasi kompatibilitas rumah.
enum CompatibilityStatus {
  compatible('Kompatibel Penuh'),
  partial('Kompatibel Sebagian'),
  incompatible('Belum Kompatibel');

  const CompatibilityStatus(this.label);
  final String label;
}

/// Status kesiapan Smart Switch pada masing-masing ruangan.
enum RoomSwitchReady {
  ready('Siap'),
  optional('Opsional'),
  missing('Belum');

  const RoomSwitchReady(this.label);
  final String label;
}

/// Kategori perangkat elektronik pada katalog smart home.
enum DeviceCategory {
  lamp('Lampu', Icons.lightbulb_outline),
  ac('AC', Icons.ac_unit),
  fan('Kipas Angin', Icons.air),
  tv('Smart TV', Icons.tv),
  smartLock('Smart Lock', Icons.lock_outline),
  cctv('CCTV / Sensor', Icons.videocam_outlined),
  exhaust('Exhaust Fan', Icons.mode_fan_off_outlined),
  unsupported('Tidak Disarankan', Icons.warning_amber_rounded);

  const DeviceCategory(this.label, this.icon);
  final String label;
  final IconData icon;
}

/// Metode integrasi perangkat ke ekosistem smart home.
enum IntegrationMethod {
  smartSwitch('Smart Switch'),
  smartPlug('Smart Plug'),
  irBlaster('IR Blaster'),
  nativeWifi('Wi-Fi Langsung');

  const IntegrationMethod(this.label);
  final String label;
}

/// Mode operasional AC.
enum AcMode {
  cool('Cool'),
  eco('Eco'),
  fan('Fan');

  const AcMode(this.label);
  final String label;
}

/// Target jenis aksi untuk fitur jadwal otomatis.
enum ScheduleTargetType {
  device('Perangkat'),
  scene('Mode (Scene)');

  const ScheduleTargetType(this.label);
  final String label;
}

/// Sumber pemicu untuk log aktivitas.
enum TriggerSource {
  manual('Manual'),
  scene('Scene'),
  schedule('Jadwal'),
  system('Sistem');

  const TriggerSource(this.label);
  final String label;
}

/// Entitas USER (pemilik akun).
class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.isDemo,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String email;
  final bool isDemo;
  final DateTime createdAt;
}

/// Entitas HOME_PROFILE (informasi rumah dan batas daya PLN).
class HomeProfile {
  const HomeProfile({
    required this.id,
    required this.userId,
    required this.homeName,
    required this.residenceType,
    required this.plnCapacityVa,
    required this.createdAt,
  });

  final String id;
  final String userId;
  final String homeName;
  final ResidenceType residenceType;
  final int plnCapacityVa;
  final DateTime createdAt;

  /// Batas aman beban harian (80% dari kapasitas VA PLN).
  double get safeWattLimit => plnCapacityVa * 0.8;

  HomeProfile copyWith({
    String? homeName,
    ResidenceType? residenceType,
    int? plnCapacityVa,
  }) {
    return HomeProfile(
      id: id,
      userId: userId,
      homeName: homeName ?? this.homeName,
      residenceType: residenceType ?? this.residenceType,
      plnCapacityVa: plnCapacityVa ?? this.plnCapacityVa,
      createdAt: createdAt,
    );
  }
}

/// Entitas COMPATIBILITY_CHECK (hasil evaluasi kesiapan rumah).
class CompatibilityCheck {
  const CompatibilityCheck({
    required this.id,
    required this.homeId,
    required this.hasWifi24Ghz,
    required this.smartSwitchStatus,
    required this.resultStatus,
    required this.recommendations,
    required this.checkedAt,
  });

  final String id;
  final String homeId;
  final bool hasWifi24Ghz;
  final SmartSwitchStatus smartSwitchStatus;
  final CompatibilityStatus resultStatus;
  final List<String> recommendations;
  final DateTime checkedAt;
}

/// Entitas ROOM (5 ruangan target dan jangkauan sinyal Wi-Fi per ruangan).
class SmartRoom {
  const SmartRoom({
    required this.id,
    required this.homeId,
    required this.name,
    required this.wifiSignalOk,
    required this.switchReady,
  });

  final String id;
  final String homeId;
  final String name;
  final bool wifiSignalOk;
  final RoomSwitchReady switchReady;

  SmartRoom copyWith({
    bool? wifiSignalOk,
    RoomSwitchReady? switchReady,
  }) {
    return SmartRoom(
      id: id,
      homeId: homeId,
      name: name,
      wifiSignalOk: wifiSignalOk ?? this.wifiSignalOk,
      switchReady: switchReady ?? this.switchReady,
    );
  }
}

/// Entitas DEVICE_CATALOG (katalog alat kompatibel dan peringatan keamanan).
class DeviceCatalogItem {
  const DeviceCatalogItem({
    required this.id,
    required this.title,
    required this.category,
    required this.integrationMethod,
    required this.defaultWatt,
    required this.isRecommendedAuto,
    required this.safetyNote,
  });

  final String id;
  final String title;
  final DeviceCategory category;
  final IntegrationMethod integrationMethod;
  final double defaultWatt;
  final bool isRecommendedAuto;
  final String safetyNote;
}

/// Entitas DEVICE (perangkat aktif di masing-masing ruangan).
class SmartDevice {
  const SmartDevice({
    required this.id,
    required this.roomId,
    required this.catalogId,
    required this.pairingCode,
    required this.name,
    required this.category,
    required this.integrationMethod,
    required this.isOn,
    required this.isFavorite,
    required this.watt,
    this.brightness = 80,
    this.temperatureC = 24,
    this.acMode = AcMode.cool,
    this.fanSpeed = 2,
    this.isLocked = true,
    required this.updatedAt,
  });

  final String id;
  final String roomId;
  final String catalogId;
  final String pairingCode;
  final String name;
  final DeviceCategory category;
  final IntegrationMethod integrationMethod;
  final bool isOn;
  final bool isFavorite;
  final double watt;
  final int brightness;
  final int temperatureC;
  final AcMode acMode;
  final int fanSpeed;
  final bool isLocked;
  final DateTime updatedAt;

  /// Estimasi konsumsi daya aktual saat ini berdasarkan status dan intensitas.
  double get currentWatt {
    if (category == DeviceCategory.smartLock) {
      return watt; // Smart lock baterai hanya memakai daya standby minimal.
    }
    if (!isOn) return 0;
    return switch (category) {
      DeviceCategory.lamp => watt * (0.25 + (brightness / 100) * 0.75),
      DeviceCategory.ac => switch (acMode) {
          AcMode.eco => watt * 0.72,
          AcMode.fan => watt * 0.2,
          AcMode.cool => watt * (1 + ((24 - temperatureC) * 0.03)).clamp(0.75, 1.25),
        },
      DeviceCategory.fan => watt * (0.55 + (fanSpeed * 0.15)),
      _ => watt,
    };
  }

  /// Ringkasan status singkat untuk kartu perangkat di Beranda.
  String get statusLabel {
    return switch (category) {
      DeviceCategory.smartLock => isLocked ? 'Terkunci' : 'Terbuka',
      DeviceCategory.lamp => isOn ? 'Nyala • $brightness%' : 'Mati',
      DeviceCategory.ac =>
        isOn ? '$temperatureC°C • ${acMode.label}' : 'Mati',
      DeviceCategory.fan => isOn ? 'Level $fanSpeed' : 'Mati',
      _ => isOn ? 'Aktif' : 'Mati',
    };
  }

  SmartDevice copyWith({
    String? roomId,
    String? name,
    bool? isOn,
    bool? isFavorite,
    double? watt,
    int? brightness,
    int? temperatureC,
    AcMode? acMode,
    int? fanSpeed,
    bool? isLocked,
    DateTime? updatedAt,
  }) {
    return SmartDevice(
      id: id,
      roomId: roomId ?? this.roomId,
      catalogId: catalogId,
      pairingCode: pairingCode,
      name: name ?? this.name,
      category: category,
      integrationMethod: integrationMethod,
      isOn: isOn ?? this.isOn,
      isFavorite: isFavorite ?? this.isFavorite,
      watt: watt ?? this.watt,
      brightness: brightness ?? this.brightness,
      temperatureC: temperatureC ?? this.temperatureC,
      acMode: acMode ?? this.acMode,
      fanSpeed: fanSpeed ?? this.fanSpeed,
      isLocked: isLocked ?? this.isLocked,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

/// Entitas SCENE_ACTION (perubahan target perangkat pada suatu mode).
class SceneAction {
  const SceneAction({
    required this.deviceId,
    required this.targetIsOn,
    this.targetBrightness,
    this.targetTemperatureC,
    this.targetAcMode,
    this.targetFanSpeed,
    this.targetIsLocked,
  });

  final String deviceId;
  final bool targetIsOn;
  final int? targetBrightness;
  final int? targetTemperatureC;
  final AcMode? targetAcMode;
  final int? targetFanSpeed;
  final bool? targetIsLocked;
}

/// Entitas SCENE (Mode Pintas: Home, Sleep, Away, Focus).
class SmartScene {
  const SmartScene({
    required this.id,
    required this.name,
    required this.description,
    required this.icon,
    required this.actions,
  });

  final String id;
  final String name;
  final String description;
  final IconData icon;
  final List<SceneAction> actions;
}

/// Entitas SCHEDULE (jadwal otomasi berdasarkan waktu dan hari).
class SmartSchedule {
  const SmartSchedule({
    required this.id,
    required this.title,
    required this.hour,
    required this.minute,
    required this.activeDays, // 1=Senin ... 7=Minggu
    required this.targetType,
    this.deviceId,
    this.sceneId,
    required this.targetIsOn,
    required this.isEnabled,
    this.lastTriggeredAt,
  });

  final String id;
  final String title;
  final int hour;
  final int minute;
  final List<int> activeDays;
  final ScheduleTargetType targetType;
  final String? deviceId;
  final String? sceneId;
  final bool targetIsOn;
  final bool isEnabled;
  final DateTime? lastTriggeredAt;

  String get formattedTime =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  String get daysSummary {
    const dayNames = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
    if (activeDays.length == 7) return 'Setiap hari';
    if (activeDays.length == 5 &&
        activeDays.every((day) => day >= 1 && day <= 5)) {
      return 'Senin - Jumat';
    }
    if (activeDays.length == 2 &&
        activeDays.contains(6) &&
        activeDays.contains(7)) {
      return 'Akhir pekan';
    }
    final sorted = [...activeDays]..sort();
    return sorted.map((d) => dayNames[d - 1]).join(', ');
  }

  SmartSchedule copyWith({
    String? title,
    int? hour,
    int? minute,
    List<int>? activeDays,
    ScheduleTargetType? targetType,
    String? deviceId,
    String? sceneId,
    bool? targetIsOn,
    bool? isEnabled,
    DateTime? lastTriggeredAt,
  }) {
    return SmartSchedule(
      id: id,
      title: title ?? this.title,
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
      activeDays: activeDays ?? this.activeDays,
      targetType: targetType ?? this.targetType,
      deviceId: deviceId ?? this.deviceId,
      sceneId: sceneId ?? this.sceneId,
      targetIsOn: targetIsOn ?? this.targetIsOn,
      isEnabled: isEnabled ?? this.isEnabled,
      lastTriggeredAt: lastTriggeredAt ?? this.lastTriggeredAt,
    );
  }
}

/// Timer hitung mundur satu kali untuk menyalakan/mematikan perangkat otomatis.
class CountdownTimer {
  const CountdownTimer({
    required this.id,
    required this.deviceId,
    required this.targetIsOn,
    required this.totalDuration,
    required this.expiresAt,
  });

  final String id;
  final String deviceId;
  final bool targetIsOn;
  final Duration totalDuration;
  final DateTime expiresAt;

  Duration remaining(DateTime now) {
    final diff = expiresAt.difference(now);
    return diff.isNegative ? Duration.zero : diff;
  }

  double progress(DateTime now) {
    final totalMs = totalDuration.inMilliseconds;
    if (totalMs <= 0) return 1;
    final remMs = remaining(now).inMilliseconds;
    return (1 - (remMs / totalMs)).clamp(0.0, 1.0);
  }

  String formattedRemaining(DateTime now) {
    final rem = remaining(now);
    final totalSeconds = (rem.inMilliseconds / 1000).ceil().clamp(0, 864000);
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;
    final mm = minutes.toString().padLeft(2, '0');
    final ss = seconds.toString().padLeft(2, '0');
    if (hours > 0) {
      return '${hours.toString().padLeft(2, '0')}:$mm:$ss';
    }
    return '$mm:$ss';
  }
}

/// Entitas ACTIVITY_LOG (riwayat otomatis perubahan perangkat/scene/jadwal).
class ActivityLog {
  const ActivityLog({
    required this.id,
    required this.actionSummary,
    required this.triggerSource,
    required this.timestamp,
    this.deviceId,
  });

  final String id;
  final String? deviceId;
  final String actionSummary;
  final TriggerSource triggerSource;
  final DateTime timestamp;
}
