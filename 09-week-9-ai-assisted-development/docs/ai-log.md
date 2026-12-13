# AI Log — Week 9: Fitur Pencarian Judul Catatan

Catatan praktikum: 12 Desember 2026. Objek kerja: proyek
`07-week-7-clean-architecture/`, lanjutan aplikasi Offline Notes Week 5–8.
Asisten AI yang digunakan: Claude Code. Acuan:
[Codelab resmi Week 9](https://jti-polinema.github.io/flutter-codelab/09-minggu-9-ai-assisted-development-vibe-coding/index.html#0).

Praktikum 1–5 di bawah adalah **catatan historis saat implementasi**: dokumentasi prompt berdasarkan screenshot, parafrasa keluaran AI, keputusan yang dicatat, dan bukti pengujian. Transkrip lengkap interaksi awal dan draft AI historis belum ditemukan pada sumber yang diperiksa. Bagian review retrospektif di akhir adalah interaksi baru setelah implementasi; bukti itu tidak menggantikan transkrip lama.

Lihat [README Week 9](../README.md) untuk rangkuman bukti dan [panduan demonstrasi mandiri](panduan-demonstrasi-mandiri.md) untuk latihan. Panduan bukan bukti bahwa demonstrasi sudah dilakukan.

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
   screenshot tes merah mencatat kegagalan skenario tersebut, bukan isi
   draft yang diuji.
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

[Screenshot `05`](../screenshots/05-bug-test-merah.png) merekam dua tes whitespace yang gagal sebelum perbaikan. Catatan debugging mengaitkannya dengan tidak adanya `trim()`; source final menunjukkan bahwa `trim()` ditambahkan sebelum `toLowerCase()`. Screenshot ini membuktikan hasil tes yang terlihat, bukan isi atau asal-usul draft yang diuji.

---

## Praktikum 3 — Debug dan refactor

### Bukti tes merah historis

Catatan praktikum menyebut `flutter test test/search_notes_test.dart` sebagai perintah reproduksi. [Screenshot `05`](../screenshots/05-bug-test-merah.png) memperlihatkan hasil **4 tes lulus dan 2 gagal** (`+4 -2`):

- `query dengan spasi di kedua ujung tetap cocok`: daftar diharapkan berisi 1 catatan, tetapi hasilnya `[]` (panjang 0).
- `query kosong atau hanya spasi mengembalikan semua catatan`: nama tes tercantum sebagai gagal. Detail kegagalannya tidak tampil utuh; tangkapan merujuk baris 71, yang pada tes final berisi assertion untuk input spasi saja.

### Penyebab menurut catatan debugging

Cuplikan yang dicatat sebelum perbaikan (bukan kutipan dari draft AI yang telah ditemukan):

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

Catatan debugging mencatat penambahan `.trim()` sebagai perbaikannya. Kode
final memuat perubahan itu. [Screenshot `06`](../screenshots/06-format-analyze-test.png)
merekam suite hijau dan `flutter analyze` tanpa temuan setelah perbaikan.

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

## Praktikum 4 — AI Challenge (catatan review historis)

### Prompt review dalam catatan praktikum

Teks berikut disalin dari catatan praktikum yang sudah ada, bukan dari transkrip historis yang membuktikan pengirimannya.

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

---

## AI Challenge retrospektif — dilakukan setelah implementasi Week 9

Review ini adalah interaksi baru dengan reviewer AI independen setelah fitur selesai, bukan review pada Praktikum 4 di atas. Objeknya adalah snapshot final `903a9feff515f109a42a9fbe7d1906cecf2d295c`. Parent `3b3c5aa8040d7103fdd594652c355dd997082ea6` adalah baseline pra-fitur, **bukan draft AI historis**. Draft dan transkrip historis yang tidak ditemukan tidak direkonstruksi dari baseline ini.

### Prompt yang dikirim (verbatim)

````text
AI Challenge retrospektif — dilakukan setelah implementasi Week 9

Berperanlah sebagai reviewer Flutter/Dart independen. Review implementasi final pencarian judul Offline Notes di repository `244107020234-mobile-course`, hanya pada commit `903a9feff515f109a42a9fbe7d1906cecf2d295c`. Parent `3b3c5aa8040d7103fdd594652c355dd997082ea6` adalah baseline pra-fitur, bukan draft AI historis. Draft historis tidak tersedia untuk review ini.

Konteks: aplikasi Flutter feature-first/Clean Architecture, Riverpod, SQLite lokal. Berikut cuplikan dari commit final. `SearchNotes.call`:
```dart
final result = await _repository.fetchNotes();
if (result.failure != null) {
  return result;
}
final q = query.trim().toLowerCase();
if (q.isEmpty) {
  return result;
}
final filtered = result.notes
    .where((note) => note.title.toLowerCase().contains(q))
    .toList();
return (notes: filtered, failure: null);
```
`NotesPage.build`:
```dart
final query = ref.watch(searchQueryProvider);
final notes = query.isEmpty
    ? ref.watch(notesProvider)
    : ref.watch(searchResultsProvider);
```
`_NotesContent` menentukan `final searching = query.isNotEmpty;`. Pada cabang error, retry menginvalidasi `searching ? searchResultsProvider : notesProvider`. Pada cabang data berisi item, refresh memakai `.future` dari pilihan yang sama. Cabang `items.isEmpty` kembali lebih awal dan menampilkan pesan umum atau pesan tanpa hasil sesuai `searching`.

Ambil source lengkap dengan `git --no-pager show 903a9feff515f109a42a9fbe7d1906cecf2d295c:<path>` dari direktori kerja repository. Gunakan hanya path ini (relatif terhadap `07-week-7-clean-architecture/`):
- `lib/features/notes/domain/usecases/search_notes.dart`
- `lib/features/notes/domain/repositories/note_repository.dart`
- `lib/features/notes/data/repositories/note_repository_impl.dart`
- `lib/features/notes/presentation/providers/notes_providers.dart`
- `lib/features/notes/presentation/pages/notes_page.dart`
- `test/search_notes_test.dart`
- `test/notes_search_empty_state_test.dart`

Nilai pemisahan UI, provider, use case, dan repository; `fetchNotes()` dan filter di domain; `trim()` dan `toLowerCase()`; kueri kosong atau hanya spasi; empty state umum versus no-result; retry dan refresh saat pencarian aktif; serta cakupan unit test dan widget test. Beri temuan atau saran hanya jika didukung analisis. Untuk setiap temuan, beri level (blocker/saran), rujukan file dan baris, kondisi yang memunculkan masalah, dampak, dan rekomendasi. Bedakan bug yang dapat ditelusuri dari source, kesenjangan tes, dan optimasi yang butuh data; tidak ada kuota temuan atau penolakan. Jika suatu aspek sudah benar, sebutkan singkat. Jangan mengklaim hasil runtime.

Batas: review statis saja. Jangan membaca salinan source dari working tree, riwayat percakapan, atau data privat; jangan menulis file, menjalankan tes/formatter, mengakses jaringan, ataupun menjalankan operasi Git selain pembacaan snapshot tersebut. Tulis respons dalam bahasa Indonesia, maksimal 700 kata agar bisa dikutip utuh. Kirim seluruh teks respons review sebagai satu pesan `SendMessage` ke `main` untuk memungkinkan penyalinan verbatim. Gunakan teks persis sama pada respons akhir, tanpa meringkas.
````

### Respons akhir reviewer yang diterima (verbatim)

Tautan absolut di dalam kutipan adalah bagian dari teks asli, bukan tautan navigasi dokumen. Rujukan yang dapat dibuka dari repository ada pada verifikasi setelah kutipan.

```markdown
## Review statis — Offline Notes, commit `903a9fe`

Review ini hanya mencakup tujuh file pada snapshot commit final. Parent adalah baseline pra-fitur, bukan draft AI; tidak ada perbandingan dengan draft historis. Aplikasi dan tes tidak dijalankan.

**Yang sudah tepat.** UI menangani input dan tampilan; [provider]([path lokal disamarkan]) merangkai dependensi dan meneruskan kegagalan ke state error. [`SearchNotes`]([path lokal disamarkan]) bergantung pada [kontrak repository]([path lokal disamarkan]), bukan SQLite. Use case meneruskan kegagalan `fetchNotes()`, memakai `trim()` dan `toLowerCase()` untuk pencarian substring judul, serta mengembalikan seluruh daftar bila kueri kosong setelah `trim()`. Filter mempertahankan urutan terbaru dari [repository SQLite]([path lokal disamarkan]). Retry pada cabang error dan refresh pada cabang berisi item sudah menargetkan provider yang sedang ditampilkan.

### Temuan dari source

1. **Blocker — hasil pencarian tidak ikut diperbarui setelah mutasi.** [`notes_page.dart:19–39, 59, 64–67`]([path lokal disamarkan]) hanya menginvalidasi provider daftar untuk data catatan, sementara [`searchResultsProvider:50–61`]([path lokal disamarkan]) tidak bergantung padanya. Saat kueri tetap aktif, catatan baru yang cocok tidak muncul dan catatan yang berhasil dihapus bisa tetap tampil. Sinkronisasi juga hanya menginvalidasi daftar; dampaknya pada hasil bergantung pada apakah data berubah. Invalidasi kedua provider setelah perubahan data, atau gunakan satu sumber data reaktif untuk keduanya.
2. **Saran — kueri spasi saja salah diklasifikasikan di UI.** [`notes_page.dart:64–67, 161–197`]([path lokal disamarkan]) memeriksa string mentah. Untuk `"   "` dan basis data kosong, UI memilih provider pencarian dan menampilkan pesan “Tidak ada catatan yang cocok”, padahal domain memperlakukan kueri itu sebagai kosong. Turunkan status pencarian dari `query.trim().isNotEmpty` sekali dan gunakan untuk pemilihan provider, pesan kosong, retry, dan refresh. Pertahankan `trim()` di domain.
3. **Saran — hasil kosong tidak bisa di-refresh tanpa mengubah kueri.** [`notes_page.dart:181–207`]([path lokal disamarkan]) mengembalikan tampilan kosong sebelum memasang `RefreshIndicator`. Jika hasil kosong dan data kemudian berubah, pengguna tidak dapat memuat ulang dengan gestur yang tersedia pada daftar berisi item. Sediakan tombol muat ulang atau tempatkan tampilan kosong dalam area gulir yang mendukung refresh.

### Cakupan tes dan optimasi

- **Saran — kesenjangan tes.** [`search_notes_test.dart:42–87`]([path lokal disamarkan]) mencakup kecocokan, kapitalisasi, spasi, tanpa hasil, dan kegagalan. Tambahkan kecocokan di tengah judul serta kata yang hanya ada di isi untuk membedakan substring judul dari pencarian awalan atau isi. [`notes_search_empty_state_test.dart:30–74`]([path lokal disamarkan]) mencakup hasil cocok dan tanpa hasil, tetapi belum membedakan daftar kosong biasa dari kueri spasi, atau memverifikasi pembaruan setelah mutasi, retry, dan refresh saat pencarian aktif. Tambahkan skenario tersebut dengan fake repository yang dapat berubah dan gagal.
- **Saran — optimasi bersyarat, bukan bug.** [`notes_providers.dart:39–60`]([path lokal disamarkan]) meneruskan perubahan input aktif ke use case, yang mengambil dan memfilter seluruh daftar. Ini masuk akal untuk koleksi kecil. Jika pengukuran pada volume realistis menunjukkan latensi atau pembacaan berlebih, pertimbangkan debounce, pemakaian ulang daftar, atau filter di SQLite dengan semantik pencocokan yang tetap setara.
```

### Verifikasi terhadap commit final

Rujukan baris di tabel diperiksa lewat `git show` pada `903a9fe`, bukan salinan working tree. Tautan relatif membantu membuka file; angka baris merujuk pada snapshot tersebut. Penilaian berikut bukan keputusan developer untuk menerapkan perubahan.

| Temuan | Bukti dan penilaian |
|---|---|
| Hasil pencarian tidak diperbarui setelah mutasi | [`notes_page.dart`](../../07-week-7-clean-architecture/lib/features/notes/presentation/pages/notes_page.dart) baris 19–39 dan 59 menginvalidasi `notesProvider` untuk daftar; baris 64–67 memilih `searchResultsProvider` saat kueri aktif. [`notes_providers.dart`](../../07-week-7-clean-architecture/lib/features/notes/presentation/providers/notes_providers.dart) baris 35–37 dan 50–61 menunjukkan bahwa hasil pencarian tidak bergantung pada `notesProvider`. **Celah terkonfirmasi secara statis** untuk jalur tambah dan hapus setelah operasi berhasil, jika kueri tidak berubah. Dampak sinkronisasi bergantung pada apakah data berubah. Ini prioritas tindak lanjut tertinggi; label *blocker* adalah penilaian reviewer, bukan status PR. |
| Kueri spasi saja di UI | `notes_page.dart` baris 64–67 dan 161–197 membaca teks mentah; [`search_notes.dart`](../../07-week-7-clean-architecture/lib/features/notes/domain/usecases/search_notes.dart) baris 16–19 memperlakukan hasil `trim()` yang kosong sebagai tanpa filter. **Inkonsistensi UI terkonfirmasi** saat daftar kosong: `''` menampilkan “Belum ada catatan”, sedangkan input spasi menampilkan “Tidak ada catatan yang cocok”. Ini berbeda dari bug historis di use case. |
| Pull-to-refresh pada cabang data kosong | `notes_page.dart` baris 181–200 kembali sebelum `RefreshIndicator` pada baris 203–207. **Gestur tidak tersedia pada cabang ini**; saran UX, bukan klaim bahwa pemuatan ulang mustahil melalui jalur lain. Retry pada cabang error dan refresh pada cabang berisi item tetap merujuk provider aktif. |
| Kesenjangan tes | [`search_notes_test.dart`](../../07-week-7-clean-architecture/test/search_notes_test.dart) baris 35–87 tidak membedakan pencocokan di tengah judul dari pencocokan awalan atau di isi. [`notes_search_empty_state_test.dart`](../../07-week-7-clean-architecture/test/notes_search_empty_state_test.dart) baris 30–74 hanya menguji hasil cocok dan tanpa hasil. **Kesenjangan cakupan pada tes yang dibaca**, bukan hasil tes gagal. Tes regresi mutasi saat kueri aktif dan `''` versus spasi pada daftar kosong layak diprioritaskan. |
| Pengambilan seluruh daftar | `notes_providers.dart` baris 39–60 menjalankan use case saat kueri berubah; `search_notes.dart` baris 10–24 mengambil daftar sebelum memfilter; [`note_repository_impl.dart`](../../07-week-7-clean-architecture/lib/features/notes/data/repositories/note_repository_impl.dart) baris 14–23 membaca dari SQLite. **Mekanisme terbukti, masalah performa belum terbukti.** Tunda optimasi sampai ada pengukuran yang menunjukkan kebutuhan. |

Pemisahan tanggung jawab juga sesuai dengan source: UI menerima input dan merender hasil, provider merangkai dependensi serta state error, dan use case hanya bergantung pada [kontrak `NoteRepository`](../../07-week-7-clean-architecture/lib/features/notes/domain/repositories/note_repository.dart) untuk membaca daftar. Filter tidak mengubah urutan `updated_at DESC` yang diterima dari repository.

**Batas review:** pemeriksaan ini statis. Tidak ada pengujian ulang, pengukuran performa, atau perubahan kode berdasarkan temuan retrospektif. Review tidak membuktikan isi draft lama, verifikasi terhadap draft, atau perbaikan atas temuan baru. Screenshot `05` dan `06` tetap merupakan bukti debugging dan pengujian historis, bukan verifikasi runtime untuk temuan retrospektif.

## Tindak lanjut Tahap 4 — perbaikan reaktivitas pencarian

Bagian di atas mencatat apa yang diperiksa saat review statis tujuh file pada snapshot `903a9fe`, sebelum patch ini. **Temuan utama kemudian diperbaiki dan diverifikasi di working tree lokal pada Tahap 4. Patch belum masuk `main`.**

- **Penyebab:** `notesProvider` dan `searchResultsProvider` adalah dua jalur pembacaan terpisah. Menginvalidasi `notesProvider` saja tidak memicu pemuatan ulang hasil pencarian jika kueri tetap sama.
- **Perbaikan:** Handler tambah, hapus, dan sinkronisasi di [`notes_page.dart`](../../07-week-7-clean-architecture/lib/features/notes/presentation/pages/notes_page.dart) kini memanggil `ref.invalidate(searchResultsProvider)` selain `ref.invalidate(notesProvider)`. Provider yang sedang diamati mengambil ulang data; kueri, kontrak repository, use case, retry, dan refresh tidak diubah.
- **Tes:** [`notes_search_empty_state_test.dart`](../../07-week-7-clean-architecture/test/notes_search_empty_state_test.dart) bertambah dari dua menjadi sembilan widget test. Repository palsu berbagi data agar pengujian dapat memeriksa hasil kosong yang terisi setelah tambah, hasil yang hilang setelah hapus, serta indikator “Belum tersinkron” yang hilang setelah sinkronisasi simulasi sementara judul tetap tampil. Tes juga memeriksa retry dan callback refresh pada daftar biasa dan pencarian aktif.

| Pemeriksaan Tahap 4 | Hasil |
|---|---|
| Sebelum patch: `flutter test --no-pub --reporter expanded test/notes_search_empty_state_test.dart` | **6 lulus, 3 gagal** pada file widget test tersebut. Kegagalan terletak pada skenario tambah, hapus, dan sinkronisasi dengan kueri aktif. |
| Sesudah patch: `flutter test --no-pub --reporter expanded` | **30 tes lulus** pada seluruh suite, termasuk ketiga regresi. |
| `flutter analyze --no-pub` | `No issues found! (ran in 2.5s)` |
| `git diff --check` | Lulus tanpa diagnostik whitespace. |

Verifikasi ini menggunakan tes otomatis dan pemeriksaan statis, bukan uji GUI, gestur refresh manual, atau demonstrasi mandiri. Tidak ada screenshot baru. [Screenshot `06`](../screenshots/06-format-analyze-test.png) tetap merekam **23 tes historis**, bukan 30 tes Tahap 4. Perintah aplikasi tidak diulang pada Tahap 5.

**Masih terbuka:** input spasi pada database kosong masih dapat menampilkan pesan tanpa hasil, dan cabang hasil kosong masih tidak menyediakan pull-to-refresh. Belum ada tes khusus untuk kecocokan di tengah judul, kata yang hanya ada di isi, atau perbedaan kolom kosong dan input spasi ketika database kosong. Pengambilan seluruh daftar belum dioptimalkan karena belum ada pengukuran yang menunjukkan kebutuhan.
