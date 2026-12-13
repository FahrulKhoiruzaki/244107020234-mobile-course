# Minggu 9 — AI-Assisted Development (Vibe Coding)

Praktikum ini menambahkan pencarian potongan judul pada **Offline Notes** tanpa membedakan huruf besar dan kecil, beserta tampilan ketika tidak ada hasil. Kode aplikasi tetap berada di [`07-week-7-clean-architecture/`](../07-week-7-clean-architecture/). Implementasi awal masuk ke `main` melalui PR #9, yang memuat commit `903a9feff515f109a42a9fbe7d1906cecf2d295c`.

- **Implementasi:** `NotesPage` menerima input dan merender hasil, Riverpod menghubungkan UI ke use case, `SearchNotes` memfilter di domain, dan repository mengambil catatan dari SQLite.
- **Review dan tindak lanjut:** [AI log](docs/ai-log.md) memisahkan catatan AI historis dari review statis terhadap implementasi awal. Temuan utama, yaitu hasil pencarian tidak ikut diperbarui setelah mutasi, **sudah diperbaiki dan diverifikasi secara lokal pada Tahap 4; perbaikannya belum masuk `main`**.
- **Demonstrasi mandiri:** [Panduan latihan](docs/panduan-demonstrasi-mandiri.md) mencakup latihan tambah, hapus, dan sinkronisasi dengan kueri tetap aktif. Panduan dan screenshot bukan bukti bahwa demonstrasi mandiri sudah dilakukan.

Acuan: [Codelab resmi JTI Polinema — Minggu 9: AI-Assisted Development / Vibe Coding](https://jti-polinema.github.io/flutter-codelab/09-minggu-9-ai-assisted-development-vibe-coding/index.html#0).

**Stack:** Flutter untuk UI macOS, Dart (`^3.13.2`), Riverpod untuk state dan dependency injection, SQLite melalui `sqflite` untuk data lokal, dan Dio untuk alur jaringan yang sudah ada. `pubspec.yaml` menetapkan `flutter_riverpod: ^3.4.3`; `pubspec.lock` saat audit mencatat versi `3.5.0`. Pencarian tidak menambah dependency dan tidak memanggil Dio atau SQLite langsung dari UI.

## Praktikum 1 — Prompt dan Context Engineering

Catatan praktikum mendokumentasikan penggunaan Claude Code untuk mengusulkan implementasi dan meninjau hasilnya. Alur praktikum: **prompt → generate → verify → test → refactor → explain**. Bukti pemeriksaan kontrak dan kode yang tersedia dirangkum pada bagian berikut.

| Slot | Isi prompt |
|---|---|
| Peran | Senior Flutter developer yang menerapkan Clean Architecture. |
| Konteks | Struktur feature-first, Riverpod, `sqflite`, cuplikan kontrak `NoteRepository`, dan pola `GetNotes`/`AddNote` yang memakai record dengan `Failure?`. |
| Tugas | Tambahkan pencarian judul di halaman catatan, tanpa membedakan kapitalisasi, dengan empty state yang jelas. |
| Batas | Jangan pindah file, ubah arsitektur, atau tambah dependensi. Filter tetap di domain; perubahan dibuat sekecil mungkin. |
| Output | Use case, perubahan minimal pada provider dan halaman, minimal dua unit test dan satu widget test, serta langkah uji di aplikasi. |

Screenshot `01` menunjukkan prompt lima slot dan konteks proyek yang tampil di terminal. Screenshot ini bukan bukti bahwa prompt tersebut dikirim ke AI atau menghasilkan respons tertentu. [Log AI](docs/ai-log.md) memuat dokumentasi prompt berdasarkan screenshot dan parafrasa keluaran awal. Transkrip lengkap keluaran awal AI belum ditemukan pada sumber yang diperiksa.

![Prompt lima slot dan konteks proyek yang tampil di terminal](screenshots/01-prompt-dan-konteks.png)

## Praktikum 2 — Generate dan Verifikasi

Ringkasan di log mencatat usulan use case `SearchNotes`, state pencarian, `TextField` di `NotesPage`, dan tes dengan repository palsu. Tabel berikut merangkum hal yang dapat diperiksa pada kode dan bukti pengujian yang tersedia; tabel ini bukan verifikasi ulang atas draft lengkap.

| Yang diperiksa | Bukti dan hasil |
|---|---|
| Kontrak dan API | [`NoteRepository`](../07-week-7-clean-architecture/lib/features/notes/domain/repositories/note_repository.dart) menyediakan `fetchNotes()` dengan hasil `({List<Note> notes, Failure? failure})`. Tidak perlu API pencarian baru. |
| Aturan dependensi | [`SearchNotes`](../07-week-7-clean-architecture/lib/features/notes/domain/usecases/search_notes.dart) hanya mengimpor `Failure`, entitas `Note`, dan kontrak repository; tidak mengimpor Flutter, Dio, atau `sqflite`. |
| API Riverpod | [Provider final](../07-week-7-clean-architecture/lib/features/notes/presentation/providers/notes_providers.dart) memakai `NotifierProvider` untuk input pencarian. `StateProvider` masih ada di [provider lama](../07-week-7-clean-architecture/lib/data/providers.dart) melalui `flutter_riverpod/legacy.dart`. |
| Perilaku | Tes final mencakup hasil cocok, tidak cocok, kapitalisasi, input kosong/berspasi, dan kegagalan repository. Screenshot `05` mencatat dua tes whitespace gagal sebelum perbaikan. |

## Praktikum 3 — Debug dan Refactor

Screenshot `05` mencatat empat tes lulus dan dua gagal. Untuk kueri dengan spasi di kedua ujung, hasilnya kosong padahal satu catatan diharapkan. Tes kueri kosong atau hanya spasi juga tercantum sebagai gagal. Catatan debugging mengaitkan kegagalan dengan `query.toLowerCase()` tanpa `trim()`. Screenshot memperlihatkan hasil tes, bukan isi atau asal-usul draft yang diuji.

Kode final memakai `query.trim().toLowerCase()`. Jika hasil normalisasi kosong, use case mengembalikan daftar dari `fetchNotes()` tanpa filter. Untuk kueri lain, judul dicocokkan dengan `contains()`. `Failure` dari repository diteruskan. Suite hijau historis ditunjukkan pada screenshot `06`.

![Dua tes gagal sebelum normalisasi spasi diperbaiki](screenshots/05-bug-test-merah.png)

## AI Challenge — Catatan Review Historis

[Log AI](docs/ai-log.md) memuat parafrasa tiga temuan yang tercatat beserta level, alasan teknis, dan keputusan developer per file. Ini bukan transkrip review historis. Bukti di bawah dapat diperiksa pada proyek, tetapi tidak menunjukkan isi draft awal.

| Parafrasa temuan AI | Keputusan developer dan alasan | Bukti yang tersedia dan batasnya |
|---|---|---|
| R1 (Saran) — Pindahkan filter ke SQL. | **Ditolak.** Optimasi belum terukur dan akan memperluas perubahan ke kontrak repository, implementasi penyimpanan, dan repository palsu di tes. | `NoteRepository` tidak menyediakan metode pencarian; `SearchNotes` memakai `fetchNotes()`. Ini mendukung alasan penolakan. |
| R2 (Saran) — Hindari `StateProvider` gaya lama. | **Diterima + refactor.** Simpan input di `SearchQueryNotifier` lewat `NotifierProvider`; provider lama tidak diubah. | `rg` menemukan penggunaan API legacy pada `forceOfflineProvider`, bukan pada draft pencarian. [Provider pencarian final](../07-week-7-clean-architecture/lib/features/notes/presentation/providers/notes_providers.dart) memakai `NotifierProvider`. |
| R3 (Saran) — Perjelas empty state. | **Diterima.** Tambahkan ikon `search_off`, pesan utama, dan subteks yang menyebut kueri asli. | [Widget test](../07-week-7-clean-architecture/test/notes_search_empty_state_test.dart) dan screenshot `04` mendukung tampilan final, bukan kondisi UI pada draft awal. |

Bukti tes merah–hijau untuk bug spasi berasal dari tahap verifikasi dan debugging, bukan dari salah satu temuan AI Challenge di atas.

## AI Challenge retrospektif — dilakukan setelah implementasi Week 9

[Prompt, respons reviewer, dan verifikasi statis](docs/ai-log.md#ai-challenge-retrospektif--dilakukan-setelah-implementasi-week-9) merujuk tujuh file pada commit `903a9fe`, sebelum perbaikan lokal Tahap 4. Parent `3b3c5aa8040d7103fdd594652c355dd997082ea6` adalah baseline pra-fitur, bukan draft AI. Review statis ini tidak menjalankan aplikasi atau tes.

**Temuan utama:** hasil pencarian bisa tetap menampilkan data lama setelah mutasi karena handler hanya menginvalidasi `notesProvider`, sedangkan `searchResultsProvider` tidak bergantung padanya. Pada Tahap 4, handler tambah, hapus, dan sinkronisasi di [`notes_page.dart`](../07-week-7-clean-architecture/lib/features/notes/presentation/pages/notes_page.dart) mulai menginvalidasi kedua provider. Hasil pencarian dimuat ulang tanpa mengubah kueri. Perbaikan ini **sudah diverifikasi secara lokal, tetapi belum masuk `main`**. Lihat [tindak lanjut di AI log](docs/ai-log.md#tindak-lanjut-tahap-4--perbaikan-reaktivitas-pencarian).

**Masih terbuka:** input hanya spasi pada database kosong masih dapat menampilkan pesan tanpa hasil, dan hasil kosong masih tidak mendukung pull-to-refresh. Belum ada tes khusus untuk substring di tengah judul, kata yang hanya ada di isi catatan, atau perbedaan kolom kosong dan input spasi saat database kosong. Pembacaan seluruh daftar belum terbukti membutuhkan optimasi.

## Refactoring dan Pengujian

| Bagian | Tanggung jawab aktual |
|---|---|
| `NotesPage` | Menerima input dan menampilkan daftar, status pemuatan/gagal, atau empty state. “Belum ada catatan” adalah pesan untuk daftar kosong tanpa kueri. |
| Provider | `searchQueryProvider` menyimpan kueri asli; `searchNotesProvider` menyediakan instance `SearchNotes`; `searchResultsProvider` menjalankan use case dan menyediakan hasil asinkron. Jika input kosong, halaman memakai `notesProvider`. |
| `SearchNotes` | Menormalisasi kueri, memfilter judul di memori, dan meneruskan kegagalan repository. |
| `NoteRepository` | Menyediakan `fetchNotes()` seperti sebelumnya. Widget tidak menjalankan kueri database. |

- **6 unit test** di [`search_notes_test.dart`](../07-week-7-clean-architecture/test/search_notes_test.dart): cocok, tanpa hasil, case-insensitive, kueri kosong atau spasi saja, spasi di tepi, dan propagasi kegagalan.
- [`notes_search_empty_state_test.dart`](../07-week-7-clean-architecture/test/notes_search_empty_state_test.dart) bertambah dari **2 menjadi 9 widget test** pada Tahap 4. Selain hasil cocok dan tanpa hasil, tes memeriksa pengosongan kueri, perubahan hasil setelah tambah/hapus/sinkronisasi dengan kueri tetap aktif, serta retry dan callback refresh pada daftar biasa dan pencarian aktif.

### Bukti historis — screenshot `06`

Hasil yang direkam pada **12 Desember 2026**, sebelum perbaikan reaktivitas. Angka **23** adalah total tes pada rekaman historis, bukan hasil Tahap 4:

```text
$ dart format --set-exit-if-changed .
Formatted 36 files (0 changed) in 0.06 seconds.

$ flutter analyze
No issues found! (ran in 2.8s)

$ flutter test
00:03 +23: All tests passed!
```

![Bukti historis: format bersih, analyze tanpa temuan, dan 23 tes lulus](screenshots/06-format-analyze-test.png)

### Verifikasi perbaikan lokal — Tahap 4

| Pemeriksaan | Hasil |
|---|---|
| Sebelum perbaikan: `flutter test --no-pub --reporter expanded test/notes_search_empty_state_test.dart` | **6 lulus, 3 gagal** pada file widget test tersebut. Tiga kegagalan terjadi pada tambah, hapus, dan sinkronisasi saat kueri aktif. |
| Sesudah perbaikan: `flutter test --no-pub --reporter expanded` | **30 tes lulus** pada seluruh suite, termasuk ketiga regresi. |
| `flutter analyze --no-pub` | `No issues found! (ran in 2.5s)` |
| `git diff --check` | Lulus. |

Tidak ada uji GUI atau screenshot baru pada Tahap 4. Hasil ini dicatat dari verifikasi Tahap 4; tes dan analyzer aplikasi tidak dijalankan ulang saat sinkronisasi dokumentasi Tahap 5.

## Uji Manual Tiga Kondisi

Tampilan diperiksa langsung di aplikasi Flutter macOS. Nama bundle `week5_offline_notes.app` dipertahankan dari proyek awal; build tersebut memuat fitur pencarian Week 9. Input `TES` dan `xyz` diberikan lewat otomasi pada aplikasi asli dan diverifikasi dari screenshot jendela aplikasi.

| Kondisi | Kueri | Hasil yang terlihat |
|---|---|---|
| Pencarian berhasil | `tes` | “Tes Offline 2” lalu “Tes Offline 1”. |
| Case-insensitive | `TES` | “Tes Offline 2” lalu “Tes Offline 1”, sama persis dengan `tes`. |
| Tanpa hasil | `xyz` | Ikon `search_off`, “Tidak ada catatan yang cocok”, dan `Tidak ditemukan judul yang mengandung "xyz"`. |

![02 — Pencarian tes menampilkan Tes Offline 2 dan Tes Offline 1](screenshots/02-pencarian-berhasil.png)

![03 — Pencarian TES menampilkan dua catatan yang sama dalam urutan yang sama](screenshots/03-pencarian-case-insensitive.png)

![04 — Pencarian xyz menampilkan ikon dan pesan tanpa hasil](screenshots/04-empty-state.png)

### Pemeriksaan tambahan: kueri kosong

Untuk memenuhi skenario kueri kosong pada Codelab, kolom pencarian dikosongkan setelah uji `xyz`. Placeholder “Cari judul catatan...” muncul kembali dan “Tes Offline 2” serta “Tes Offline 1” tampil lagi. Kueri yang hanya berisi spasi tercakup di unit test.

![07 — Kolom pencarian kosong; daftar catatan kembali tampil](screenshots/07-kueri-kosong.png)

## Cara Menjalankan

Dari root repository, pada macOS dengan Flutter SDK dan toolchain macOS yang sudah disiapkan:

```bash
cd 07-week-7-clean-architecture
flutter pub get
flutter run -d macos
```

Pada halaman Offline Notes, gunakan kolom **Cari judul catatan...** di atas daftar. Gunakan dua catatan berjudul “Tes Offline 1” dan “Tes Offline 2” untuk mengulang ketiga skenario screenshot. Untuk mengulang pemeriksaan otomatis dari folder aplikasi, jalankan `dart format --set-exit-if-changed .`, `flutter analyze`, dan `flutter test`.

## Checklist Verifikasi

- [x] Prompt lima slot yang tampil di terminal didokumentasikan melalui screenshot `01` dan [log AI](docs/ai-log.md).
- [ ] Rekaman prompt yang benar-benar dikirim dan transkrip lengkap keluaran awal AI belum ditemukan pada sumber yang diperiksa; yang tersedia adalah tampilan prompt dan parafrasa keluaran.
- [ ] Verifikasi baris per baris terhadap keluaran awal belum dapat dibuktikan. Pemeriksaan kontrak, impor, dan API dapat dirujuk pada kode yang tersedia.
- [x] Pencarian judul dan empty state diterapkan tanpa memindahkan filter ke widget.
- [x] Screenshot `05` mencatat dua tes whitespace gagal; catatan debugging menjelaskan perbaikannya dan kode final memakai `trim()`.
- [x] Catatan review historis mendokumentasikan penolakan saran SQL (R1) dan keputusan per file sebagai parafrasa.
- [ ] Bukti bahwa minimal satu temuan AI Challenge historis diverifikasi pada draft lewat grep atau tes lalu diperbaiki belum tersedia. Bukti R2/R3 mendukung keputusan atau implementasi final, bukan kondisi draft yang ditinjau.
- [x] Review retrospektif dan verifikasi statis terhadap tujuh file pada commit `903a9fe` didokumentasikan terpisah dari catatan review historis.
- [x] Screenshot `06` mencatat `dart format`, `flutter analyze`, dan 23 tes lulus sebagai hasil historis.
- [x] Temuan utama diperbaiki dan diverifikasi secara lokal pada Tahap 4: tiga regresi yang sebelumnya gagal kini lulus dalam suite 30 tes. Patch belum masuk `main`.
- [x] Screenshot `02`–`04` menunjukkan pencarian berhasil, hasil yang sama untuk `TES`, dan empty state untuk `xyz`.
- [x] Uji langsung dengan kolom kosong ditunjukkan pada screenshot `07`.
- [ ] Demonstrasi mandiri tanpa AI masih perlu dilakukan. [Panduan latihan](docs/panduan-demonstrasi-mandiri.md) tersedia.

## Refleksi

1. **Bug apa yang ditemukan, dan apa buktinya?** Screenshot `05` mencatat dua tes whitespace gagal. Catatan debugging menjelaskan bahwa kueri berspasi sebelumnya dibandingkan apa adanya; kode final memakai `trim()`. Screenshot `06` menunjukkan suite historis lulus, tetapi tidak membuktikan asal-usul draft.
2. **Prompt mana yang paling membantu, dan apa yang diubah?** Prompt lima slot memberi konteks yang tidak ada pada “buatkan pencarian”: kontrak repository yang harus dipakai, letak filter, batas dependensi, dan tes minimum.
3. **Refactor apa yang dilakukan pada kode AI?** Catatan praktikum mencatat `StateProvider` sebagai rancangan awal. Implementasi akhir memakai `SearchQueryNotifier` untuk menyimpan teks asli, sementara aturan normalisasi dan pencocokan tetap di domain.
4. **Keputusan mana yang paling sulit?** Menolak filter SQL: saran itu mungkin berguna untuk data besar, tetapi belum ada pengukuran yang membenarkan perubahan lintas lapisan untuk fitur kecil ini.
