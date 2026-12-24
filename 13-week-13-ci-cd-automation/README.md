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
├── screenshots/          # tangkapan layar hasil run CI (Bagian 9)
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

Saya membuat workflow baru di `.github/workflows/flutter-ci.yml`, terpisah dari workflow lama `ci.yml` yang tidak saya ubah. Workflow ini sudah saya jalankan, dan hasil lengkapnya ada di bagian 9.

**Fungsi.** Mengotomasikan pemeriksaan kualitas (format, static analysis, dan test) lalu membangun APK dan AAB release setiap ada `push` ke branch `main` atau `praktikum/week-13-ci/main`, `pull_request` ke branch `main`, serta dapat dipicu manual lewat `workflow_dispatch`.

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

## 7. Versioning (pemversian)

Versi aplikasi di `pubspec.yaml` saat ini `1.0.0+1`, memakai format `major.minor.patch+build`:

- **major** (`1`) — perubahan besar yang tidak kompatibel dengan versi sebelumnya.
- **minor** (`0`) — penambahan fitur yang tetap kompatibel.
- **patch** (`0`) — perbaikan bug.
- **build number** (`+1`) — dinaikkan satu setiap kali artefak baru diunggah.

Jadi `1.0.0` adalah versi aplikasinya, sedangkan `1` setelah tanda `+` adalah build number.

Contoh versi berikutnya untuk perbaikan aplikasi adalah `1.0.1+2` (nomor *patch* naik satu untuk perbaikan bug, lalu build number naik satu). Ini hanya **contoh** — bukan versi yang sudah saya rilis. Versi aktual di `pubspec.yaml` tetap `1.0.0+1`, dan saya tidak membuat tag maupun release apa pun.

Jika nanti membuat rilis, tag Git seperti `v1.0.1` sebaiknya menunjuk ke commit yang sudah lolos seluruh pemeriksaan CI, supaya tag selalu mewakili build yang terverifikasi.

## 8. Publikasi dan pengelolaan secret

**Artifact belum dipublikasikan ke Play Store.** APK dan AAB yang diunggah hanyalah hasil build untuk memvalidasi pipeline. Aplikasi ini tidak menambahkan signing release; build `--release` memakai kunci debug bawaan template Flutter. Karena itu APK/AAB hasil CI **tidak boleh dianggap** aplikasi siap rilis ke Play Store.

**Keystore tidak disimpan di repository.** Rilis sungguhan membutuhkan keystore pribadi (file `.jks`/`.keystore`) dan `key.properties` yang berisi kredensial sensitif. Berkas seperti itu harus disimpan sebagai GitHub Actions secret (atau sistem penyimpanan secret lain), bukan di-commit. Aturan `android/.gitignore` sudah mengecualikan `key.properties`, `**/*.keystore`, dan `**/*.jks`.

**Risiko keamanan.** Menyimpan keystore, kata sandi, atau token di repository berarti siapa pun yang bisa membaca repository dapat menandatangani aplikasi atas nama kita atau menyalahgunakan token. Karena itu workflow ini tidak memakai secret apa pun, tidak menyertakan keystore, dan `permissions` dibatasi ke `contents: read`.

Workflow ini sudah saya jalankan lewat GitHub Actions (hasilnya ada di bagian 9). APK dan AAB berhasil dibangun lewat pipeline, tetapi tetap hanya untuk memvalidasi pipeline — bukan untuk rilis ke Play Store.

## 9. Bukti menjalankan workflow di GitHub Actions

Workflow `flutter-ci` sudah berhasil saya jalankan di GitHub Actions. Run #1 selesai dengan status **success** dalam waktu 4 menit 50 detik. Semua gambar di bawah adalah tangkapan layar asli dari browser Chrome pada run Week 13 (bukan dari Week 12).

**Daftar run.** Tab *Actions* untuk workflow `flutter-ci` menampilkan satu run yang berhasil, dipicu oleh push commit `5f872d9` ke branch `praktikum/week-13-ci/main`.

![Daftar run workflow flutter-ci](screenshots/run-list.png)

*Gambar 1. Daftar run workflow flutter-ci dengan status success.*

**Ringkasan run.** Halaman ringkasan menampilkan status *Success*, total durasi run, job `Format, analyze, test, dan build Android` yang lulus, dan jumlah artifact (2).

![Ringkasan run](screenshots/run-summary.png)

*Gambar 2. Ringkasan run: status Success, job lulus, dan 2 artifact.*

**Langkah-langkah pipeline.** Halaman job menampilkan seluruh langkah berstatus hijau/sukses, mulai dari `Checkout`, pemasangan Flutter, sampai `Upload AAB artifact`.

![Semua langkah job](screenshots/job-steps.png)

*Gambar 3. Seluruh langkah pipeline berstatus success (centang hijau).*

**Pemeriksaan kualitas.** Langkah `Check formatting`, `Analyze`, dan `Run tests (dengan coverage)` lulus.

![Langkah format, analyze, dan test](screenshots/step-format-analyze-test.png)

*Gambar 4. Langkah format, analyze, dan test lulus.*

Dari log terlihat hasilnya: `dart format` mengembalikan 0 file berubah, `flutter analyze --fatal-infos` mencetak `No issues found!`, dan `flutter test --coverage` mencetak `🎉 55 tests passed.` (55 test lulus, 0 gagal).

**Build APK.** Langkah `Build APK (release)` lulus dan menghasilkan `build/app/outputs/flutter-apk/app-release.apk`.

![Langkah build APK](screenshots/step-build-apk.png)

*Gambar 5. Langkah build APK (release) lulus.*

**Build AAB.** Langkah `Build App Bundle (release)` lulus dan menghasilkan `build/app/outputs/bundle/release/app-release.aab`.

![Langkah build AAB](screenshots/step-build-aab.png)

*Gambar 6. Langkah build App Bundle (AAB, release) lulus.*

**Upload artifact.** Langkah `Upload APK artifact` dan `Upload AAB artifact` lulus.

![Langkah upload artifact](screenshots/step-upload-artifacts.png)

*Gambar 7. Langkah upload artifact APK dan AAB lulus.*

**Daftar artifact.** Tabel artifact menampilkan `app-release-apk` (26,5 MB) dan `app-release-aab` (55,5 MB) beserta digest SHA-256 masing-masing.

![Tabel artifact APK dan AAB](screenshots/artifacts.png)

*Gambar 8. Daftar artifact hasil build: APK dan AAB beserta ukurannya.*