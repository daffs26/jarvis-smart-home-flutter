# Laporan Projek UAS: J.A.R.V.I.S Smart Home

**Nama Mahasiswa:** Muhammad Daffa Aulia Syahrul  
**NIM:** 41824010013  
**Dosen Pengampu:** Abdi Wahab S.Kom., MT  
**Mata Kuliah:** W182500033 - Pemrograman Mobile (3 SKS, Semester 5 / Gasal 2026-2027)  
**Institusi:** Universitas Mercu Buana, Fakultas Ilmu Komputer, Program Studi Sistem Informasi  
**Batas Pengumpulan:** 13 Januari 2027 pukul 23:59  
**Platform:** Android Studio (Flutter SDK 3.47.4 / Dart 3.13.3) dan Web  
**State Management:** `ChangeNotifier` + `ListenableBuilder` + `Listenable.merge` (0 package state management eksternal)  
**Tipografi:** DM Sans (bundel offline di `assets/fonts/`, lisensi open-source OFL)

---

## 1. Gambaran Umum Aplikasi

**J.A.R.V.I.S** adalah aplikasi mobile simulasi kontrol *smart home* dan pemantauan energi listrik rumah tangga. Projek ini dirancang untuk memenuhi kriteria UAS Pemrograman Mobile dengan fokus utama pada penerapan **state management** yang ringan, cepat, terstruktur, dan tanpa dependensi eksternal berlebih.

Alur kerja utama aplikasi disusun dari hulu ke hilir sesuai kondisi kelistrikan dan jaringan rumah di Indonesia:
1. **Akses Akun & Demo Cepat**: Login, Buat Akun, atau *Masuk Mode Demo* satu ketukan.
2. **Evaluasi Kelayakan Rumah (Onboarding 3 Langkah)**: Memvalidasi 5 syarat kompatibilitas rumah sebelum masuk ke kontrol harian.
3. **Kontrol Harian & Otomasi**: Kontrol cepat 11 perangkat di 5 ruangan target, *Quick Scenes*, dial kontrol detail, jadwal harian, *Timer Hitung Mundur*, pemantauan energi, notifikasi 3-tab, dan pengaturan izin global di tab Profil.

> **Catatan Simulasi:** Aplikasi berjalan 100% secara lokal tanpa koneksi ke hardware IoT fisik maupun server eksternal, sehingga ringan, aman diuji, dan langsung berjalan baik di Android Studio maupun peramban web.

---

## 2. Daftar Fitur Lengkap

### A. Halaman Masuk & Buat Akun (`auth_screen.dart`)
- Desain minimalis bersih tanpa kotak kartu berat dengan palet Cobalt Blue (`#2B6FF0`) + Deep Navy Slate (`#24324B`) di mode terang dan Deep Slate (`#020617`) di mode gelap.
- Form label di atas input (`Nama Lengkap` pada mode daftar, `Email`, `Password` dengan tombol tampil/sembunyikan).
- Checkbox **Syarat & Ketentuan** (mode daftar) yang membuka bottom sheet ringkas, serta tautan **Lupa Password?** (mode masuk).
- Validasi email, panjang nama, dan panjang password dengan umpan balik *inline* (`StatusBanner`).
- Divider & 3 tombol login sosial simulasi (Apple, Google `CustomPainter`, Facebook) serta tombol pill **Masuk Mode Demo** untuk pengujian cepat.
- Toggle tema terang/gelap di pojok kanan atas.

### B. Wizard Evaluasi Kompatibilitas Rumah (`onboarding_screen.dart`)
- **Langkah 1 (Profil Rumah & Daya PLN)**: Nama rumah, tipe hunian (*Rumah*, *Apartemen*, *Kost*), kapasitas PLN (`900 VA`, `1300 VA`, `2200 VA`, `3500+ VA`).
- **Langkah 2 (Wi-Fi & Smart Switch)**: Ketersediaan Wi-Fi `2.4 GHz`, checklist sinyal di **5 ruangan target**, dan status instalasi *Smart Switch*.
- **Langkah 3 (Elektronik & Hasil Evaluasi)**: Estimasi beban awal dan status otomatis: **Kompatibel Penuh**, **Kompatibel Sebagian**, atau **Belum Kompatibel (Mode Simulasi)** lengkap dengan rekomendasi teknis.

### C. Tab 1: Beranda (`home_tab.dart`)
- **Hero Panel Cuaca & Informasi Umum** menyatu sampai tepi atas layar: ikon awan hujan amber (`CustomPainter`), tanggal, status `Berawan`, tombol lonceng biru dengan titik indikator peringatan dinamis (aktif bila `notificationsEnabled` hidup dan ada warning daya/Wi-Fi), serta 3 kolom informasi (`Hujan`, `Suhu Dalam` yang mengikuti rata-rata suhu AC aktif, dan `Suhu Luar`).
- **Tab Filter Ruangan Bertitik**: *Semua*, *Ruang Tamu*, *Teras*, *Parkiran / Garasi*, *Kamar Tidur*, *Gudang* dengan indikator titik navy di bawah tab aktif dan ikon sinyal lemah bila ruangan belum terjangkau Wi-Fi.
- **Grid Kartu Perangkat 2 Kolom (3 Kolom Layar Lebar)**:
  - Kartu **aktif** berwarna biru solid (`#2B6FF0`) dengan ikon outline putih (`_BulbRaysIcon` khusus lampu) dan toggle kapsul putih di kanan.
  - Kartu **nonaktif** berwarna putih bersih dengan bayangan lembut dan toggle kapsul biru di kiri.
  - Dua baris teks ringkas: nama perangkat dan status/ruangan/Watt.
- **Perangkat Rumah & Pairing**: Menampilkan ringkasan alat aktif, total daya terhadap kapasitas PLN, serta tombol `+ Pairing` (otomatis berubah menjadi **`Terkunci`** bila izin *Kelola Rumah* dimatikan di tab Profil).
- **Quick Scenes**: *Home*, *Sleep*, *Away*, dan *Focus* untuk mengubah banyak perangkat sekaligus dalam 1 ketukan.
- **Banner Biru Akses Cepat Perangkat**: Membuka halaman *Perangkat Terhubung*.

### D. Layar Detail Perangkat & Timer Hitung Mundur (`device_detail_sheet.dart`)
- Halaman penuh `DeviceDetailScreen` dengan tombol `<`, judul perangkat, dan toggle cepat di kanan atas.
- **Carousel Perangkat Seruangan**: Menampilkan perangkat sebelum/aktif/sesudah beserta estimasi `kWh/hari`.
- **Radial Dial Interaktif (`CustomPaint`)**: Dapat digeser langsung untuk mengatur kecerahan lampu (`10% - 100%`), suhu AC (`16°C - 30°C`), atau kecepatan kipas (`Lv 1 - Lv 3`), dilengkapi kontrol aksesibilitas (slider / tombol `+/-` / segmented level) dan dialog konfirmasi keamanan untuk *Smart Lock*.
- **3 Kartu Aksi Biru**:
  1. **Preset / Mode / Keamanan**: Ubah preset kecerahan, mode AC (*Cool / Eco / Fan*), level kipas, atau kunci pintu.
  2. **Timer & Jadwal**: Membuka bottom sheet 2 mode:
     - **Hitung Mundur (`CountdownTimer`)**: Preset `10 dtk (Demo)`, `15 mnt`, `30 mnt`, `1 jam`, `2 jam` dengan aksi otomatis default kebalikan status perangkat. Saat berjalan, sisa waktu live tampil di kartu biru dan banner bawah dial lengkap dengan tombol `Batal`.
     - **Jam Tetap**: Menambah jadwal harian langsung untuk perangkat tersebut.
  3. **Edit Info**: Ubah nama, ruangan, daya nominal, atau hapus perangkat (otomatis terkunci bila izin *Kelola Rumah* nonaktif).

### E. Layar Perangkat Terhubung (`connected_devices_screen.dart`)
- Strip filter kategori ikon kotak bulat (*Semua, Lampu, AC, Kipas, TV, Kunci, CCTV, Exhaust*).
- Daftar perangkat terkelompok dengan **badge vertikal biru** berisi ikon kategori dan jumlah unit, daftar chip ruangan, serta **toggle grup per kategori** (disertai konfirmasi khusus untuk *Smart Lock*).
- Tombol `+` di kanan atas untuk *Pairing* perangkat baru (ikut terkunci saat izin *Kelola Rumah* dimatikan).

### F. Tab 2: Jadwal Otomatis (`schedule_tab.dart`)
- Banner ringkasan jumlah **jadwal aktif** dan **timer hitung mundur aktif**.
- Seksi **Timer Hitung Mundur Aktif** (muncul otomatis saat ada countdown berjalan): menampilkan sisa waktu live, progress bar, target aksi, dan tombol `Batal` meski pengguna sudah berpindah tab.
- CRUD penuh jadwal harian (tambah, edit, toggle aktif/nonaktif, hapus) dengan pilihan jam (`TimePicker`), hari aktif (`Sen - Min`), dan target (*Perangkat* atau *Mode/Scene*).
- Pemeriksaan otomatis tiap 30 detik (dengan pencegahan eksekusi ganda pada menit yang sama) serta tombol **Uji Sekarang** untuk demonstrasi instan.

### G. Tab 3: Penggunaan Listrik & Log Aktivitas (`energy_tab.dart`)
- Tab periode **Hari Ini**, **Minggu**, dan **Bulan** dengan garis bawah biru.
- **Grafik Batang Vertikal Interaktif** (murni widget Flutter, tanpa library chart eksternal) dengan pil tooltip biru di atas batang yang dipilih.
- Dua kartu metrik berdampingan: **Biaya Listrik** (kartu biru solid) dan **Pemakaian kWh** (kartu putih).
- Tombol **Lihat Semua Perangkat** menuju halaman *Perangkat Terhubung*.
- Progress bar beban kapasitas PLN saat ini, distribusi daya 5 ruangan target (`RoomEnergyBars`), daftar perangkat paling boros, serta **Log Aktivitas Otomatis** dengan filter (*Semua, Manual, Scene, Jadwal, Sistem*) dan tombol *Bersihkan*.

### H. Bottom Sheet Notifikasi 3-Tab (`notifications_sheet.dart`)
- Segmented tab bar: **Hari Ini**, **Minggu Ini**, dan **Sebelumnya**.
- Menampilkan chip status koneksi live (`Koneksi: Lokal (Wi-Fi)` atau `Koneksi: Jarak Jauh`) dan indikator bila notifikasi dimatikan di tab Profil.
- Feed notifikasi bersih berikon lingkaran outline, titik indikator warna status, waktu relatif, dan penebalan angka penting (`Text.rich`).
- item *Sinyal Wi-Fi Lemah* dilengkapi tautan langsung *Perbarui Kompatibilitas*.

### I. Tab 4: Profil & Izin Global (`profile_tab.dart`)
- Avatar bulat berinisial (100% offline), nama pengguna, ringkasan rumah/PLN/mode koneksi, dan tombol biru **Edit Profil** (terhubung ke `HomeProfileState.updateProfile()`).
- **Kartu Grup `Izin` (terhubung langsung ke state global)**:
  - **Kelola Rumah**: Mengaktifkan/mengunci aksi *Pairing*, *Edit Info*, dan *Hapus* di Beranda, Perangkat Terhubung, dan Detail Perangkat.
  - **Akses Jarak Jauh**: Mengganti mode koneksi simulasi (`Lokal (Wi-Fi)` / `Jarak Jauh`) dan menandai log aktivitas perangkat & Quick Scene dengan label `(Jarak Jauh)`.
  - **Notifikasi**: Menampilkan/menyembunyikan badge peringatan di lonceng Beranda, menahan SnackBar non-esensial, dan menampilkan status di sheet Notifikasi.
  - **Mode Gelap**: Mengubah tema seluruh aplikasi secara global via `ThemeState`.
- **Kartu Grup `Akses`**: *Ruangan & Perangkat*, *Kompatibilitas Rumah*, *Layanan & Keamanan Alat* (daftar alat berisiko tinggi seperti kulkas, setrika/oven/rice cooker, pompa air/water heater), *Reset Data Default*, dan *Keluar Akun*.

---

## 3. Lima Kriteria Kompatibilitas Rumah

| No | Kriteria | Aturan Validasi |
| :-: | :--- | :--- |
| 1 | **Kapasitas Daya PLN** | Minimal **1300 VA**. Nilai `900 VA` berstatus *Belum Kompatibel*. Batas aman otomatis = `80% * VA` (misal `1300 VA` = `1040 W`). |
| 2 | **Jaringan Wi-Fi 2.4 GHz** | Wajib tersedia agar perangkat smart home dapat terhubung ke router. |
| 3 | **Sinyal di 5 Ruangan Target** | Dievaluasi per ruangan (*Ruang Tamu, Teras, Parkiran / Garasi, Kamar Tidur, Gudang*). |
| 4 | **Kesiapan Smart Switch** | Pilihan: *Tersedia Kabel Netral*, *Pakai Tipe No-Neutral*, atau *Belum Terpasang*. |
| 5 | **Elektronik Terintegrasi** | Memisahkan alat aman (*Smart Switch, Smart Plug, IR Blaster, Wi-Fi*) dari alat berisiko tinggi. |

---

## 4. Arsitektur State Management (Bobot 40%)

Project menggunakan **`ChangeNotifier` + `ListenableBuilder` + `Listenable.merge`** bawaan resmi Flutter SDK (0 package state management eksternal):
- **Ringan & Cepat**: Tidak menambah beban dependensi maupun ukuran build.
- **Rebuild Tertarget**: Setiap bagian layar hanya mendengarkan controller yang relevan.
- **Separation of Concerns**: Seluruh logika bisnis, validasi, kalkulasi energi, dan timer terpisah di `lib/state/`.

| File (`lib/state/`) | Tanggung Jawab |
| :--- | :--- |
| `theme_state.dart` | Menyimpan dan mengubah mode terang / gelap secara global. |
| `home_profile_state.dart` | Autentikasi, mode demo, profil rumah/PLN, 5 ruangan target, evaluasi kompatibilitas, `updateProfile()`, serta 3 izin global (`homeManagementEnabled`, `remoteAccessEnabled`, `notificationsEnabled`). |
| `device_state.dart` | CRUD perangkat, pairing & validasi kode duplikat, filter ruangan, favorit, Quick Scenes, derived state daya/kWh/biaya/overload, dan log aktivitas (maks. 50 entri). |
| `schedule_state.dart` | CRUD jadwal harian (`Timer.periodic` 30 detik), **CountdownTimer** (`Timer.periodic` 1 detik lazy yang otomatis berhenti saat kosong dan bersih di `dispose()`), serta eksekusi otomatis ke `DeviceState`. |
| `jarvis_app_state.dart` | Wadah komposisi seluruh controller dan aksi `resetAllData()`. |

---

## 5. Struktur Folder Project

```text
uas_smarthome/
├── android/                            # Konfigurasi native Android Studio
├── web/                                # Konfigurasi web preview
├── assets/fonts/                       # Font lokal DM Sans (400, 500, 600, 700, 800)
├── lib/
│   ├── main.dart                       # Entry point & routing reaktif
│   ├── theme/app_theme.dart            # Token warna Cobalt/Slate, DM Sans, shadows, FormatHelper
│   ├── models/smart_home_models.dart   # Model ERD + CountdownTimer
│   ├── data/default_seed.dart          # Data awal 5 ruangan, katalog, 11 alat, 4 scene, 3 jadwal
│   ├── state/                          # ChangeNotifier controllers
│   ├── widgets/                        # SmartToggle, DeviceCard, EnergyBarChart, NotificationsSheet, dll.
│   └── screens/                        # Auth, Onboarding, MainShell, Home, Schedule, Energy, Profile, Detail, Connected, Pairing
├── test/widget_test.dart               # 17 unit & widget tests
├── pubspec.yaml                        # Konfigurasi project & registrasi font DM Sans
├── DOKUMENTASI_UAS.md                  # Laporan projek UAS (file ini)
└── README.md                           # Panduan singkat menjalankan project
```

---

## 6. Hasil Pengujian Otomatis

Seluruh pengujian dan analisis statis telah lolos tanpa error atau warning:
- **`flutter analyze`**: `No issues found!`
- **`flutter test`**: **17 / 17 All tests passed!**
  - Validasi 5 aturan kompatibilitas (`900 VA`, tanpa `2.4 GHz`, parsial, kompatibel penuh).
  - Reaktivitas `DeviceState` (toggle ubah total Watt & log, *Quick Scene* Away, penolakan alat tidak disarankan & kode duplikat, batas aman 80%).
  - Integrasi `ScheduleState` (`triggerNow`, pencegahan eksekusi menit ganda, `pruneDeletedDevice`).
  - Siklus penuh **Countdown Timer** (mulai, setengah jalan, habis otomatis ubah status & log, batal, hapus perangkat).
  - Widget smoke test: *Auth → Demo Mode*, pindah tab *Buat Akun* & `Checkbox`, sheet *Notifikasi* 3-tab, tab *Profil* (`Izin` & `Akses`), sinkronisasi 3 toggle izin global ke *Beranda / Notifikasi / Log*, dan toggle *Dark Mode*.

---

## 7. Cara Menjalankan Project

```bash
flutter pub get
flutter run -d chrome      # Preview web
flutter run                # Emulator / perangkat Android
flutter analyze            # Cek kualitas kode
flutter test               # Jalankan 17 test otomatis
```
