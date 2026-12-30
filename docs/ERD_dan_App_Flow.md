# Blueprint ERD & App Flow: J.A.R.V.I.S Smart Home (UAS)

**Nama Mahasiswa:** Muhammad Daffa Aulia Syahrul (`41824010013`)  
**Dosen Pengampu:** Abdi Wahab S.Kom., MT  
**Mata Kuliah:** W182500033 - Pemrograman Mobile (Semester 5, Universitas Mercu Buana)

Dokumen ini memetakan **struktur data (ERD)**, **alur pengguna (App Flow)**, dan **alur pembaruan state (`ChangeNotifier` + `ListenableBuilder`)** untuk projek UAS Pemrograman Mobile (Semester 5, Universitas Mercu Buana).

> [!NOTE]
> Aplikasi berjalan secara lokal dan ringan (0 package state management eksternal). ERD di bawah berperan sebagai model data konseptual yang dipetakan menjadi class model Dart di `lib/models/smart_home_models.dart` dan dikelola di memori oleh `ChangeNotifier`.

---

## 1. Entity Relationship Diagram (ERD)

```mermaid
erDiagram
    USER ||--o{ HOME_PROFILE : owns
    USER ||--|| APP_SETTINGS : prefers
    HOME_PROFILE ||--o| COMPATIBILITY_CHECK : evaluated_by
    HOME_PROFILE ||--|{ ROOM : contains
    HOME_PROFILE ||--o{ SCENE : configures
    HOME_PROFILE ||--o{ SCHEDULE : manages
    HOME_PROFILE ||--o{ ACTIVITY_LOG : records
    ROOM ||--o{ DEVICE : houses
    DEVICE_CATALOG ||--o{ DEVICE : references
    SCENE ||--|{ SCENE_ACTION : contains
    DEVICE ||--o{ SCENE_ACTION : targeted_by
    DEVICE |o--o{ SCHEDULE : controls
    SCENE |o--o{ SCHEDULE : activates
    DEVICE ||--o{ COUNTDOWN_TIMER : timed_by
    DEVICE |o--o{ ACTIVITY_LOG : logged_for

    USER {
        string id PK
        string name
        string email
        boolean is_demo
        datetime created_at
    }

    APP_SETTINGS {
        string user_id PK, FK
        string theme_mode "light or dark"
        boolean home_management_enabled
        boolean remote_access_enabled
        boolean notifications_enabled
    }

    HOME_PROFILE {
        string id PK
        string user_id FK
        string home_name
        string residence_type "rumah, apartemen, kost"
        int pln_capacity_va "900, 1300, 2200, 3500"
        double safe_watt_limit "80 persen dari VA"
        datetime created_at
    }

    COMPATIBILITY_CHECK {
        string id PK
        string home_id FK
        boolean has_wifi_24ghz
        string smart_switch_status "neutral, no_neutral, none"
        string result_status "compatible, partial, incompatible"
        string recommendations
        datetime checked_at
    }

    ROOM {
        string id PK
        string home_id FK
        string name "Ruang Tamu, Teras, Garasi, Kamar, Gudang"
        boolean wifi_signal_ok
        string smart_switch_ready "ready, optional, missing"
    }

    DEVICE_CATALOG {
        string id PK
        string category "lamp, ac, fan, tv, smart_lock, cctv, exhaust"
        string integration_method "smart_switch, smart_plug, ir_blaster, native_wifi"
        double default_watt
        boolean is_recommended_auto
        string safety_note
    }

    DEVICE {
        string id PK
        string room_id FK
        string catalog_id FK
        string pairing_code
        string name
        boolean is_on
        boolean is_favorite
        double watt
        int brightness "10 sampai 100, khusus lampu"
        int temperature_c "16 sampai 30, khusus AC"
        string ac_mode "cool, eco, fan"
        int fan_speed "1 sampai 3, khusus kipas"
        boolean is_locked "khusus smart lock"
        datetime updated_at
    }

    SCENE {
        string id PK
        string home_id FK
        string name "Home, Sleep, Away, Focus"
        string description
    }

    SCENE_ACTION {
        string id PK
        string scene_id FK
        string device_id FK
        boolean target_is_on
        int target_brightness
        int target_temperature_c
        boolean target_is_locked
    }

    SCHEDULE {
        string id PK
        string home_id FK
        string title
        string time_hhmm "format 24 jam"
        string active_days "Sen-Min"
        string target_type "device or scene"
        string device_id FK "nullable"
        string scene_id FK "nullable"
        boolean target_is_on
        boolean is_enabled
        datetime last_triggered_at
    }

    COUNTDOWN_TIMER {
        string id PK
        string device_id FK
        boolean target_is_on
        int total_duration_sec
        datetime expires_at
    }

    ACTIVITY_LOG {
        string id PK
        string device_id FK "nullable"
        string action_summary
        string trigger_source "manual, scene, schedule, system"
        datetime timestamp
    }
```

### Pemetaan ERD ke State Controller (`lib/state/`)

| State Controller (`ChangeNotifier`) | Entitas ERD yang Dikelola |
| :--- | :--- |
| `ThemeState` | `APP_SETTINGS.theme_mode` |
| `HomeProfileState` | `USER`, `HOME_PROFILE`, `COMPATIBILITY_CHECK`, `ROOM`, dan 3 izin global (`home_management_enabled`, `remote_access_enabled`, `notifications_enabled`) |
| `DeviceState` | `DEVICE_CATALOG`, `DEVICE`, `SCENE`, `SCENE_ACTION`, `ACTIVITY_LOG` |
| `ScheduleState` | `SCHEDULE`, `COUNTDOWN_TIMER` (terhubung ke `DeviceState` saat jadwal/timer terpicu) |

---

## 2. App Flow (Alur Pengguna Lengkap)

```mermaid
flowchart TD
    Start(["Buka Aplikasi"]) --> CheckSession{"Ada sesi aktif?"}
    CheckSession -- Ya --> MainShell["Main Shell (4 Tab Utama)"]
    CheckSession -- Tidak --> Auth["AuthScreen: Masuk / Buat Akun"]

    Auth --> DemoBtn["Masuk Mode Demo"]
    Auth --> SubmitAuth["Submit Daftar / Login"]

    DemoBtn --> MainShell
    SubmitAuth --> HasProfile{"Sudah setup rumah?"}
    HasProfile -- Ya --> MainShell
    HasProfile -- Tidak --> Step1["Onboarding 1: Profil Rumah & PLN"]

    Step1 --> Step2["Onboarding 2: Wi-Fi 2.4 GHz, 5 Ruangan & Smart Switch"]
    Step2 --> Step3["Onboarding 3: Elektronik & Hasil Kompatibilitas"]
    Step3 --> MainShell

    MainShell --> TabHome["Tab 1: Beranda (Hero Cuaca + Grid 2x2)"]
    MainShell --> TabSchedule["Tab 2: Jadwal & Timer Aktif"]
    MainShell --> TabEnergy["Tab 3: Penggunaan Listrik & Log"]
    MainShell --> TabProfile["Tab 4: Profil & Izin Global"]

    TabHome --> NotifSheet["Sheet Notifikasi 3-Tab"]
    TabHome --> Connected["Perangkat Terhubung (Kategori)"]
    TabHome --> OpenDetail["DeviceDetailScreen (Dial + 3 Kartu Biru)"]
    OpenDetail --> Countdown["Timer Hitung Mundur / Jadwal Cepat"]
    OpenDetail --> EditDevice["Edit / Hapus (Terkunci jika Kelola Rumah OFF)"]
    TabProfile --> TogglePerm["Toggle Kelola Rumah / Akses Jarak Jauh / Notifikasi / Mode Gelap"]
    TabProfile --> Logout["Keluar Akun"]
    Logout --> Auth
```
