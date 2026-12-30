import 'package:flutter/material.dart';

import '../models/smart_home_models.dart';

/// Data awal (seed) untuk J.A.R.V.I.S Smart Home.
/// Berisi 5 ruangan target, katalog alat kompatibel, daftar edukasi alat
/// yang tidak disarankan otomatis, serta contoh perangkat, scene, dan jadwal.
class DefaultSeed {
  DefaultSeed._();

  static const String demoHomeId = 'home-demo';
  static const double defaultElectricityRatePerKwh = 1444.70; // Tarif PLN R1 1300 VA (simulasi)
  static const List<int> plnOptionsVa = [900, 1300, 2200, 3500];

  /// 5 ruangan target sesuai spesifikasi kompatibilitas.
  static List<SmartRoom> rooms({String homeId = demoHomeId}) {
    return [
      SmartRoom(
        id: 'room-living',
        homeId: homeId,
        name: 'Ruang Tamu',
        wifiSignalOk: true,
        switchReady: RoomSwitchReady.ready,
      ),
      SmartRoom(
        id: 'room-terrace',
        homeId: homeId,
        name: 'Teras',
        wifiSignalOk: true,
        switchReady: RoomSwitchReady.ready,
      ),
      SmartRoom(
        id: 'room-garage',
        homeId: homeId,
        name: 'Parkiran / Garasi',
        wifiSignalOk: false,
        switchReady: RoomSwitchReady.missing,
      ),
      SmartRoom(
        id: 'room-bedroom',
        homeId: homeId,
        name: 'Kamar Tidur',
        wifiSignalOk: true,
        switchReady: RoomSwitchReady.ready,
      ),
      SmartRoom(
        id: 'room-storage',
        homeId: homeId,
        name: 'Gudang',
        wifiSignalOk: false,
        switchReady: RoomSwitchReady.optional,
      ),
    ];
  }

  /// Katalog alat elektronik yang aman dan kompatibel diintegrasikan.
  static const List<DeviceCatalogItem> compatibleCatalog = [
    DeviceCatalogItem(
      id: 'cat-lamp',
      title: 'Lampu Pintar / Smart Switch',
      category: DeviceCategory.lamp,
      integrationMethod: IntegrationMethod.smartSwitch,
      defaultWatt: 15,
      isRecommendedAuto: true,
      safetyNote: 'Cocok dijadwalkan harian dan dikontrol kecerahannya.',
    ),
    DeviceCatalogItem(
      id: 'cat-ac',
      title: 'AC (via IR Blaster / Smart AC)',
      category: DeviceCategory.ac,
      integrationMethod: IntegrationMethod.irBlaster,
      defaultWatt: 350,
      isRecommendedAuto: true,
      safetyNote: 'Pastikan daya PLN minimal 1300 VA jika menyala bersamaan alat lain.',
    ),
    DeviceCatalogItem(
      id: 'cat-fan',
      title: 'Kipas Angin',
      category: DeviceCategory.fan,
      integrationMethod: IntegrationMethod.smartPlug,
      defaultWatt: 55,
      isRecommendedAuto: true,
      safetyNote: 'Aman memakai smart plug standar 10A.',
    ),
    DeviceCatalogItem(
      id: 'cat-tv',
      title: 'Smart TV',
      category: DeviceCategory.tv,
      integrationMethod: IntegrationMethod.irBlaster,
      defaultWatt: 90,
      isRecommendedAuto: true,
      safetyNote: 'Gunakan IR Blaster agar TV masuk mode standby dengan aman.',
    ),
    DeviceCatalogItem(
      id: 'cat-lock',
      title: 'Smart Lock Pintu',
      category: DeviceCategory.smartLock,
      integrationMethod: IntegrationMethod.nativeWifi,
      defaultWatt: 1,
      isRecommendedAuto: true,
      safetyNote: 'Menggunakan baterai independen dan wajib kunci fisik cadangan.',
    ),
    DeviceCatalogItem(
      id: 'cat-cctv',
      title: 'CCTV / Sensor Gerak',
      category: DeviceCategory.cctv,
      integrationMethod: IntegrationMethod.nativeWifi,
      defaultWatt: 10,
      isRecommendedAuto: true,
      safetyNote: 'Membutuhkan sinyal Wi-Fi 2.4 GHz yang stabil.',
    ),
    DeviceCatalogItem(
      id: 'cat-exhaust',
      title: 'Exhaust Fan',
      category: DeviceCategory.exhaust,
      integrationMethod: IntegrationMethod.smartSwitch,
      defaultWatt: 25,
      isRecommendedAuto: true,
      safetyNote: 'Efektif untuk sirkulasi udara gudang atau kamar mandi.',
    ),
  ];

  /// Daftar edukasi alat elektronik yang TIDAK disarankan diotomatisasi langsung.
  static const List<DeviceCatalogItem> unsupportedCatalog = [
    DeviceCatalogItem(
      id: 'unsup-fridge',
      title: 'Kulkas / Freezer',
      category: DeviceCategory.unsupported,
      integrationMethod: IntegrationMethod.smartPlug,
      defaultWatt: 180,
      isRecommendedAuto: false,
      safetyNote:
          'Wajib menyala 24 jam terus-menerus agar makanan tidak rusak dan kompresor awet.',
    ),
    DeviceCatalogItem(
      id: 'unsup-iron',
      title: 'Setrika / Oven / Rice Cooker',
      category: DeviceCategory.unsupported,
      integrationMethod: IntegrationMethod.smartPlug,
      defaultWatt: 800,
      isRecommendedAuto: false,
      safetyNote:
          'Alat pemanas daya tinggi berisiko kebakaran jika aktif tanpa pengawasan langsung.',
    ),
    DeviceCatalogItem(
      id: 'unsup-pump',
      title: 'Pompa Air / Water Heater Besar',
      category: DeviceCategory.unsupported,
      integrationMethod: IntegrationMethod.smartPlug,
      defaultWatt: 1100,
      isRecommendedAuto: false,
      safetyNote:
          'Rawan melebihi batas arus smart plug 10A dan memicu trip pada daya PLN 1300 VA.',
    ),
  ];

  /// Perangkat simulasi awal di 5 ruangan target.
  static List<SmartDevice> devices() {
    final now = DateTime.now();
    return [
      SmartDevice(
        id: 'dev-living-lamp',
        roomId: 'room-living',
        catalogId: 'cat-lamp',
        pairingCode: 'SH-LT-01',
        name: 'Lampu Ruang Tamu',
        category: DeviceCategory.lamp,
        integrationMethod: IntegrationMethod.smartSwitch,
        isOn: true,
        isFavorite: true,
        watt: 15,
        brightness: 85,
        updatedAt: now,
      ),
      SmartDevice(
        id: 'dev-living-tv',
        roomId: 'room-living',
        catalogId: 'cat-tv',
        pairingCode: 'SH-TV-02',
        name: 'Smart TV',
        category: DeviceCategory.tv,
        integrationMethod: IntegrationMethod.irBlaster,
        isOn: false,
        isFavorite: false,
        watt: 90,
        updatedAt: now,
      ),
      SmartDevice(
        id: 'dev-living-fan',
        roomId: 'room-living',
        catalogId: 'cat-fan',
        pairingCode: 'SH-FN-03',
        name: 'Kipas Ruang Tamu',
        category: DeviceCategory.fan,
        integrationMethod: IntegrationMethod.smartPlug,
        isOn: true,
        isFavorite: false,
        watt: 55,
        fanSpeed: 2,
        updatedAt: now,
      ),
      SmartDevice(
        id: 'dev-terrace-lamp',
        roomId: 'room-terrace',
        catalogId: 'cat-lamp',
        pairingCode: 'SH-TR-04',
        name: 'Lampu Teras',
        category: DeviceCategory.lamp,
        integrationMethod: IntegrationMethod.smartSwitch,
        isOn: false,
        isFavorite: true,
        watt: 12,
        brightness: 100,
        updatedAt: now,
      ),
      SmartDevice(
        id: 'dev-terrace-lock',
        roomId: 'room-terrace',
        catalogId: 'cat-lock',
        pairingCode: 'SH-LK-05',
        name: 'Smart Lock Pintu',
        category: DeviceCategory.smartLock,
        integrationMethod: IntegrationMethod.nativeWifi,
        isOn: true,
        isFavorite: true,
        watt: 1,
        isLocked: true,
        updatedAt: now,
      ),
      SmartDevice(
        id: 'dev-garage-lamp',
        roomId: 'room-garage',
        catalogId: 'cat-lamp',
        pairingCode: 'SH-GR-06',
        name: 'Lampu Garasi',
        category: DeviceCategory.lamp,
        integrationMethod: IntegrationMethod.smartSwitch,
        isOn: false,
        isFavorite: false,
        watt: 18,
        brightness: 90,
        updatedAt: now,
      ),
      SmartDevice(
        id: 'dev-garage-cctv',
        roomId: 'room-garage',
        catalogId: 'cat-cctv',
        pairingCode: 'SH-CM-07',
        name: 'CCTV Parkiran',
        category: DeviceCategory.cctv,
        integrationMethod: IntegrationMethod.nativeWifi,
        isOn: true,
        isFavorite: false,
        watt: 10,
        updatedAt: now,
      ),
      SmartDevice(
        id: 'dev-bedroom-lamp',
        roomId: 'room-bedroom',
        catalogId: 'cat-lamp',
        pairingCode: 'SH-BR-08',
        name: 'Lampu Kamar Tidur',
        category: DeviceCategory.lamp,
        integrationMethod: IntegrationMethod.smartSwitch,
        isOn: true,
        isFavorite: true,
        watt: 12,
        brightness: 60,
        updatedAt: now,
      ),
      SmartDevice(
        id: 'dev-bedroom-ac',
        roomId: 'room-bedroom',
        catalogId: 'cat-ac',
        pairingCode: 'SH-AC-09',
        name: 'AC Kamar 1/2 PK',
        category: DeviceCategory.ac,
        integrationMethod: IntegrationMethod.irBlaster,
        isOn: true,
        isFavorite: true,
        watt: 350,
        temperatureC: 24,
        acMode: AcMode.eco,
        updatedAt: now,
      ),
      SmartDevice(
        id: 'dev-storage-lamp',
        roomId: 'room-storage',
        catalogId: 'cat-lamp',
        pairingCode: 'SH-ST-10',
        name: 'Lampu Gudang',
        category: DeviceCategory.lamp,
        integrationMethod: IntegrationMethod.smartSwitch,
        isOn: false,
        isFavorite: false,
        watt: 10,
        brightness: 100,
        updatedAt: now,
      ),
      SmartDevice(
        id: 'dev-storage-exhaust',
        roomId: 'room-storage',
        catalogId: 'cat-exhaust',
        pairingCode: 'SH-EX-11',
        name: 'Exhaust Fan Gudang',
        category: DeviceCategory.exhaust,
        integrationMethod: IntegrationMethod.smartSwitch,
        isOn: false,
        isFavorite: false,
        watt: 25,
        updatedAt: now,
      ),
    ];
  }

  /// 4 mode pintas (Quick Scenes) yang mengubah beberapa perangkat sekaligus.
  static List<SmartScene> scenes() {
    return const [
      SmartScene(
        id: 'scene-home',
        name: 'Home',
        description: 'Penerangan nyaman ruang tamu & kamar, AC mode Eco.',
        icon: Icons.home_outlined,
        actions: [
          SceneAction(
            deviceId: 'dev-living-lamp',
            targetIsOn: true,
            targetBrightness: 85,
          ),
          SceneAction(
            deviceId: 'dev-living-fan',
            targetIsOn: true,
            targetFanSpeed: 2,
          ),
          SceneAction(
            deviceId: 'dev-bedroom-ac',
            targetIsOn: true,
            targetTemperatureC: 24,
            targetAcMode: AcMode.eco,
          ),
          SceneAction(
            deviceId: 'dev-terrace-lock',
            targetIsOn: true,
            targetIsLocked: true,
          ),
        ],
      ),
      SmartScene(
        id: 'scene-sleep',
        name: 'Sleep',
        description: 'Lampu utama mati, lampu kamar redup, AC 25°C, pintu terkunci.',
        icon: Icons.bedtime_outlined,
        actions: [
          SceneAction(deviceId: 'dev-living-lamp', targetIsOn: false),
          SceneAction(deviceId: 'dev-living-tv', targetIsOn: false),
          SceneAction(deviceId: 'dev-living-fan', targetIsOn: false),
          SceneAction(deviceId: 'dev-terrace-lamp', targetIsOn: true, targetBrightness: 50),
          SceneAction(deviceId: 'dev-terrace-lock', targetIsOn: true, targetIsLocked: true),
          SceneAction(deviceId: 'dev-bedroom-lamp', targetIsOn: true, targetBrightness: 20),
          SceneAction(
            deviceId: 'dev-bedroom-ac',
            targetIsOn: true,
            targetTemperatureC: 25,
            targetAcMode: AcMode.eco,
          ),
          SceneAction(deviceId: 'dev-garage-lamp', targetIsOn: false),
          SceneAction(deviceId: 'dev-storage-lamp', targetIsOn: false),
        ],
      ),
      SmartScene(
        id: 'scene-away',
        name: 'Away',
        description: 'Hemat daya saat pergi: alat utama mati, CCTV & kunci aktif.',
        icon: Icons.shield_outlined,
        actions: [
          SceneAction(deviceId: 'dev-living-lamp', targetIsOn: false),
          SceneAction(deviceId: 'dev-living-tv', targetIsOn: false),
          SceneAction(deviceId: 'dev-living-fan', targetIsOn: false),
          SceneAction(deviceId: 'dev-bedroom-lamp', targetIsOn: false),
          SceneAction(deviceId: 'dev-bedroom-ac', targetIsOn: false),
          SceneAction(deviceId: 'dev-garage-lamp', targetIsOn: false),
          SceneAction(deviceId: 'dev-storage-lamp', targetIsOn: false),
          SceneAction(deviceId: 'dev-storage-exhaust', targetIsOn: false),
          SceneAction(deviceId: 'dev-garage-cctv', targetIsOn: true),
          SceneAction(deviceId: 'dev-terrace-lock', targetIsOn: true, targetIsLocked: true),
        ],
      ),
      SmartScene(
        id: 'scene-focus',
        name: 'Focus',
        description: 'Lampu kamar 100%, AC sejuk stabil, gangguan ruang tamu mati.',
        icon: Icons.work_outline,
        actions: [
          SceneAction(deviceId: 'dev-bedroom-lamp', targetIsOn: true, targetBrightness: 100),
          SceneAction(
            deviceId: 'dev-bedroom-ac',
            targetIsOn: true,
            targetTemperatureC: 22,
            targetAcMode: AcMode.cool,
          ),
          SceneAction(deviceId: 'dev-living-tv', targetIsOn: false),
          SceneAction(deviceId: 'dev-storage-exhaust', targetIsOn: true),
        ],
      ),
    ];
  }

  /// Jadwal otomatis bawaan (list mutable agar mendukung operasi CRUD).
  static List<SmartSchedule> schedules() {
    return [
      const SmartSchedule(
        id: 'sch-terrace-on',
        title: 'Nyalakan Lampu Teras Malam',
        hour: 18,
        minute: 0,
        activeDays: [1, 2, 3, 4, 5, 6, 7],
        targetType: ScheduleTargetType.device,
        deviceId: 'dev-terrace-lamp',
        targetIsOn: true,
        isEnabled: true,
      ),
      const SmartSchedule(
        id: 'sch-sleep-mode',
        title: 'Aktifkan Mode Tidur',
        hour: 22,
        minute: 30,
        activeDays: [1, 2, 3, 4, 5, 6, 7],
        targetType: ScheduleTargetType.scene,
        sceneId: 'scene-sleep',
        targetIsOn: true,
        isEnabled: true,
      ),
      const SmartSchedule(
        id: 'sch-morning-away',
        title: 'Hemat Daya Pagi Hari',
        hour: 7,
        minute: 0,
        activeDays: [1, 2, 3, 4, 5],
        targetType: ScheduleTargetType.scene,
        sceneId: 'scene-away',
        targetIsOn: true,
        isEnabled: false,
      ),
    ];
  }

  /// Contoh perangkat simulasi yang terdeteksi saat fitur "Deteksi Wi-Fi 2.4 GHz".
  static const List<Map<String, Object>> simulatedNearbyDevices = [
    {
      'name': 'Lampu Dinding Teras 2',
      'catalogId': 'cat-lamp',
      'pairingCode': 'SH-WIFI-204',
      'watt': 10.0,
    },
    {
      'name': 'Exhaust Fan Garasi',
      'catalogId': 'cat-exhaust',
      'pairingCode': 'SH-WIFI-319',
      'watt': 28.0,
    },
    {
      'name': 'Kipas Kamar Tidur',
      'catalogId': 'cat-fan',
      'pairingCode': 'SH-WIFI-412',
      'watt': 45.0,
    },
  ];
}
