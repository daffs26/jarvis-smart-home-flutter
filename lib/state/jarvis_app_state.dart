import 'device_state.dart';
import 'home_profile_state.dart';
import 'schedule_state.dart';
import 'theme_state.dart';

/// Wadah komposisi seluruh state controller aplikasi J.A.R.V.I.S.
/// Memudahkan injeksi dependensi tanpa package pihak ketiga.
class JarvisAppState {
  JarvisAppState({bool enableScheduleTimer = true}) {
    themeState = ThemeState();
    homeProfileState = HomeProfileState();
    deviceState = DeviceState();
    scheduleState = ScheduleState(
      deviceState: deviceState,
      enableAutoTimer: enableScheduleTimer,
    );
  }

  late final ThemeState themeState;
  late final HomeProfileState homeProfileState;
  late final DeviceState deviceState;
  late final ScheduleState scheduleState;

  /// Reset seluruh data simulasi (perangkat, jadwal, profil, dan tema).
  void resetAllData() {
    homeProfileState.resetToDemoDefaults();
    deviceState.resetDefaults();
    scheduleState.resetDefaults();
  }

  void dispose() {
    themeState.dispose();
    homeProfileState.dispose();
    deviceState.dispose();
    scheduleState.dispose();
  }
}
