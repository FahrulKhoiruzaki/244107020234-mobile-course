# Minggu 9 — AI-Assisted Development (Vibe Coding)

Praktikum ini menambahkan satu fitur pada **Offline Notes**: pencarian berdasarkan judul yang tidak membedakan huruf besar dan kecil, beserta tampilan ketika tidak ada hasil (*empty state*). Aplikasi melanjutkan proyek Week 5–8; kode tetap berada di [`07-week-7-clean-architecture/`](../07-week-7-clean-architecture/). Folder Week 9 berisi laporan, [log interaksi AI](docs/ai-log.md), dan screenshot bukti.

Acuan: [Codelab resmi JTI Polinema — Minggu 9: AI-Assisted Development / Vibe Coding](https://jti-polinema.github.io/flutter-codelab/09-minggu-9-ai-assisted-development-vibe-coding/index.html#0).

**Stack:** Flutter untuk UI macOS, Dart (`^3.13.2`), Riverpod untuk state dan dependency injection, SQLite melalui `sqflite` untuk data lokal, dan Dio untuk alur jaringan yang sudah ada. `pubspec.yaml` menetapkan `flutter_riverpod: ^3.4.3`; `pubspec.lock` saat audit mencatat versi `3.5.0`. Pencarian tidak menambah dependency dan tidak memanggil Dio atau SQLite langsung dari UI.

## Praktikum 1 — Prompt dan Context Engineering

Claude Code digunakan untuk mengusulkan implementasi dan meninjau hasilnya. Alurnya: **prompt → generate → verify → test → refactor → explain**. Saran AI diperiksa terhadap kontrak dan kode proyek sebelum dipakai.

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
| Perilaku | Tes membedakan hasil cocok, tidak cocok, kapitalisasi, input kosong/berspasi, dan kegagalan repository. Dua tes whitespace menemukan bug pada draft. |

## Praktikum 3 — Debug dan Refactor

Draft awal menggunakan `query.toLowerCase()` tanpa `trim()`. Akibatnya, `" Belanja "` gagal menemukan “Belanja Harian”, dan input yang berisi spasi saja menghasilkan daftar kosong alih-alih menampilkan semua catatan. Bug diisolasi di use case dan direproduksi dengan `flutter test test/search_notes_test.dart`.

Sebelum perbaikan, empat tes lulus dan dua gagal. Perbaikannya hanya menambahkan `trim()` sebelum `toLowerCase()`; ekspektasi tes tidak diubah. Jika hasil normalisasi kosong, use case mengembalikan daftar dari `fetchNotes()` tanpa filter. Untuk kueri lain, judul dicocokkan dengan `contains()`. `Failure` dari repository diteruskan.

![Dua tes gagal sebelum normalisasi spasi diperbaiki](screenshots/05-bug-test-merah.png)

## AI Challenge — Review Kode

[Log AI](docs/ai-log.md) memuat parafrasa tiga temuan beserta level, alasan teknis, dan keputusan developer per file. Bukti di bawah menunjukkan apa yang dapat diperiksa pada proyek; tidak semuanya menggambarkan kondisi draft awal.

| Parafrasa temuan AI | Keputusan developer dan alasan | Bukti yang tersedia dan batasnya |
|---|---|---|
| R1 (Saran) — Pindahkan filter ke SQL. | **Ditolak.** Optimasi belum terukur dan akan memperluas perubahan ke kontrak repository, implementasi penyimpanan, dan repository palsu di tes. | `NoteRepository` tidak menyediakan metode pencarian; `SearchNotes` memakai `fetchNotes()`. Ini mendukung alasan penolakan. |
| R2 (Saran) — Hindari `StateProvider` gaya lama. | **Diterima + refactor.** Simpan input di `SearchQueryNotifier` lewat `NotifierProvider`; provider lama tidak diubah. | `rg` menemukan penggunaan API legacy pada `forceOfflineProvider`, bukan pada draft pencarian. [Provider pencarian final](../07-week-7-clean-architecture/lib/features/notes/presentation/providers/notes_providers.dart) memakai `NotifierProvider`. |
| R3 (Saran) — Perjelas empty state. | **Diterima.** Tambahkan ikon `search_off`, pesan utama, dan subteks yang menyebut kueri asli. | [Widget test](../07-week-7-clean-architecture/test/notes_search_empty_state_test.dart) dan screenshot `04` mendukung tampilan final, bukan kondisi UI pada draft awal. |

Bukti tes merah–hijau untuk bug spasi berasal dari tahap verifikasi dan debugging, bukan dari salah satu temuan AI Challenge di atas.

## Refactoring dan Pengujian

| Bagian | Tanggung jawab aktual |
|---|---|
| `NotesPage` | Menerima input dan menampilkan daftar, status pemuatan/gagal, atau empty state. “Belum ada catatan” adalah pesan untuk daftar kosong tanpa kueri. |
| Provider | `searchQueryProvider` menyimpan kueri asli; `searchNotesProvider` menyediakan instance `SearchNotes`; `searchResultsProvider` menjalankan use case dan menyediakan hasil asinkron. Jika input kosong, halaman memakai `notesProvider`. |
| `SearchNotes` | Menormalisasi kueri, memfilter judul di memori, dan meneruskan kegagalan repository. |
| `NoteRepository` | Menyediakan `fetchNotes()` seperti sebelumnya. Widget tidak menjalankan kueri database. |

- **6 unit test** di [`search_notes_test.dart`](../07-week-7-clean-architecture/test/search_notes_test.dart): cocok, tanpa hasil, case-insensitive, kueri kosong atau spasi saja, spasi di tepi, dan propagasi kegagalan.
- **2 widget test** di [`notes_search_empty_state_test.dart`](../07-week-7-clean-architecture/test/notes_search_empty_state_test.dart): `xyz` menampilkan ikon dan kedua teks empty state; `BELANJA` menampilkan catatan, bukan empty state.

Hasil yang direkam pada **12 Desember 2026** (tidak dijalankan ulang saat audit dokumentasi):

```text
$ dart format --set-exit-if-changed .
Formatted 36 files (0 changed) in 0.06 seconds.

$ flutter analyze
No issues found! (ran in 2.8s)

$ flutter test
00:03 +23: All tests passed!
```

![Bukti format bersih, analyze tanpa temuan, dan 23 tes lulus](screenshots/06-format-analyze-test.png)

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
- [x] Bug normalisasi spasi pada tahap verifikasi dibuktikan dengan tes merah dan diperbaiki dengan perubahan kecil.
- [x] Satu saran review ditolak dengan alasan teknis (R1); keputusan developer per file dicatat.
- [ ] Bukti bahwa minimal satu temuan AI Challenge diverifikasi pada draft lewat grep atau tes lalu diperbaiki belum tersedia. Bukti R2/R3 mendukung keputusan atau implementasi final, bukan kondisi draft yang ditinjau.
- [x] Bukti `dart format`, `flutter analyze`, dan 23 tes lulus tercantum sebagai hasil historis.
- [x] Screenshot `02`–`04` menunjukkan pencarian berhasil, hasil yang sama untuk `TES`, dan empty state untuk `xyz`.
- [x] Uji langsung dengan kolom kosong ditunjukkan pada screenshot `07`.
- [ ] Kemampuan menjelaskan alur fitur dan keputusan teknis tanpa bantuan AI masih perlu didemonstrasikan.

## Refleksi

1. **Bug AI apa yang ditemukan, dan bagaimana membuktikannya?** Draft memperlakukan kueri berspasi sebagai teks literal. Dua tes gagal sebelum `trim()` ditambahkan dan lulus sesudah perbaikan tanpa mengubah ekspektasinya.
2. **Prompt mana yang paling membantu, dan apa yang diubah?** Prompt lima slot memberi konteks yang tidak ada pada “buatkan pencarian”: kontrak repository yang harus dipakai, letak filter, batas dependensi, dan tes minimum.
3. **Refactor apa yang dilakukan pada kode AI?** Catatan praktikum mencatat `StateProvider` sebagai rancangan awal. Implementasi akhir memakai `SearchQueryNotifier` untuk menyimpan teks asli, sementara aturan normalisasi dan pencocokan tetap di domain.
4. **Keputusan mana yang paling sulit?** Menolak filter SQL: saran itu mungkin berguna untuk data besar, tetapi belum ada pengukuran yang membenarkan perubahan lintas lapisan untuk fitur kecil ini.
