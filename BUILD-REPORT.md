# Laporan Build — Holder AI v1

Tanggal: 2026-12-08. Owner: Bibul. Status: **kode v1 selesai +
terverifikasi. APK BELUM JADI.**

## Yang sudah jadi (terbukti)

Aplikasi Flutter lengkap di `~/workspace/apk-holder-app/`:

- `pubspec.yaml` — paket `holder_ai` 1.0.0+1; dependensi:
  `webview_flutter` 4.13.1, `webview_flutter_android` 4.10.1,
  `file_picker` 8.3.7, `shared_preferences` 2.5.3.
- `lib/main.dart` — entry, tema indigo, Bahasa Indonesia.
- `lib/models.dart` — `AiAccount`, `ServicePreset` (Muse, ChatGPT,
  Claude, DeepSeek, Lainnya), `GroupThread` / `GroupRound` /
  `GroupAnswer`, `AttachmentNote`. Murni Dart, tanpa plugin.
- `lib/store.dart` — simpan lokal di SharedPreferences (HP saja,
  tanpa server). Tanpa password/token.
- `lib/screens/home_screen.dart` — daftar akun (kartu tugas + layanan
  + akun), masuk Ruang Grup, dialog cara pakai.
- `lib/screens/add_account_screen.dart` — form tambah akun manual
  (tanpa batas) + peringatan jujur kalau layanan sudah ada.
- `lib/screens/account_chat_screen.dart` — WebView per akun; tombol
  lampiran layanan disambungkan ke file_picker lewat
  `AndroidWebViewController.setOnShowFileSelector` (foto/video/dokumen
  bisa dipilih); riwayat lampiran (nama + ukuran saja).
- `lib/screens/group_list_screen.dart` — daftar + buat thread grup.
- `lib/screens/group_thread_screen.dart` — thread grup: salin
  pertanyaan, buka akun, tandai terkirim, tempel jawaban, ronde
  diskusi (pertanyaan mengutip jawaban akun lain).
- `test/models_test.dart` (12 test) + `test/widget_test.dart`
  (smoke test beranda).
- `README.md` — cara build + cara pakai + batasan jujur.

Verifikasi (dijalankan di VM ini):

- `flutter analyze`: **No issues found!**
- `flutter test`: **13/13 lolos** (12 model + 1 widget).
- `flutter pub get`: berhasil (pub.dev terjangkau lewat proxy).

## Yang belum jadi: APK

**Tidak ada file APK.** Build gagal (lihat bawah).

## Kenapa build gagal (terbukti, 2 masalah berurutan)

### 1. VM tidak punya Java (sudah diperbaiki)

Percobaan pertama gagal dalam 30 detik:

```text
ERROR: JAVA_HOME is set to an invalid directory:
  /usr/lib/jvm/java-17-openjdk-amd64
```

`/usr/lib/jvm/` tidak ada; `java` tidak ditemukan di mana pun.
Android SDK-nya masih ada (`~/Android/Sdk`), tapi JDK-nya hilang
sesudah ganti VM (sama seperti trimesh/pip dulu).

Perbaikan (terbukti): unduh Temurin JDK 17 dari Adoptium
(`api.adoptium.net`, 193 MB) → ekstrak ke `~/jdk17` (persisten,
tahan ganti VM) → `~/jdk17/bin/java -version` = 17.0.21.1.
`apt-get install openjdk-17-jdk-headless` GAGAL (paket tidak ketemu,
daftar paket kedaluwarsa).

### 2. Izin koneksi TCP tidak dijawab tepat waktu (belum diperbaiki)

Percobaan kedua (dengan JDK benar) jalan 642,9 detik lalu gagal:

```text
FAILURE: Build failed with an exception.
* What went wrong:
A new daemon was started but could not be connected to.
diagnostics: DaemonInfo{pid=28765,
  address=[... port:40315, addresses:[/127.0.0.1]], state=Busy, ...}
```

Daemon Gradle-nya JALAN (pid 28765, di 127.0.0.1:40315), tapi klien
tidak bisa tersambung. Penyebab yang dicatat runtime: permintaan
izin (approval) buat aksi ini **tidak dijawab tepat waktu**
(`userConfirmationStatus: timed_out`).

Artinya: toggle Other TCP sudah ON (mode Ask), jadi waktu Gradle
mau bicara dengan daemon-nya lewat localhost, muncul kartu izin
ke Bibul — dan kartu itu tidak dijawab sebelum batas waktunya.
**Build TIDAK BOLEH diulang sebelum Bibul minta; yang dibutuhkan
adalah Bibul approve kartu izin itu saat build berikutnya jalan.**

## Langkah berikut

1. Bibul bilang "coba lagi" → jalankan ulang build yang sama
   (perintah di README.md) → **approve kartu izin TCP begitu muncul**.
2. Kalau tetap gagal sesudah approve: coba
   `flutter build apk --release --no-android-gradle-daemon`
   (tanpa daemon — tapi pola unfollower-app: 3x percobaan tanpa
   daemon tetap gagal dengan pesan yang sama waktu toggle masih Deny;
   sekarang toggle ON, jadi layak dicoba ulang).
3. Kalau build di VM tetap mentok: build di laptop Bibul
   (`flutter pub get` → `flutter build apk --release`) — kode sudah
   bersih dari setting offline VM (settings.gradle.kts bawaan
   `google()` / `mavenCentral()`), jadi langsung bisa di-build di
   mesin lain tanpa ubah apa pun.

## Batasan v1 (jujur)

- Dua akun layanan yang SAMA berbagi sesi login (WebView Android
  berbagi cookie per aplikasi). Beda layanan aman.
- Ruang grup = relay manual (salin → kirim di WebView → tempel
  jawaban). Bukan diskusi otomatis; tanpa scraping/ketik otomatis.
- APK = Android saja; tidak bisa di-install di iPhone Bibul.

## CI (GitHub Actions)

- Workflow `.github/workflows/build-apk.yml`: `flutter pub get` →
  `flutter analyze` → `flutter test` → `flutter build apk --release` →
  artifact `holder-ai-apk`.
- **Flutter dikunci ke 3.32.8** (bukan `stable` terbaru). Alasan: run pertama
  (9 Des 2026 18:11 WIB) pakai stable 3.50.2 dan `flutter analyze` GAGAL —
  3.50 menganggap `package:flutter/material.dart` usang (deprecated sesudah
  3.47.0) + `value:` → `initialValue`, 8 info, exit 1. Kode v1 ini
  diverifikasi lolos dengan Flutter 3.32.8 lokal (`~/flutter`), jadi CI
  memakai versi yang sama. Migrasi ke `material_ui` ditunda (v1 dulu).

- Run 2 (48289503171) GAGAL di `flutter build apk` (Gradle assembleRelease,
  exit 1, 27 dtk): "What went wrong: 25.0.5.1" — JDK bawaan runner terlalu baru
  (peringatan restricted-methods JEP 472 = JDK 24/25) buat Gradle 8.12 +
  AGP 8.7.3. Perbaikan: workflow pasang `actions/setup-java@v4` (Temurin JDK
  17) sebelum Flutter — AGP 8.x wajib JDK 17.

- Run 3 (48290222578) **BERHASIL** 18:29 WIB (9m44s) — APK jadi:
  `app-release.apk` 22.259.924 byte (~21,2 MB), terverifikasi `file` =
  "Android package (APK)". Artifact diunduh ke /tmp lalu disalin ke
  ~/workspace/your_files/holder-ai-v1.apk + diunggah ke Muse storage
  (link kedaluwarsa 11 Des 2026 18:30 WIB).
- Catatan: setup-java v4 deprecated (migrasi ke v5 nanti) — peringatan saja,
  build tetap jalan.

- Web build DICOBA 19:21 WIB (Bibul tanya "klo jd web bisa ga", biar bisa di
  iPhone): `flutter build web --release` BERHASIL (127,5 dtk, build/web 24 MB,
  main.dart.js 2,5 MB, compile bersih, cuma warning font CupertinoIcons).
  BELUM BISA DIPAKAI PENUH: (1) webview_flutter_web belum ada di pubspec —
  WebView web belum terpasang; (2) ChatGPT (frame-ancestors 'self') + Claude
  (X-Frame-Options SAMEORIGIN) menolak di-iframe — "buka akun" di dalam
  aplikasi web akan blank/ditolak. Solusi web = "buka akun" buka tab baru
  (login tetap keingat di browser); aplikasi jadi launcher + organizer.
  Hosting belum diputus: GitHub Pages butuh repo publik (saat ini private).

- Web v1 LIVE 19:35 WIB (Bibul setuju 19:28): https://bibulliez.github.io/holder-ai/
  (200, title holder_ai, main.dart.js 200). Perubahan: url_launcher ^6.3.2;
  di web, layar akun menampilkan tombol "Buka di tab baru" (kIsWeb) karena
  ChatGPT/Claude menolak di-iframe; data akun tersimpan di browser
  (shared_preferences web). Deploy: workflow deploy-web.yml (Flutter 3.32.8
  + analyze + test + build web --base-href /holder-ai/ + deploy-pages),
  run 48302926018 sukses. Repo dijadiin PUBLIK (syarat Pages gratis) +
  Pages build_type workflow. Commit c029a25. Catatan: repo publik berisi
  kode aplikasi saja, tanpa rahasia.

- v2 Ruang Diskusi Otomatis (PRD `workspace/goals/apk-holder-kumpulkan-semua-akun-muse/PRD-holder-ai-v2-diskusi-otomatis.md`, Bibul setuju 21:24 WIB): ganti relay manual v1 ("gajelas" kata Bibul) jadi chat otomatis kayak grup WA — tanya sekali, Gemini + DeepSeek jawab bareng lewat API, tombol "Lanjutkan diskusi" = ronde 2 (maks 2 ronde/pertanyaan), error per AI jadi gelembung error, AI lain tetap jalan.
  - BARU: `lib/services/ai_providers.dart` (Gemini gemini-2.0-flash + DeepSeek deepseek-chat, paket `http` ^1.6.0, panggil langsung tanpa proxy — CORS sudah dicek ramah; error Bahasa Indonesia: kunci salah / kuota habis / saldo habis / tidak ada internet), `lib/services/api_key_store.dart` (kunci di SharedPreferences perangkat saja, tampil sebagian `AIza...xxxx`), `lib/screens/group_room_screen.dart` (gelembung chat WA + indikator mengetik), `lib/screens/settings_screen.dart` (kolom kunci Gemini + DeepSeek, simpan/hapus per layanan), `test/ai_providers_test.dart` (HTTP palsu, kunci palsu saja).
  - UBAH: `lib/models.dart` (+ `DiscussionMessage`/`DiscussionThread`), `lib/store.dart` (+ diskusi v2, key `holder_discussions_v2`), `lib/screens/group_list_screen.dart` (daftar + buat diskusi v2, cuma AI yang kuncinya terpasang yang bisa dipilih), `lib/screens/home_screen.dart` (tombol Pengaturan di AppBar + teks bantuan v2), `pubspec.yaml` (+ `http`).
  - HAPUS: `lib/screens/group_thread_screen.dart` (relay manual v1 diganti). Model lama GroupThread/GroupRound/GroupAnswer + tesnya dibiarkan utuh (tidak dipakai layar lagi).
  - TIDAK BERUBAH: kartu akun, login manual (WebView/tab), tombol Ubah, tema ungu, alamat situs kosong.
  - Verifikasi 2026-12-09 (Flutter 3.32.8): `flutter analyze` bersih, `flutter test` 28/28 lolos (13 lama + 15 baru), `flutter build web --release --base-href /holder-ai/` sukses. Belum commit/push (sengaja, nunggu kabar HoP).
  - BELUM TERVERIFIKASI: uji API beneran (butuh kunci asli Bibul — Gemini gratis di Google AI Studio, DeepSeek isi saldo kecil di platform.deepseek.com). Langkah uji: 1 pertanyaan, 2 AI jawab + 1 ronde lanjutan; cek jawaban muncul per AI + error kunci salah tampil jelas.
  - Catatan keamanan: kunci disimpan di SharedPreferences (teks biasa, bukan secure storage) — sesuai tugas v2; kalau mau lebih aman, ganti ke flutter_secure_storage nanti. Kunci tidak pernah lewat chat/server.
