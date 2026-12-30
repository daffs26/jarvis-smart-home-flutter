import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/default_seed.dart';
import '../models/smart_home_models.dart';
import 'device_state.dart';

/// State controller untuk CRUD jadwal otomatis (automation/schedule)
/// dan timer hitung mundur (countdown) per perangkat.
/// Terhubung langsung ke DeviceState agar jadwal/timer yang terpicu atau diuji
/// otomatis memperbarui status perangkat, total Watt, dan log aktivitas.
class ScheduleState extends ChangeNotifier {
  ScheduleState({
    required this._deviceState,
    this._enableAutoTimer = true,
  }) : _schedules = List<SmartSchedule>.from(DefaultSeed.schedules()) {
    if (_enableAutoTimer) {
      // Mengecek jadwal aktif setiap 30 detik selama aplikasi terbuka.
      _timer = Timer.periodic(
        const Duration(seconds: 30),
        (_) => checkDueSchedules(DateTime.now()),
      );
    }
  }

  final DeviceState _deviceState;
  final bool _enableAutoTimer;
  List<SmartSchedule> _schedules;
  final List<CountdownTimer> _countdownTimers = [];
  Timer? _timer;
  Timer? _countdownTicker;

  List<SmartSchedule> get schedules {
    final sorted = [..._schedules];
    sorted.sort((a, b) {
      final aMinutes = a.hour * 60 + a.minute;
      final bMinutes = b.hour * 60 + b.minute;
      return aMinutes.compareTo(bMinutes);
    });
    return sorted;
  }

  List<CountdownTimer> get countdownTimers {
    final sorted = [..._countdownTimers];
    sorted.sort((a, b) => a.expiresAt.compareTo(b.expiresAt));
    return sorted;
  }

  int get enabledCount => _schedules.where((s) => s.isEnabled).length;

  CountdownTimer? activeCountdownForDevice(String deviceId) {
    for (final timer in _countdownTimers) {
      if (timer.deviceId == deviceId) return timer;
    }
    return null;
  }

  /// Memulai timer hitung mundur untuk satu perangkat (mengganti timer lama
  /// bila perangkat tersebut sudah punya countdown aktif).
  CountdownTimer startCountdown({
    required String deviceId,
    required Duration duration,
    required bool targetIsOn,
    DateTime? now,
  }) {
    final current = now ?? DateTime.now();
    _countdownTimers.removeWhere((t) => t.deviceId == deviceId);
    final timer = CountdownTimer(
      id: 'cnt-${current.microsecondsSinceEpoch}',
      deviceId: deviceId,
      targetIsOn: targetIsOn,
      totalDuration: duration,
      expiresAt: current.add(duration),
    );
    _countdownTimers.add(timer);
    _ensureCountdownTicker();
    notifyListeners();
    return timer;
  }

  void cancelCountdown(String timerId) {
    final before = _countdownTimers.length;
    _countdownTimers.removeWhere((t) => t.id == timerId);
    if (_countdownTimers.length != before) {
      _stopTickerIfEmpty();
      notifyListeners();
    }
  }

  void cancelCountdownForDevice(String deviceId) {
    final before = _countdownTimers.length;
    _countdownTimers.removeWhere((t) => t.deviceId == deviceId);
    if (_countdownTimers.length != before) {
      _stopTickerIfEmpty();
      notifyListeners();
    }
  }

  /// Mengecek seluruh countdown aktif; yang sudah habis otomatis mengeksekusi
  /// aksi pada DeviceState dan mencatat ke Log Aktivitas.
  int tickCountdowns(DateTime now) {
    if (_countdownTimers.isEmpty) return 0;

    final expired = _countdownTimers
        .where((t) => !t.expiresAt.isAfter(now))
        .toList(growable: false);

    for (final timer in expired) {
      _deviceState.setDevicePower(
        timer.deviceId,
        timer.targetIsOn,
        source: TriggerSource.schedule,
        sourceLabel: 'Timer Hitung Mundur',
      );
      _countdownTimers.removeWhere((t) => t.id == timer.id);
    }

    _stopTickerIfEmpty();
    notifyListeners();
    return expired.length;
  }

  void _ensureCountdownTicker() {
    if (!_enableAutoTimer || _countdownTicker != null) return;
    _countdownTicker = Timer.periodic(
      const Duration(seconds: 1),
      (_) => tickCountdowns(DateTime.now()),
    );
  }

  void _stopTickerIfEmpty() {
    if (_countdownTimers.isEmpty) {
      _countdownTicker?.cancel();
      _countdownTicker = null;
    }
  }

  /// Menambah jadwal otomatis baru.
  String? addSchedule({
    required String title,
    required int hour,
    required int minute,
    required List<int> activeDays,
    required ScheduleTargetType targetType,
    String? deviceId,
    String? sceneId,
    required bool targetIsOn,
  }) {
    final trimmed = title.trim();
    if (trimmed.length < 3) return 'Nama jadwal minimal 3 karakter.';
    if (activeDays.isEmpty) return 'Pilih minimal 1 hari aktif.';
    if (targetType == ScheduleTargetType.device && deviceId == null) {
      return 'Pilih perangkat target.';
    }
    if (targetType == ScheduleTargetType.scene && sceneId == null) {
      return 'Pilih mode (scene) target.';
    }

    _schedules.add(
      SmartSchedule(
        id: 'sch-${DateTime.now().millisecondsSinceEpoch}',
        title: trimmed,
        hour: hour,
        minute: minute,
        activeDays: [...activeDays]..sort(),
        targetType: targetType,
        deviceId: deviceId,
        sceneId: sceneId,
        targetIsOn: targetIsOn,
        isEnabled: true,
      ),
    );
    notifyListeners();
    return null;
  }

  void updateSchedule(SmartSchedule updated) {
    final index = _schedules.indexWhere((s) => s.id == updated.id);
    if (index == -1) return;
    _schedules[index] = updated;
    notifyListeners();
  }

  void toggleSchedule(String id) {
    final index = _schedules.indexWhere((s) => s.id == id);
    if (index == -1) return;
    final current = _schedules[index];
    _schedules[index] = current.copyWith(isEnabled: !current.isEnabled);
    notifyListeners();
  }

  void deleteSchedule(String id) {
    _schedules.removeWhere((s) => s.id == id);
    notifyListeners();
  }

  /// Hapus jadwal dan countdown yang merujuk ke perangkat yang sudah dihapus.
  void pruneDeletedDevice(String deviceId) {
    final beforeSchedules = _schedules.length;
    final beforeCountdowns = _countdownTimers.length;
    _schedules.removeWhere(
      (s) => s.targetType == ScheduleTargetType.device && s.deviceId == deviceId,
    );
    _countdownTimers.removeWhere((t) => t.deviceId == deviceId);
    _stopTickerIfEmpty();
    if (_schedules.length != beforeSchedules ||
        _countdownTimers.length != beforeCountdowns) {
      notifyListeners();
    }
  }

  /// Tombol "Uji Sekarang" agar jadwal dapat didemokan tanpa menunggu jam aslinya.
  bool triggerNow(String scheduleId) {
    final index = _schedules.indexWhere((s) => s.id == scheduleId);
    if (index == -1) return false;
    _executeSchedule(index, DateTime.now(), isManualTest: true);
    return true;
  }

  /// Mengecek apakah ada jadwal aktif yang cocok dengan jam dan hari saat ini.
  int checkDueSchedules(DateTime now) {
    int triggered = 0;
    for (int i = 0; i < _schedules.length; i++) {
      final schedule = _schedules[i];
      if (!schedule.isEnabled) continue;
      if (!schedule.activeDays.contains(now.weekday)) continue;
      if (schedule.hour != now.hour || schedule.minute != now.minute) continue;

      final last = schedule.lastTriggeredAt;
      final alreadyRanThisMinute = last != null &&
          last.year == now.year &&
          last.month == now.month &&
          last.day == now.day &&
          last.hour == now.hour &&
          last.minute == now.minute;
      if (alreadyRanThisMinute) continue;

      _executeSchedule(i, now, isManualTest: false);
      triggered++;
    }
    return triggered;
  }

  void _executeSchedule(int index, DateTime now, {required bool isManualTest}) {
    final schedule = _schedules[index];
    final sourceLabel = isManualTest
        ? 'Uji Jadwal: ${schedule.title}'
        : 'Jadwal: ${schedule.title}';

    if (schedule.targetType == ScheduleTargetType.scene &&
        schedule.sceneId != null) {
      _deviceState.activateScene(
        schedule.sceneId!,
        source: TriggerSource.schedule,
        sourceLabel: sourceLabel,
      );
    } else if (schedule.targetType == ScheduleTargetType.device &&
        schedule.deviceId != null) {
      _deviceState.setDevicePower(
        schedule.deviceId!,
        schedule.targetIsOn,
        source: TriggerSource.schedule,
        sourceLabel: sourceLabel,
      );
    }

    _schedules[index] = schedule.copyWith(lastTriggeredAt: now);
    notifyListeners();
  }

  void resetDefaults() {
    _schedules = List<SmartSchedule>.from(DefaultSeed.schedules());
    _countdownTimers.clear();
    _stopTickerIfEmpty();
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _countdownTicker?.cancel();
    super.dispose();
  }
}
