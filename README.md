# Holder AI — wadah semua akun AI Bibul di satu APK

**Status: kode v1 selesai + terverifikasi (`flutter analyze` bersih,
`flutter test` 13/13 lolos). APK belum jadi — build di VM gagal karena
izin koneksi TCP tidak dijawab tepat waktu (lihat BUILD-REPORT.md).**

## Apa ini

Satu APK Android yang menampung semua akun AI Bibul — Muse, ChatGPT,
Claude, DeepSeek, bebas. 1 akun = 1 tugas. Bibul login sekali per akun
di dalam aplikasi, sesi tersimpan, ganti akun tinggal ketuk kartunya.

**Jujur: APK ini WADAH, bukan otak.** AI-nya tidak bisa dicopy ke dalam
aplikasi — masing-masing tetap jalan di layanannya sendiri lewat WebView.
Aplikasi tidak pernah meminta atau menyimpan password/token.

## Fitur v1

- **Daftar akun** — kartu: nama tugas + layanan + nama akun. Ketuk buat buka.
- **Tambah akun manual** — tanpa batas jumlah. Isi layanan, nama tugas,
  nama akun, alamat situs. Tidak pernah minta password.
- **Chat personal** — tiap akun dibuka di WebView layanannya sendiri.
  Sesi (cookie) tersimpan, jadi lain kali tinggal ketuk.
- **Ruang Grup besar** — tanya sekali, akun yang dipilih jawab bareng,
  lalu ronde diskusi yang mengutip jawaban akun lain. Alurnya relay yang
  jujur: salin pertanyaan → kirim di WebView akun itu (tombol layanan itu
  sendiri) → tempel jawabannya ke sini. Tanpa scraping, tanpa ketik
  otomatis.
- **Kirim file** — tombol lampiran (foto/video/dokumen) di layanan itu
  disambungkan ke pemilih file HP. Ada juga catatan lampiran (nama +
  ukuran saja, bukan isi file).

## Batasan v1 (jujur, jangan disembunyikan)

- **Dua akun layanan yang SAMA berbagi sesi login.** WebView Android
  berbagi cookie per aplikasi, jadi akun Muse kedua akan membuka sesi
  Muse yang sama. Beda layanan tidak masalah. Perlu profil terpisah
  (v2) buat akun ganda layanan yang sama.
- **Ruang grup bukan diskusi otomatis.** Jawaban ditempel manual oleh
  Bibul; aplikasi tidak membaca layar WebView dan tidak mengetik
  otomatis ke layanan (itu scraping — dilarang).
- **APK itu Android saja.** Tidak bisa di-install di iPhone Bibul.
  Versi web bisa dibuka di Safari dan di-add ke home screen.

## Cara build

### Di laptop/PC (paling gampang)

```sh
flutter pub get
flutter build apk --release
```

APK ada di `build/app/outputs/flutter-apk/app-release.apk`.

### Di VM ini (khusus)

- Flutter 3.32.8 di `~/flutter/bin/flutter`.
- JDK 17 di `~/jdk17` (diunduh dari Adoptium — VM ini tidak punya Java).
- Android SDK di `~/Android/Sdk`.
- Toggle **Other TCP connections** di Muse Settings harus ON.
- **PENTING:** waktu build jalan, akan muncul permintaan izin koneksi
  TCP (Gradle daemon). Bibul harus APPROVE saat itu juga — kalau
  tidak dijawab, build gagal (sudah kejadian 1x: approval timed out,
  build gagal sesudah ~11 menit).

```sh
export PATH=$HOME/flutter/bin:$PATH
export JAVA_HOME=$HOME/jdk17
export ANDROID_HOME=$HOME/Android/Sdk ANDROID_SDK_ROOT=$HOME/Android/Sdk
flutter pub get
flutter build apk --release
```

## Cara pakai (buat Bibul)

1. Install APK, buka Holder AI.
2. Ketuk "Tambah Akun" — isi layanan, nama tugas, nama akun.
   Ulangi sebanyak yang mau, tanpa batas.
3. Ketuk kartu akun — layanan terbuka. Login sekali di situ.
4. Lain kali tinggal ketuk kartunya, tanpa login ulang.
5. Buat diskusi: buka "Ruang Grup" → "Grup Baru" → tulis pertanyaan
   → pilih akun → salin pertanyaan ke tiap akun → tempel jawabannya
   → "Ronde diskusi" buat lanjut.

## File penting

- PRD: `~/workspace/goals/apk-holder-kumpulkan-semua-akun-muse/PRD-apk-holder.md`
- Laporan build: `BUILD-REPORT.md` (di folder ini)
- Kode: `lib/` (`main.dart`, `models.dart`, `store.dart`,
  `screens/home_screen.dart`, `screens/add_account_screen.dart`,
  `screens/account_chat_screen.dart`, `screens/group_list_screen.dart`,
  `screens/group_thread_screen.dart`)
- Test: `test/models_test.dart`, `test/widget_test.dart`
