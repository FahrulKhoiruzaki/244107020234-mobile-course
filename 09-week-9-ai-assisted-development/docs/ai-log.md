# AI Log — Week 9: Fitur Pencarian Judul Catatan

Catatan praktikum: 12 Desember 2026. Objek kerja: proyek
`07-week-7-clean-architecture/`, lanjutan aplikasi Offline Notes Week 5–8.
Asisten AI yang digunakan: Claude Code. Acuan:
[Codelab resmi Week 9](https://jti-polinema.github.io/flutter-codelab/09-minggu-9-ai-assisted-development-vibe-coding/index.html#0).

Log ini memuat dokumentasi prompt, parafrasa keluaran AI, dan bukti verifikasi.
Transkrip lengkap keluaran awal AI belum ditemukan pada sumber yang diperiksa.
Bukti dan hasil utama dirangkum di [README Week 9](../README.md).

---

## Praktikum 1 — Prompt dan context engineering

Codelab mengajarkan formula prompt lima slot: **Peran, Konteks, Tugas,
Batas, Output**.

### Dokumentasi prompt berdasarkan bukti screenshot

[Screenshot `01`](../screenshots/01-prompt-dan-konteks.png) menunjukkan
prompt lima slot yang tampil di terminal, bukan bukti bahwa prompt dikirim
ke AI atau menghasilkan respons tertentu. Versi di bawah menjabarkan isi
kelima slot, bukan transkripsi kata demi kata. Misalnya, screenshot menulis
“Riverpod 3.4.3, sqflite”, sedangkan versi ini menambahkan fungsi keduanya.

> **Peran:** Bertindaklah sebagai senior Flutter developer yang memegang
> prinsip Clean Architecture.
>
> **Konteks:** Proyek Flutter memakai arsitektur feature-first
> (`domain/data/presentation` per fitur), Riverpod 3.4.3 untuk state
> management dan DI, sqflite untuk penyimpanan lokal. Fitur `notes` sudah
> punya kontrak:
>
> ```dart
> // lib/features/notes/domain/repositories/note_repository.dart
> abstract interface class NoteRepository {
>   Future<({List<Note> notes, Failure? failure})> fetchNotes();
>   Future<({Note? note, Failure? failure})> addNote({
>     required String title,
>     String body = '',
>   });
> }
> ```
>
> Use case yang sudah ada (`GetNotes`, `AddNote`) mengembalikan record
> `({... data, Failure? failure})` tanpa melempar exception. UI membaca data
> lewat `notesProvider` (FutureProvider) dan menampilkan daftar di
> `NotesPage`.
>
> **Tugas:** Tambahkan fitur pencarian judul catatan dengan empty state:
> ada kolom pencarian di halaman catatan, pencarian tidak membedakan huruf
> besar/kecil, dan saat hasil kosong tampil empty state yang jelas.
>
> **Batas:** Jangan ubah arsitektur dan jangan memindahkan file. Logika
> filter harus di domain layer (use case murni, tanpa import Flutter),
> bukan di widget. Jangan menambah dependency baru. Jangan mengubah
> perilaku fitur yang sudah ada (tambah, hapus, sinkronisasi). Perubahan
> kode sekecil mungkin.
>
> **Output:** (1) kode use case pencarian, (2) perubahan minimal di
> provider dan halaman, (3) test: minimal 1 unit test pencarian berhasil,
> 1 unit test tanpa hasil, 1 widget test empty state, (4) cara menguji
> manual.

### Ringkasan/parafrasa keluaran awal AI

Catatan praktikum merangkum usulan berikut; bagian ini bukan transkrip verbatim:

1. Use case baru `SearchNotes` di `domain/usecases/search_notes.dart`:
   memanggil `repository.fetchNotes()`, memfilter judul tanpa membedakan
   kapitalisasi, lalu mengembalikan record `({List<Note> notes, Failure? failure})`.
   Kueri kosong atau hanya spasi diharapkan mengembalikan semua catatan;
   tes merah menunjukkan bahwa draft belum memenuhi perilaku untuk kueri
   yang hanya berisi spasi.
2. Dua provider kecil: `searchQueryProvider` (`StateProvider`) untuk teks
   kueri dan `searchNotesProvider` (`FutureProvider`) untuk hasil pencarian.
3. Kolom `TextField` pencarian di `NotesPage` tepat di atas daftar, dan
   `_NotesContent` menampilkan pesan empty state saat hasil kosong.
4. Tes `search_notes_test.dart` dengan repository palsu seperti pola tes
   yang sudah ada, ditambah widget test empty state.

---

## Praktikum 2 — Generate dan verify

### Pemeriksaan terhadap kode dan bukti yang tersedia

Tabel berikut merangkum pemeriksaan kontrak, impor, dan API terhadap proyek.
Pemeriksaan ini tidak membuktikan bahwa seluruh draft awal telah diperiksa
baris demi baris.

| Cek | Perintah / cara | Hasil |
|---|---|---|
| Kontrak `NoteRepository` yang dibutuhkan draft | `domain/repositories/note_repository.dart` | `fetchNotes()` dan `addNote()` tersedia dengan tipe record yang disebutkan dalam prompt. |
| Domain bebas dari Flutter, Dio, dan `sqflite` | Cek baris `import` pada `domain/usecases/search_notes.dart`. | Use case hanya mengimpor `Failure`, entitas `Note`, dan kontrak repository. |
| Tipe record `{(...)}` | Cek batas SDK di `pubspec.yaml`: `^3.13.2`. | Records tersedia sejak Dart 3.0. |
| Ketersediaan `StateProvider` | `pubspec.yaml`: `^3.4.3`; `pubspec.lock` saat audit: `3.5.0`. Cek `StateProvider` di `lib/data/providers.dart`. | `forceOfflineProvider` menggunakan API legacy; state pencarian final memilih `NotifierProvider`. |
| Pola repository palsu untuk tes | Cek `test/get_notes_test.dart`. | Pola `FakeNoteRepository` dapat dipakai untuk menguji use case tanpa database. |

### Bukti bug yang diwajibkan Codelab

**Bug nyata ditemukan pada draft AI, dibuktikan dengan test merah.**

1. *Reproduksi:* jalankan `flutter test test/search_notes_test.dart` pada
   draft awal, dengan tes `" Belanja "` dan masukan yang hanya berisi spasi.
2. *Hasil:* kedua tes gagal. Draft tidak menemukan “Belanja Harian” untuk
   kueri ber-spasi dan mengembalikan daftar kosong untuk masukan spasi saja.
3. *Penyebab:* draft memakai `query.toLowerCase()` tanpa menghapus spasi tepi.
4. *Perbaikan:* `final q = query.trim().toLowerCase();`. Kedua tes lulus
   sesudah perubahan tanpa mengubah ekspektasinya.

[Lihat output tes merah yang direkam](../screenshots/05-bug-test-merah.png).

---

## Praktikum 3 — Debug dan refactor

### Reproduksi

```bash
flutter test test/search_notes_test.dart
# GAGAL pada test "query dengan spasi di ujung tetap cocok"
```

Ringkasan output historis sebelum perbaikan: **4 tes lulus dan 2 gagal**
(`+4 -2`, lihat [screenshot `05`](../screenshots/05-bug-test-merah.png)).

- `query dengan spasi di kedua ujung tetap cocok`: daftar yang diharapkan
  berisi 1 catatan, tetapi hasilnya `[]` (panjang 0).
- `query kosong atau hanya spasi mengembalikan semua catatan`: bagian tes
  dengan kueri yang hanya berisi spasi gagal.

Dua test merah sekaligus: query ber-spasi tidak cocok, dan query yang hanya
berisi spasi malah mengembalikan list kosong padahal seharusnya semua
catatan (karena `q.isEmpty` tidak pernah true — `'   '` bukan string kosong).

### Penyebab

Draft AI memfilter:

```dart
final q = query.toLowerCase(); // TANPA trim
```

`'belanja harian'.contains(' belanja ')` → `false`, sehingga query yang
pengguna ketik dengan spasi ikut tidak pernah cocok.

### Ilustrasi tes untuk kueri dengan spasi di kedua ujung

Cuplikan ini menyederhanakan fixture; lihat [file tes final](../../07-week-7-clean-architecture/test/search_notes_test.dart) untuk kode lengkap.

```dart
test('query dengan spasi di kedua ujung tetap cocok', () async {
  final repo = FakeNoteRepository(items: [
    Note(title: 'Belanja Harian', updatedAt: updatedAt),
  ]);

  final result = await SearchNotes(repo).call(' Belanja ');

  expect(result.notes, hasLength(1)); // MERAH sebelum fix: hasLength(0)
});
```

### Perbaikan (perubahan sekecil mungkin)

```dart
final q = query.trim().toLowerCase();
```

Hanya menambah `.trim()`. Setelah perbaikan: seluruh test hijau,
`flutter analyze` bersih.

### Refactor / penempatan tanggung jawab

- **Widget (`notes_page.dart`):** hanya kolom input + menampilkan hasil /
  empty state. Tidak ada logika filter.
- **Provider (`notes_providers.dart`):** `searchQueryProvider` menyimpan
  teks asli, `searchNotesProvider` menyediakan instance use case, dan
  `searchResultsProvider` memanggil use case untuk menghasilkan daftar.
- **Use case (`SearchNotes`):** satu-satunya tempat aturan pencarian
  (trim, case-insensitive, query kosong = tampilkan semua).
- **Repository:** tidak berubah — tetap `fetchNotes()`.

---

## Praktikum 4 — AI Challenge (review kode pencarian)

### Prompt review dalam catatan praktikum

> Bertindaklah sebagai senior Flutter developer. Review kode fitur
> pencarian catatan berikut dalam konteks arsitektur proyek (feature-first
> Clean Architecture, Riverpod, sqflite): `domain/usecases/search_notes.dart`,
> provider `searchQueryProvider`/`searchNotesProvider` di
> `notes_providers.dart`, dan perubahan UI di `notes_page.dart`. Fokus pada
> kebenaran (edge case), arsitektur (dependency rule), dan test. Berikan
> tepat 3 temuan dengan level blocker/saran, alasan teknis, dan usulan
> perbaikan.

### Ringkasan/parafrasa keluaran AI untuk review

Tabel ini merangkum catatan review, bukan kutipan verbatim. Kolom keputusan
mencatat pilihan developer; kolom bukti menjelaskan apa yang dapat diverifikasi.

| # | Level | Parafrasa temuan dan alasan | Keputusan developer | Bukti yang tersedia dan batasnya |
|---|---|---|---|---|
| R1 | Saran | `SearchNotes` memfilter di memori setelah mengambil semua catatan; filter SQL (`WHERE title LIKE`) diusulkan untuk tabel besar. | **Ditolak** — belum ada pengukuran yang membenarkan perubahan kontrak, implementasi SQLite, dan repository palsu di tes. | Kontrak `NoteRepository` menyediakan `fetchNotes()`, bukan API filter judul. Use case final memfilter hasil `fetchNotes()`. |
| R2 | Saran | Catatan review menyebut `StateProvider` untuk kueri dan menyarankan `NotifierProvider` agar tidak menambah pemakaian API legacy. | **Diterima + refactor** — gunakan `SearchQueryNotifier` lewat `NotifierProvider` tanpa mengubah provider lama. | Dari folder aplikasi, `rg -n -e StateProvider -e legacy.dart lib/data/providers.dart` menunjukkan impor legacy dan pemakaiannya pada `forceOfflineProvider`. Kode pencarian final menunjukkan `NotifierProvider`; bukti ini tidak menunjukkan isi provider pencarian pada draft. |
| R3 | Saran | Catatan review menggambarkan empty state sebagai teks polos dan menyarankan ikon serta subteks agar pengguna tahu pencarian mana yang tidak cocok. | **Diterima** — tampilkan ikon `Icons.search_off`, judul, dan subteks berisi kueri asli. | Tes `xyz` di `test/notes_search_empty_state_test.dart` memeriksa ketiga elemen, dan [screenshot `04`](../screenshots/04-empty-state.png) menunjukkan tampilan final. Keduanya tidak menunjukkan kondisi UI sebelum revisi. |

Bukti bahwa minimal satu temuan review diverifikasi lewat grep atau tes pada
versi sebelum perbaikan lalu diperbaiki belum tersedia. Tes merah–hijau untuk
bug spasi adalah bukti tahap verifikasi dan debugging, bukan bukti AI Challenge.

### Keputusan per file

| File | Keputusan |
|---|---|
| `domain/usecases/search_notes.dart` | Terima + refactor (tambah `trim()` setelah bug terbukti) |
| `presentation/providers/notes_providers.dart` | Terima + refactor (`NotifierProvider` alih-alih `StateProvider`) |
| `presentation/pages/notes_page.dart` | Terima + refactor (empty state diperjelas) |
| `test/search_notes_test.dart` | Terima (pola sama dengan test yang ada) |
| `test/notes_search_empty_state_test.dart` | Terima (tes final meng-override provider untuk mengisolasi UI dari penyimpanan) |

---

## Praktikum 5 — Refactoring dan testing

### Pemeriksaan akhir

- `SearchNotes.call` memuat aturan filter yang bisa diuji tanpa widget atau
  database. Pencarian `toLowerCase` dan `contains(` pada `NotesPage` tidak
  menemukan logika filter di widget.
- `search_notes.dart` hanya mengimpor tipe `Failure`, entitas `Note`, dan
  kontrak repository. `NotesPage` membaca hasil dari `searchResultsProvider`.
- Cakupan: 6 unit test pencarian dan 2 widget test; total suite 23 tes.
  [Bukti hasil format, analyze, dan test](../screenshots/06-format-analyze-test.png).

### Hasil perintah (dijalankan 12 Des 2026)

```
$ dart format --set-exit-if-changed .
Formatted 36 files (0 changed) in 0.06 seconds.

$ flutter analyze
No issues found! (ran in 2.8s)

$ flutter test
00:03 +23: All tests passed!
```

Catatan: saat `dart format` pertama kali dijalankan setelah menulis kode,
2 file baru (test) ikut diformat. Setelah itu `--set-exit-if-changed`
bersih — masalah styling tertangkap otomatis, bukan dibiarkan.

### Uji langsung di aplikasi macOS

| Kueri | Hasil yang terlihat | Bukti |
|---|---|---|
| `tes` | “Tes Offline 2” lalu “Tes Offline 1”. | [Screenshot 02](../screenshots/02-pencarian-berhasil.png) |
| `TES` | Dua catatan yang sama dalam urutan yang sama. | [Screenshot 03](../screenshots/03-pencarian-case-insensitive.png) |
| `xyz` | Ikon `search_off`, pesan “Tidak ada catatan yang cocok”, dan subteks berisi `xyz`. | [Screenshot 04](../screenshots/04-empty-state.png) |
| Kosong setelah `xyz` | Placeholder kembali tampil dan kedua catatan muncul lagi. | [Screenshot 07](../screenshots/07-kueri-kosong.png) |

`TES`, `xyz`, dan pengosongan kolom diperiksa lewat otomasi pada jendela
aplikasi asli. Pemeriksaan ini tidak mengulang `dart format`,
`flutter analyze`, atau `flutter test` yang tercatat di atas.
