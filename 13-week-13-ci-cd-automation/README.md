# Week 13 — CI/CD dan Otomasi

## 1. Tujuan praktikum

Praktikum ini memperkenalkan CI/CD dengan GitHub Actions pada proyek Flutter. Tujuannya adalah mengotomasikan langkah-langkah yang sebelumnya saya kerjakan manual — `flutter pub get`, `dart format`, `flutter analyze`, dan `flutter test` — supaya setiap ada perubahan yang di-push, pipeline berjalan sendiri dan hasilnya terlihat di tab *Actions*. Dengan begitu masalah seperti file yang belum diformat, keluaran analyzer, atau test yang gagal dapat terdeteksi lebih cepat, tanpa menjalankan perintah satu per satu di komputer sendiri.

## 2. Aplikasi yang digunakan

Saya memakai **Offline Notes** (nama package `week5_offline_notes`), aplikasi catatan yang dikembangkan dari Week 5 sampai Week 12. Aplikasi ini menyimpan catatan secara lokal (SQLite melalui `sqflite`), memakai Riverpod untuk state management, GoRouter untuk navigasi, dan fitur Asisten Belajar dari Week 10. Saya memilih aplikasi ini karena sudah memiliki rangkaian test yang lengkap dari Week 12, sehingga cocok untuk mempraktikkan pipeline CI serta build Android.

## 3. Struktur proyek

```
13-week-13-ci-cd-automation/
├── lib/                 # kode aplikasi (core/, data/, features/notes, features/study_assistant,
│                        #   features/announcements, pages/, widgets/)
├── test/                # 12 file pengujian + fakes/fake_note_repository.dart
├── integration_test/    # 1 skenario integrasi end-to-end
├── android/             # platform Android (baru, ditambahkan pada Week 13)
├── ios/                 # platform iOS (disalin dari Week 12)
├── web/                 # target web (disalin dari Week 12)
├── pubspec.yaml         # dependensi proyek
├── pubspec.lock         # versi dependensi terkunci
├── analysis_options.yaml
├── devtools_options.yaml
└── .gitignore           # mengecualikan build/, coverage/, .dart_tool/, .idea/, *.iml
```

## 4. Persiapan Android

Week 12 tidak memiliki folder `android/`. Saya menambahkannya dengan perintah `flutter create --platforms=android .` di dalam folder Week 13 (bukan folder Week 12), supaya hanya Week 13 yang berubah. Setelah itu:

- Saya mengganti `namespace` dan `applicationId` dari placeholder `com.example.week5_offline_notes` menjadi `io.github.fahrulkhoiruzaki.week5_offline_notes`, dan memindahkan `MainActivity.kt` ke package yang sesuai.
- `flutter create` sempat membuat `test/widget_test.dart` bawaan (smoke test Counter) yang tidak ada di Week 12. File itu saya hapus supaya baseline test tetap 55 dan tidak ada test baru yang menambah kegagalan.

## 5. Hasil validasi lokal

| Perintah | Hasil |
| --- | --- |
| `flutter pub get` | `Got dependencies!` (exit 0). Ada 4 package dengan versi lebih baru yang tidak kompatibel dengan constraint; ini informasional, tidak menghentikan proses. |
| `dart format --output=none --set-exit-if-changed .` | Awalnya exit 1 karena satu file `lib/features/notes/presentation/pages/notes_page.dart` belum sesuai format. Kondisi ini warisan dari Week 12 (Week 12 tidak pernah memakai gate `dart format`). Setelah memformat file tersebut — perubahan spasi saja, tanpa mengubah perilaku — gate kembali jadi exit 0 (0 file berubah). |
| `flutter analyze --fatal-infos` | `No issues found!` (exit 0). |
| `flutter test --coverage` | `+55: All tests passed!` (55 lulus, 0 gagal). Cakupan 552/801 baris (68,91%). |

Catatan cakupan: Week 12 mencatat 553/802 (68,95%). Selisih 1 baris ini muncul karena memformat satu blok `Expanded(...)` dari tiga baris menjadi satu baris, sehingga jumlah baris yang dihitung laporan LCOV berubah sedikit. Jumlah test tetap sama: 55.

## 6. Workflow CI/CD dengan GitHub Actions

Saya membuat workflow baru di `.github/workflows/flutter-ci.yml`, terpisah dari workflow lama `ci.yml` yang tidak saya ubah. Workflow ini **belum dijalankan**; bagian berikut menjelaskan yang akan dikerjakannya.

**Fungsi.** Mengotomasikan pemeriksaan kualitas (format, static analysis, dan test) lalu membangun APK dan AAB release setiap ada `push` atau `pull_request` ke branch `main`, serta dapat dipicu manual lewat `workflow_dispatch`.

**Keamanan dan efisiensi.**

- `permissions: contents: read` membatasi hak token GitHub Actions hanya untuk membaca repository.
- `concurrency` menggabungkan run berdasarkan workflow dan ref dengan `cancel-in-progress: true`, sehingga run lama dibatalkan saat ada push baru.
- Flutter dipin eksplisit ke versi stable `3.47.2` (Dart 3.13.2), sama dengan toolchain lokal agar hasil CI konsisten dengan hasil di komputer saya.

**Tahapan pemeriksaan** (dijalankan dari direktori `13-week-13-ci-cd-automation/`):

1. `flutter pub get`
2. `dart format --output=none --set-exit-if-changed .`
3. `flutter analyze --fatal-infos`
4. `flutter test --coverage`

**Build Android.** Setelah pemeriksaan lolos, dibangun `flutter build apk --release` dan `flutter build appbundle --release`. Kedua perintah memakai direktori proyek Week 13 (bukan root repository atau Week 12).

**Artifact.** Hasil build diunggah dengan `actions/upload-artifact@v4` (path di workflow berupa path penuh `13-week-13-ci-cd-automation/...` karena `upload-artifact` membaca dari root repository):

- `build/app/outputs/flutter-apk/app-release.apk` → artifact `app-release-apk`
- `build/app/outputs/bundle/release/app-release.aab` → artifact `app-release-aab`

Kedua upload memakai `if-no-files-found: error` dan `retention-days: 7`.

## 7. Publikasi dan pengelolaan secret

**Artifact belum dipublikasikan ke Play Store.** APK dan AAB yang diunggah hanyalah hasil build untuk memvalidasi pipeline. Aplikasi ini tidak menambahkan signing release; build `--release` memakai kunci debug bawaan template Flutter. Karena itu APK/AAB hasil CI **tidak boleh dianggap** aplikasi siap rilis ke Play Store.

**Keystore tidak disimpan di repository.** Rilis sungguhan membutuhkan keystore pribadi (file `.jks`/`.keystore`) dan `key.properties` yang berisi kredensial sensitif. Berkas seperti itu harus disimpan sebagai GitHub Actions secret (atau sistem penyimpanan secret lain), bukan di-commit. Aturan `android/.gitignore` sudah mengecualikan `key.properties`, `**/*.keystore`, dan `**/*.jks`.

**Risiko keamanan.** Menyimpan keystore, kata sandi, atau token di repository berarti siapa pun yang bisa membaca repository dapat menandatangani aplikasi atas nama kita atau menyalahgunakan token. Karena itu workflow ini tidak memakai secret apa pun, tidak menyertakan keystore, dan `permissions` dibatasi ke `contents: read`.

Sejauh ini saya **belum** menjalankan workflow di GitHub Actions dan **belum** membuat APK/AAB lewat pipeline. Semua hasil validasi lokal ada di bagian 5.

## 8. Bukti menjalankan workflow di GitHub Actions

Workflow `flutter-ci` **belum dijalankan**, jadi bagian ini masih kosong. Setelah workflow berhasil saya jalankan di GitHub Actions, saya akan menambahkan tangkapan layar asli dari tab *Actions* di tempat-tempat berikut. Semua gambar diambil dari run Week 13, bukan dari screenshot Week 12.

- **Run workflow** — daftar run `flutter-ci` beserta status selesai/gagalnya.
- **Format, analyze, dan test** — log `dart format`, `flutter analyze --fatal-infos`, dan `flutter test --coverage` yang lulus.
- **Build APK** — log `flutter build apk --release`.
- **Build AAB** — log `flutter build appbundle --release`.
- **Artifact** — halaman artifact yang memuat `app-release-apk` dan `app-release-aab`.

Tangkapan layar untuk tiap poin akan saya letakkan tepat setelah penjelasan yang berkaitan, setelah prosesnya benar-benar dijalankan.