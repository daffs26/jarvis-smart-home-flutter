import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uas_smarthome/data/default_seed.dart';
import 'package:uas_smarthome/main.dart';
import 'package:uas_smarthome/models/smart_home_models.dart';
import 'package:uas_smarthome/state/device_state.dart';
import 'package:uas_smarthome/state/home_profile_state.dart';
import 'package:uas_smarthome/state/jarvis_app_state.dart';
import 'package:uas_smarthome/state/schedule_state.dart';

void main() {
  group('HomeProfileState compatibility rules', () {
    test('900 VA is marked incompatible', () {
      final rooms = DefaultSeed.rooms()
          .map((r) => r.copyWith(wifiSignalOk: true))
          .toList();
      final result = HomeProfileState.evaluateCompatibility(
        plnCapacityVa: 900,
        hasWifi24Ghz: true,
        smartSwitchStatus: SmartSwitchStatus.neutral,
        rooms: rooms,
      );
      expect(result.resultStatus, CompatibilityStatus.incompatible);
    });

    test('Missing Wi-Fi 2.4 GHz is marked incompatible', () {
      final rooms = DefaultSeed.rooms()
          .map((r) => r.copyWith(wifiSignalOk: true))
          .toList();
      final result = HomeProfileState.evaluateCompatibility(
        plnCapacityVa: 1300,
        hasWifi24Ghz: false,
        smartSwitchStatus: SmartSwitchStatus.neutral,
        rooms: rooms,
      );
      expect(result.resultStatus, CompatibilityStatus.incompatible);
    });

    test('1300 VA with partial rooms is marked partial and lists weak rooms',
        () {
      final rooms = DefaultSeed.rooms(); // Garage & Storage weak by default.
      final result = HomeProfileState.evaluateCompatibility(
        plnCapacityVa: 1300,
        hasWifi24Ghz: true,
        smartSwitchStatus: SmartSwitchStatus.neutral,
        rooms: rooms,
      );
      expect(result.resultStatus, CompatibilityStatus.partial);
      expect(
        result.recommendations.any((text) => text.contains('Parkiran / Garasi')),
        isTrue,
      );
    });

    test('1300 VA with all 5 rooms covered and neutral switch is compatible',
        () {
      final rooms = DefaultSeed.rooms()
          .map((r) => r.copyWith(wifiSignalOk: true))
          .toList();
      final result = HomeProfileState.evaluateCompatibility(
        plnCapacityVa: 1300,
        hasWifi24Ghz: true,
        smartSwitchStatus: SmartSwitchStatus.neutral,
        rooms: rooms,
      );
      expect(result.resultStatus, CompatibilityStatus.compatible);
    });
  });

  group('DeviceState reactivity & validation', () {
    test('toggling a device changes total watt and records activity log', () {
      final state = DeviceState();
      final initialWatt = state.totalCurrentWatt;
      final initialLogs = state.logs.length;

      state.toggleDevice('dev-living-tv'); // Default off (90 W).

      expect(state.totalCurrentWatt, greaterThan(initialWatt));
      expect(state.logs.length, initialLogs + 1);
      expect(state.logs.first.triggerSource, TriggerSource.manual);
    });

    test('activating Away scene reduces power consumption and logs scene', () {
      final state = DeviceState();
      final beforeWatt = state.totalCurrentWatt;

      state.activateScene('scene-away');

      expect(state.totalCurrentWatt, lessThan(beforeWatt));
      expect(state.activeSceneId, 'scene-away');
      expect(state.logs.first.triggerSource, TriggerSource.scene);
    });

    test('pairing rejects unsupported items and duplicate codes', () {
      final state = DeviceState();

      final unsupportedError = state.addDevice(
        name: 'Kulkas Pintar',
        roomId: 'room-living',
        catalogItem: DefaultSeed.unsupportedCatalog.first,
        pairingCode: 'SH-FR-99',
      );
      expect(unsupportedError, isNotNull);

      final duplicateError = state.addDevice(
        name: 'Lampu Duplikat',
        roomId: 'room-living',
        catalogItem: DefaultSeed.compatibleCatalog.first,
        pairingCode: 'SH-LT-01', // Exists in seed.
      );
      expect(duplicateError, isNotNull);
    });

    test('power alert level matches 80 percent safe threshold', () {
      final state = DeviceState();
      expect(state.powerAlertLevel(1300), PowerAlertLevel.safe);

      // Add high-watt devices to push past 80% of 1300 VA (1040 W).
      state.addDevice(
        name: 'AC Tambahan 1',
        roomId: 'room-living',
        catalogItem: DefaultSeed.compatibleCatalog[1],
        pairingCode: 'SH-AC-88',
        customWatt: 750,
      );
      final added = state.devices.firstWhere((d) => d.pairingCode == 'SH-AC-88');
      state.setDevicePower(added.id, true, source: TriggerSource.manual);

      expect(state.powerAlertLevel(1300), isNot(PowerAlertLevel.safe));
    });
  });

  group('ScheduleState integration', () {
    test('triggerNow runs schedule and prevents duplicate minute execution', () {
      final deviceState = DeviceState();
      final scheduleState = ScheduleState(
        deviceState: deviceState,
        enableAutoTimer: false,
      );
      addTearDown(scheduleState.dispose);

      // Trigger built-in terrace lamp schedule (18:00 every day).
      final triggered = scheduleState.triggerNow('sch-terrace-on');
      expect(triggered, isTrue);
      expect(deviceState.deviceById('dev-terrace-lamp')?.isOn, isTrue);
      expect(deviceState.logs.first.triggerSource, TriggerSource.schedule);

      // Same minute check should run once, then skip duplicate execution.
      final now = DateTime.now();
      final dueTime = DateTime(now.year, now.month, now.day, 18, 0);
      final firstDueRun = scheduleState.checkDueSchedules(dueTime);
      final secondDueRun = scheduleState.checkDueSchedules(dueTime);
      expect(firstDueRun, 1);
      expect(secondDueRun, 0);
    });

    test('pruneDeletedDevice removes orphaned schedules', () {
      final deviceState = DeviceState();
      final scheduleState = ScheduleState(
        deviceState: deviceState,
        enableAutoTimer: false,
      );
      addTearDown(scheduleState.dispose);

      final beforeCount = scheduleState.schedules.length;
      scheduleState.pruneDeletedDevice('dev-terrace-lamp');
      expect(scheduleState.schedules.length, beforeCount - 1);
    });

    test('countdown timer expires, updates device, and supports cancel/prune',
        () {
      final deviceState = DeviceState();
      final scheduleState = ScheduleState(
        deviceState: deviceState,
        enableAutoTimer: false,
      );
      addTearDown(scheduleState.dispose);

      // Default lamp is ON. Schedule countdown to turn OFF after 10 seconds.
      final start = DateTime(2026, 12, 30, 12, 0, 0);
      final timer = scheduleState.startCountdown(
        deviceId: 'dev-living-lamp',
        duration: const Duration(seconds: 10),
        targetIsOn: false,
        now: start,
      );

      expect(scheduleState.countdownTimers.length, 1);
      expect(timer.formattedRemaining(start), '00:10');

      // Halfway through: still active.
      final midRun =
          scheduleState.tickCountdowns(start.add(const Duration(seconds: 5)));
      expect(midRun, 0);
      expect(deviceState.deviceById('dev-living-lamp')?.isOn, isTrue);

      // Expired: executes and clears timer + records activity log.
      final doneRun =
          scheduleState.tickCountdowns(start.add(const Duration(seconds: 10)));
      expect(doneRun, 1);
      expect(scheduleState.countdownTimers, isEmpty);
      expect(deviceState.deviceById('dev-living-lamp')?.isOn, isFalse);
      expect(
        deviceState.logs.first.actionSummary.contains('Timer Hitung Mundur'),
        isTrue,
      );

      // Cancel and prune tests.
      final cancellable = scheduleState.startCountdown(
        deviceId: 'dev-living-lamp',
        duration: const Duration(minutes: 15),
        targetIsOn: true,
        now: start,
      );
      scheduleState.cancelCountdown(cancellable.id);
      expect(scheduleState.countdownTimers, isEmpty);

      scheduleState.startCountdown(
        deviceId: 'dev-living-lamp',
        duration: const Duration(minutes: 30),
        targetIsOn: true,
        now: start,
      );
      scheduleState.pruneDeletedDevice('dev-living-lamp');
      expect(scheduleState.countdownTimers, isEmpty);
    });
  });

  group('Widget smoke tests', () {
    testWidgets('Auth screen enters Demo Mode dashboard cleanly',
        (tester) async {
      final appState = JarvisAppState(enableScheduleTimer: false);
      addTearDown(appState.dispose);

      await tester.pumpWidget(JarvisApp(appState: appState));
      expect(find.text('J.A.R.V.I.S'), findsOneWidget);
      expect(find.text('Masuk Mode Demo'), findsOneWidget);

      await tester.tap(find.text('Masuk Mode Demo'));
      await tester.pumpAndSettle();

      expect(find.text('Quick Scenes'), findsOneWidget);
      expect(find.text('Perangkat Rumah'), findsOneWidget);
      expect(find.text('Beranda'), findsOneWidget);
      expect(find.text('Jadwal'), findsOneWidget);
      expect(find.text('Energi'), findsOneWidget);
      expect(find.text('Profil'), findsOneWidget);
    });

    testWidgets('Auth screen switches to Create Account cleanly',
        (tester) async {
      final appState = JarvisAppState(enableScheduleTimer: false);
      addTearDown(appState.dispose);

      await tester.pumpWidget(JarvisApp(appState: appState));
      await tester.tap(find.text('Daftar').last);
      await tester.pumpAndSettle();

      expect(find.text('Buat Akun'), findsOneWidget);
      expect(find.text('Nama Lengkap'), findsOneWidget);
      expect(find.byType(Checkbox), findsOneWidget);

      await tester.tap(find.byType(Checkbox));
      await tester.pump();
      expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isTrue);
    });

    testWidgets('Notifications sheet switches period tabs cleanly',
        (tester) async {
      final appState = JarvisAppState(enableScheduleTimer: false);
      addTearDown(appState.dispose);

      await tester.pumpWidget(JarvisApp(appState: appState));
      await tester.tap(find.text('Masuk Mode Demo'));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.notifications_rounded));
      await tester.pumpAndSettle();

      expect(find.text('Hari Ini'), findsOneWidget);
      expect(find.text('Minggu Ini'), findsOneWidget);
      expect(find.text('Sebelumnya'), findsOneWidget);
      expect(find.text('Sinyal Wi-Fi Lemah'), findsOneWidget);

      await tester.tap(find.text('Minggu Ini'));
      await tester.pumpAndSettle();
      expect(find.text('Ringkasan Energi Mingguan'), findsOneWidget);

      await tester.tap(find.text('Sebelumnya'));
      await tester.pumpAndSettle();
      expect(find.text('Evaluasi Awal Rumah'), findsOneWidget);
    });

    testWidgets('Profile tab renders grouped Permission and Access cards',
        (tester) async {
      final appState = JarvisAppState(enableScheduleTimer: false);
      addTearDown(appState.dispose);

      await tester.pumpWidget(JarvisApp(appState: appState));
      await tester.tap(find.text('Masuk Mode Demo'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Profil'));
      await tester.pumpAndSettle();

      expect(find.text('Edit Profil'), findsOneWidget);
      expect(find.text('Izin'), findsOneWidget);
      expect(find.text('Akses'), findsOneWidget);
      expect(find.text('Kelola Rumah'), findsOneWidget);
      expect(find.text('Ruangan & Perangkat'), findsOneWidget);
    });

    testWidgets('Profile permission toggles affect Home, Notifications, and logs',
        (tester) async {
      final appState = JarvisAppState(enableScheduleTimer: false);
      addTearDown(appState.dispose);

      await tester.pumpWidget(JarvisApp(appState: appState));
      await tester.tap(find.text('Masuk Mode Demo'));
      await tester.pumpAndSettle();

      // Disable Home Management, enable Remote Access, disable Notifications.
      appState.homeProfileState.setHomeManagementEnabled(false);
      appState.homeProfileState.setRemoteAccessEnabled(true);
      appState.homeProfileState.setNotificationsEnabled(false);
      await tester.pumpAndSettle();

      expect(find.text('Terkunci'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.notifications_rounded));
      await tester.pumpAndSettle();
      expect(find.text('Koneksi: Jarak Jauh'), findsOneWidget);
      expect(find.text('Notifikasi dimatikan'), findsOneWidget);

      // Remote access toggle logs with (Jarak Jauh) label.
      appState.deviceState.toggleDevice(
        'dev-living-tv',
        sourceLabel: appState.homeProfileState.remoteAccessEnabled
            ? 'Jarak Jauh'
            : null,
      );
      expect(
        appState.deviceState.logs.first.actionSummary.contains('Jarak Jauh'),
        isTrue,
      );
    });

    testWidgets('Toggling theme updates MaterialApp mode', (tester) async {
      final appState = JarvisAppState(enableScheduleTimer: false);
      addTearDown(appState.dispose);

      await tester.pumpWidget(JarvisApp(appState: appState));
      final beforeDark = appState.themeState.isDarkMode;

      await tester.tap(find.byIcon(Icons.dark_mode_outlined));
      await tester.pumpAndSettle();

      expect(appState.themeState.isDarkMode, !beforeDark);
    });
  });
}
