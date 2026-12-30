# J.A.R.V.I.S Smart Home (UAS Pemrograman Mobile - Semester 5)

**Nama:** Muhammad Daffa Aulia Syahrul (`41824010013`)  
**Dosen Pengampu:** Abdi Wahab S.Kom., MT  
**Mata Kuliah:** W182500033 - Pemrograman Mobile (Gasal 2026-2027, Sistem Informasi, Universitas Mercu Buana)

Aplikasi mobile simulasi kontrol *smart home* dan monitoring energi berbasis **Flutter SDK** dengan **state management ringan** (`ChangeNotifier` + `ListenableBuilder` + `Listenable.merge`, 0 package state management eksternal) dan tipografi **DM Sans** (offline di `assets/fonts/`).

## Menjalankan di Android Studio / Terminal
```bash
flutter pub get
flutter run                # Emulator / perangkat Android
flutter run -d chrome      # Preview di browser
```

## Verifikasi Kode & Tes
```bash
flutter analyze            # 0 issues
flutter test               # 17/17 passed
```

## Dokumentasi Lengkap
- Laporan UAS lengkap: [DOKUMENTASI_UAS.md](./DOKUMENTASI_UAS.md)
- Fitur utama: Auth minimalis + Mode Demo, Onboarding 3 langkah (5 kriteria kompatibilitas termasuk PLN minimal 1300 VA & 5 ruangan target), Beranda hero cuaca & kartu biru/putih, Dial Detail Perangkat + **Timer Hitung Mundur**, Perangkat Terhubung, Jadwal Otomatis + *Uji Sekarang*, Grafik Energi Interaktif + Log Aktivitas, Notifikasi 3-tab, dan Profil + 3 izin global (`Kelola Rumah`, `Akses Jarak Jauh`, `Notifikasi`).
