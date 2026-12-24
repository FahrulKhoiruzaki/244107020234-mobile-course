# Week 12 — Testing & Quality Assurance

## 1. Selamat datang

Pada [praktikum Week 12](https://jti-polinema.github.io/flutter-codelab/12-minggu-12-testing-quality-assurance/index.html#0) saya melanjutkan Offline Notes dari Week 11. Saya memilih fitur **Tambah Catatan** karena waktu [mencoba versi Web](../11-week-11-performance-optimization/docs/performance-report.md#crud-after-pada-satu-catatan-sintetis), judulnya muncul di daftar tetapi isinya kosong. Kalau yang dicek hanya judul, kasus seperti ini bisa lolos.

Sebelum menambah pengujian, saya menjalankan test bawaan di salinan Week 12. Hasil awalnya **47 test lulus**. Saya tetap menggunakan nama package `week5_offline_notes` supaya import yang sudah ada tidak perlu diganti. Untuk percobaan ini saya memakai ID aplikasi iOS dan database `offline_notes_week12.db` yang terpisah dari minggu sebelumnya.

## 2. Strategi pengujian aplikasi Flutter

Saya membagi pemeriksaan berdasarkan bagian yang ingin saya lihat hasilnya.

| Jenis | Yang saya periksa |
| --- | --- |
| Unit | Apakah judul berisi spasi ditolak? Apakah isi beberapa baris tetap utuh? |
| Widget | Saat saya menekan Simpan, apakah dialog, pesan, dan daftar berubah sesuai hasil penyimpanan? |
| Integrasi | Setelah disimpan lewat form, apakah judul dan isi yang dibaca lagi di halaman detail sama dengan yang diketik? |

[Form](lib/widgets/note_form_dialog.dart) menangani input. [AddNote](lib/features/notes/domain/usecases/add_note.dart) memeriksa judul dan merapikan spasi sebelum meneruskan data ke [NoteRepository](lib/features/notes/domain/repositories/note_repository.dart). Karena kontrak ini sudah ada, saya cukup mengganti sumber datanya saat test tanpa mengubah logika form.

![Susunan test Week 12 dan baris terakhir log awal sebelum penambahan test](screenshots/struktur.png)

Bagian atas menunjukkan susunan file setelah saya menambah test. Angka `+47` di bawahnya berasal dari log awal, bukan jumlah akhir.

## 3. Pengujian unit dan kasus tepi

Di [add_note_test.dart](test/add_note_test.dart) sudah ada pemeriksaan judul kosong, judul spasi, dan `trim()`. Saya kelompokkan dengan `group('AddNote', ...)`, lalu menambah tiga kasus: isi boleh kosong, spasi di tengah dan baris baru tetap ada, serta gagal menyimpan.

Contoh pola **Arrange, Act, Assert** yang saya pakai:

```dart
final repo = FakeNoteRepository();
const isi = 'Bab 1  dan 2\nLatihan soal';

final result = await AddNote(repo).call(title: 'Materi', body: '  $isi  ');

expect(result.failure, isNull);
expect(result.note?.body, isi);
expect(repo.items.single.body, isi);
```

Saya menyiapkan data, menjalankan `AddNote`, lalu membandingkan isi yang dikembalikan dan isi yang masuk ke repository. Dua spasi di antara `1` dan `dan` sengaja saya biarkan.

| Kasus tepi | `flutter test test/add_note_test.dart` |
| :---: | :---: |
| <img src="screenshots/kode_unit.png" alt="Kode test isi kosong dan beberapa baris" width="420"> | <img src="screenshots/unit.png" alt="Tujuh test AddNote lulus" width="420"> |

Ketujuh test lulus. Judul wajib diisi, tetapi isi catatan boleh kosong. Kalau isinya ada, yang dibuang hanya spasi di kedua ujungnya.

## 4. Menguji kode asinkron dan dependensi

Awalnya beberapa file test punya fake masing-masing. Saya satukan bagian baca dan tambah ke [FakeNoteRepository](test/fakes/fake_note_repository.dart). Tiap test membuat objek baru, jadi catatan yang ditambahkan di satu test tidak ikut terbaca di test berikutnya.

Pada [GetNotes](test/get_notes_test.dart) saya membandingkan tiga hasil: ada catatan `Belanja`, daftar kosong, dan gagal membaca data. Dua kondisi terakhir sama-sama menghasilkan daftar kosong. Bedanya, saat gagal ada `LocalFailure` dengan pesan `db locked (simulasi)`.

![Kode fetchNotes pada fake dan hasil tiga test GetNotes](screenshots/fake.png)

Ketiga test lulus tanpa membuka SQLite. Saya juga memakai fake yang sama pada [pencarian](test/search_notes_test.dart) dan [pengujian daftar, edit, serta coba lagi](test/notes_search_empty_state_test.dart). Untuk edit dan hapus, fake lama tetap dipakai karena alurnya masih lewat repository yang berbeda.

## 5. Pengujian widget

Saya menampilkan `NotesPage` dengan `pumpWidget` dan mengganti provider melalui `ProviderScope`. Ada kolom pencarian di halaman utama, jadi saya mencari dua `TextField` **di dalam dialog** agar tidak salah mengisi kolom.

```dart
final fields = find.descendant(
  of: find.byType(AddNoteDialog),
  matching: find.byType(TextField),
);
expect(fields, findsNWidgets(2));
await tester.enterText(fields.first, judul);
await tester.enterText(fields.last, isi);
await tester.tap(find.text('Simpan'));
await tester.pumpAndSettle();
```

Berikut hasil empat percobaan di [add_note_widget_test.dart](test/add_note_widget_test.dart).

| Percobaan | Hasil yang diperiksa |
| --- | --- |
| Membuka halaman saat data belum siap | Indikator loading muncul. Setelah data selesai dibaca, baru muncul `Belum ada catatan` dan jumlah belum tersinkron 0. |
| Judul hanya spasi, isi `Draf tugas` | Muncul `Judul catatan wajib diisi`. Dialog tetap terbuka, draf masih ada, dan repository tidak dipanggil untuk menyimpan. |
| Mengisi `Jadwal` dan `Demo hari Jumat` | Dialog tertutup. Satu catatan muncul beserta isinya dan penghitung berubah menjadi 1. |
| Repository gagal menyimpan | Muncul pesan dari fake, daftar tetap kosong dan penghitung tetap 0. |

![Pemeriksaan draf saat judul tidak valid dan hasil empat widget test](screenshots/widget.png)

Keempatnya lulus. Untuk mengecek loading, saya memakai `Completer` agar bisa menentukan kapan data selesai dibaca. Kalau langsung menunggu semua animasi selesai, saya justru melewatkan keadaan saat data masih dimuat.

## 6. Pengujian integrasi dan regresi

### Tambah catatan sampai membuka detail

Saya menambahkan `integration_test` dari Flutter SDK ke `dev_dependencies` dan menjalankan `flutter pub get`. Di [app_test.dart](integration_test/app_test.dart) saya memanggil `app.main()` supaya aplikasi memakai form, navigasi, dan SQLite yang sebenarnya. Judul diberi angka waktu supaya tidak tertukar dengan catatan lain.

![Kode yang mencocokkan isi di baris yang tepat dan di detail, serta Simulator yang aktif](screenshots/kode_integrasi.png)

Saya menjalankan test di **iPhone 17 Pro Simulator, iOS 26.5** dengan Flutter 3.47.2. Untuk menjalankan ulang, sesuaikan ID dengan hasil `flutter devices`.

```bash
flutter test integration_test/app_test.dart -d <device_id> --dart-define=W12_SCREENSHOTS=true --no-pub -r compact
```

| Sebelum Simpan | Daftar setelah Simpan | Detail catatan |
| :---: | :---: | :---: |
| <img src="screenshots/integrasi_form.png" alt="Judul dan isi yang dimasukkan" width="250"> | <img src="screenshots/integrasi_daftar.png" alt="Isi terlihat di baris catatan baru" width="250"> | <img src="screenshots/integrasi_detail.png" alt="Detail menampilkan isi dan status belum tersinkron" width="250"> |

Kalimat `Bawa kabel data untuk demo Flutter.` terlihat di form, daftar, dan detail. Test juga memeriksa status `Belum tersinkron`, kembali ke daftar, lalu menghapus hanya catatan yang baru dibuat dan memastikan judulnya tidak muncul lagi.

![Satu skenario integrasi lulus di Simulator](screenshots/hasil_integrasi.png)

Pada percobaan pertama test lulus, tetapi setelah proses selesai saya tidak bisa lagi mengambil gambar dari folder sementara aplikasi. Saya menjalankannya lagi dan menyalin ketiga PNG saat test masih berjalan. Opsi `W12_SCREENSHOTS` hanya diperlukan untuk mengambil bukti di iOS. Tanpa opsi itu, pemeriksaan judul dan isi tetap berjalan.

Hasil ini berlaku untuk Simulator. Saya belum mengulang kasus input di Chrome dan belum menguji apakah data tetap ada setelah aplikasi ditutup lalu dibuka lagi.

### Menjalankan kembali seluruh test

Saya menjalankan `flutter test` dan `flutter analyze` dari folder Week 12 setelah dependensi terpasang. Opsi `--no-pub` dipakai agar Flutter tidak mengulang `pub get`.

![Hasil regresi 55 test dan analyzer tanpa masalah](screenshots/regresi.png)

Hasilnya **55 test lulus**, tidak ada yang dilewati, dan analyzer menampilkan `No issues found!`. Dari 47 test awal, saya menambah 4 unit test dan 4 widget test. Satu skenario integrasi dijalankan terpisah.

## 7. Praktikum: susun test suite untuk fitur tugas

Saya memakai fitur catatan sebagai pengganti contoh daftar tugas di Codelab. Untuk melihat bagian mana yang bermasalah, saya bisa menjalankan test per file terlebih dahulu.

| Skenario | Pemeriksaan | Hasil |
| --- | --- | ---: |
| Judul, isi, dan kegagalan tambah | `flutter test test/add_note_test.dart` | 7 lulus |
| Membaca data, kosong, dan error | `flutter test test/get_notes_test.dart` | 3 lulus |
| Loading dan interaksi form tambah | `flutter test test/add_note_widget_test.dart` | 4 lulus |
| Seluruh isi folder `test/`, termasuk tiga baris di atas | `flutter test` | 55 lulus |
| Tambah → daftar → detail → kembali dan hapus data uji | `flutter test integration_test/app_test.dart -d <device_id>` | 1 lulus |
| Analisis kode | `flutter analyze` | Tidak ada masalah |

Dari 55 test lokal, 33 memakai `test()` dan 22 memakai `testWidgets()`. Empat dari 22 tersebut memakai waktu simulasi Flutter untuk menguji timeout dan pembatalan, bukan tampilan halaman. Saya tidak menemukan kegagalan fitur baru yang perlu diperbaiki pada rangkaian ini.

## 8. Cakupan pengujian, tugas, dan refleksi

### Code coverage

Saya menjalankan `flutter test --coverage` lalu menghitung baris yang pernah dijalankan dari `coverage/lcov.info`. Saya menyimpan [salinan laporan LCOV](docs/lcov.info) supaya hasilnya bisa diperiksa lagi.

![Hasil 55 test dan perhitungan 553 dari 802 baris di LCOV](screenshots/coverage.png)

Hasilnya **553 dari 802 baris (68,95%)** pada 27 file yang tercatat di laporan. Angka ini tidak termasuk integration test dan tidak mewakili semua file di `lib/`.

| File | Baris dijalankan / tercatat |
| --- | ---: |
| `add_note.dart` | 6/6 |
| `note_form_dialog.dart` | 54/54 |
| `notes_page.dart` | 89/98 |
| `note_detail_page.dart` | 26/28 |
| `note_repository_impl.dart` | 0/18 |
| `db.dart` | 0/6 |

Saya sempat membandingkan bagian form dengan repository. Semua baris form yang tercatat dijalankan, sedangkan implementasi SQLite tidak tersentuh oleh suite lokal karena memakai fake. Salah satu bagian yang masih bisa saya uji berikutnya adalah pesan saat halaman detail gagal membaca catatan.

### Refleksi

**Bug apa yang paling mudah terlewat?** Judul tersimpan tetapi isi hilang. Sebelumnya ada test tambah saat pencarian aktif, tetapi hanya judul yang diisi. Sekarang isi juga dibandingkan pada baris catatan yang sama dan saat detail dibuka.

**Bagian mana yang perlu fake?** Saat mencoba kondisi gagal baca dan gagal simpan. Dengan fake saya tidak perlu membuat database benar-benar bermasalah. Saya juga bisa membedakan daftar kosong karena belum ada data dengan daftar kosong karena gagal dibaca.

**Apa bedanya widget test dan integration test?** Di widget test saya bisa memeriksa draf sesudah judul ditolak. Di Simulator saya bisa melihat apakah isi yang diketik benar-benar terbaca lagi saat berpindah halaman. Keduanya menjawab pertanyaan yang berbeda.
