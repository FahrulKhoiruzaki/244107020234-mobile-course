# Week 7 — Clean Architecture

## Identitas

- **Nama:** Fahrul Khoiruzaki
- **NIM:** 244107020234
- **Kelas/Mata Kuliah:** Pemrograman Mobile — Semester 5
- **Materi resmi:** [Codelab Week 7 — Clean Architecture](https://jti-polinema.github.io/flutter-codelab/07-minggu-7-clean-architecture/index.html#1)

## Deskripsi dan tujuan pembelajaran

Week 7 menerapkan Clean Architecture pada project catatan offline-first (baseline Week 5) melalui refactoring bertahap: pemisahan layer, kontrak repository, use case, dependency injection, fake testing, dan verifikasi dependency rule.

Tujuan pembelajaran:

1. Memahami konsep SOLID dan Clean Architecture.
2. Mengaudit project lama terhadap pelanggaran layer.
3. Memisahkan Domain dan Data per fitur.
4. Menghubungkan Presentation melalui Dependency Injection.
5. Mengevaluasi proposal AI (AI Challenge) secara kritis.
6. Merefactor fitur kedua, memperluas testing, dan menangani error umum.
7. Menyusun dokumentasi, refleksi, dan referensi final.

## Project sumber dan teknologi

- **Project sumber:** `05-week-5-local-storage-offline-first` (offline notes: SQLite, cache-first sync, tema gelap). Folder Week 5 dan Week 6 **tidak diubah**; keduanya hanya dibaca sebagai referensi.
- **Target implementasi:** `07-week-7-clean-architecture/`.
- **Teknologi:** Flutter 3.47.2 / Dart 3.13.2, Riverpod 3.4 (`flutter_riverpod`), go_router, sqflite, shared_preferences, dio (legacy seam), flutter_test.
- **Metadata runnable lokal:** folder ini tidak memiliki `pubspec.yaml` di repository, sehingga metadata Flutter (`pubspec.yaml`, `analysis_options.yaml`, `.gitignore`, `.metadata`, runner `macos/`) dibuat secara **lokal saja** untuk menjalankan `flutter analyze`, `flutter test`, dan aplikasi. File-file tersebut **tidak ikut commit** sesuai aturan penyimpanan.

## Status tujuh praktikum

| Praktikum | Isi | Status |
|---|---|---|
| 1 | Konsep SOLID dan Clean Architecture | Selesai — dokumentasi |
| 2 | Audit layer project lama | Selesai — dokumentasi |
| 3 | Domain dan Data per fitur (`notes`) | Selesai — implementasi |
| 4 | Presentation, DI, dan verifikasi | Selesai — implementasi |
| 5 | AI Challenge | Selesai — dokumentasi |
| 6 | Refactoring fitur kedua, testing, error umum | Selesai — implementasi |
| 7 | Tugas utama, refleksi, referensi | Selesai — dokumentasi + verifikasi runtime nyata |

---

# PRAKTIKUM 1 — Konsep SOLID dan Clean Architecture

Dokumen asli tahap ini tersimpan di history Week 5: [`05-week-5-local-storage-offline-first/docs/clean-architecture-concepts.md`](../05-week-5-local-storage-offline-first/docs/clean-architecture-concepts.md). Ringkasannya dipertahankan di sini.

## SOLID dalam konteks project

- **Single Responsibility Principle** — satu class, satu alasan berubah. Sebelum refactor, `Note` di `lib/data/local/note.dart` sekaligus menjadi objek bisnis, mapper SQLite (`fromMap`/`toMap`), dan pemilik nama kolom (`updated_at`). Setelah refactor, entity `Note` (domain) hanya membawa data bisnis, sedangkan `NoteModel` (data) menangani mapping.
- **Open/Closed Principle** — perilaku diperluas lewat abstraksi, bukan dengan memodifikasi kode stabil. Menambah repository fake untuk testing tidak mengubah use case `GetNotes`; cukup membuat implementasi baru dari kontrak `NoteRepository`.
- **Liskov Substitution Principle** — implementasi pengganti harus memenuhi kontrak. `FakeNoteRepository implements NoteRepository` di `test/get_notes_test.dart` dapat menggantikan `NoteRepositoryImpl` tanpa mengubah perilaku `GetNotes` — inilah bukti LSP yang diuji langsung oleh unit test.
- **Interface Segregation Principle** — kontrak dibuat secukupnya. `NoteRepository` hanya mendeklarasikan `fetchNotes` dan `addNote`; consumer (provider) tidak dipaksa bergantung pada operasi CRUD/sync legacy yang tidak dipakai.
- **Dependency Inversion Principle** — high-level module bergantung pada abstraksi. `GetNotes` bergantung pada `NoteRepository` (abstraksi di domain), bukan pada `NoteRepositoryImpl` atau SQLite.

SOLID dipakai sebagai panduan mengurangi coupling, bukan alasan membuat abstraksi sebanyak mungkin (lihat diskusi over-engineering di Refleksi poin 3).

## Separation of Concerns dan tiga layer

- **Presentation Layer** — page, widget, provider/notifier, routing. Contoh di project ini: `NotesPage`, `NoteTile`, `notes_providers.dart`. Presentation membaca state, mengirim event pengguna, dan menampilkan loading/error/data. Presentation **tidak** membuka database, memanggil Dio, atau mem-parsing JSON.
- **Domain Layer** — entity, repository interface, use case, failure vocabulary. Contoh: `Note`, `NoteRepository`, `GetNotes`, `Failure`. Domain tidak mengimpor Flutter, Dio, SQLite, Firebase, atau shared_preferences — diverifikasi dengan scan `rg` (lihat bagian Tiga Grep Verifikasi).
- **Data Layer** — model, repository implementation, database/HTTP/storage adapter. Contoh: `NoteModel`, `NoteRepositoryImpl`, `AnnouncementModel`, `AnnouncementRepositoryImpl`. Mapping `fromMap`/`toMap`, nama kolom, dan parsing tanggal ISO-8601 hanya hidup di sini.

## Dependency Rule

Dependensi hanya boleh mengarah ke dalam (menuju domain):

```text
presentation ──depends on──▶ domain ◀──implements── data
```

Domain tidak mengetahui siapa yang memanggilnya dan tidak mengetahui bagaimana data disimpan. Data mengimplementasikan kontrak domain. Presentation memakai kontrak/use case domain.

## Feature-first vs Layer-first

- **Feature-first:** `features/notes/{domain,data,presentation}` — batas fitur mudah ditemukan, dikembangkan, dan diuji.
- **Layer-first:** semua entity di `domain/entities/` global, semua page di `presentation/pages/` global — masih masuk akal untuk project sangat kecil.

Project ini memakai **feature-first** karena ada lebih dari satu fitur (`notes`, `announcements`) dan batas antar fitur perlu eksplisit.

## Entity vs Model

- **Entity** = objek bisnis murni. `Note` hanya punya `id`, `title`, `body`, `updatedAt`, `dirty`. Tidak ada `toMap`/`fromMap`/`toJson`, tidak ada nama kolom SQLite.
- **Model** = representasi persistence/transport. `NoteModel` punya `fromMap`/`toMap` (kolom `updated_at`, `dirty` sebagai integer 1/0, tanggal ISO-8601) dan `toEntity()` untuk konversi ke domain.

## Repository: Interface vs Implementation

Interface (`abstract interface class NoteRepository`) berada di **domain**; implementation (`NoteRepositoryImpl`) berada di **data**. Dengan susunan ini test dapat memalsukan repository tanpa SQLite (dibuktikan oleh `get_notes_test.dart`).

## Use Case

Use case adalah entry point operasi bisnis yang bernama jelas, misalnya `GetNotes`. Dipakai selektif: hanya untuk operasi yang menjadi boundary yang benar-benar dipakai dan diuji. Tidak dibuat use case satu-baris untuk setiap method CRUD legacy (alasan lengkap di Refleksi poin 2–3).

## Dependency Injection

DI berarti dependency diberikan dari luar, bukan dibuat di dalam class. Di project ini Riverpod menjadi composition root:

```text
notesProvider → GetNotes → NoteRepository (interface) → NoteRepositoryImpl → openNotesDb → SQLite
```

Widget hanya membaca state dari provider; pembuatan implementasi konkret terjadi di provider (composition boundary), bukan di widget.

---

# PRAKTIKUM 2 — Audit Layer Project Lama

Dokumen asli: [`05-week-5-local-storage-offline-first/docs/architecture-audit.md`](../05-week-5-local-storage-offline-first/docs/architecture-audit.md). Isi utamanya dipertahankan di sini.

## Pemetaan file lama (sebelum refactor)

| File | Layer saat itu | Masalah |
|---|---|---|
| `lib/main.dart` | Presentation/composition | Routing, root app, dan wiring provider tercampur via `data/providers.dart` |
| `lib/pages/note_detail_page.dart` | Presentation | Formatting `updatedAt.toLocal()` di UI |
| `lib/pages/posts_page.dart` | Presentation | Merender `Map<String, dynamic>` mentah dari cache |
| `lib/pages/settings_page.dart` | Presentation | Bergantung langsung pada `data/providers.dart` |
| `lib/widgets/note_tile.dart` | Presentation | Mengimpor tipe dari `data/local/note.dart` (entity+mapper tercampur) |
| `lib/data/local/db.dart` | Data | Buka SQLite + definisi schema (sesuai layer, tapi belum dibungkus data source fitur) |
| `lib/data/local/note.dart` | Data/domain tercampur | `Note` berisi field bisnis + `toMap`/`fromMap` + nama kolom + parsing tanggal |
| `lib/data/prefs.dart` | Data | Storage tanpa kontrak domain |
| `lib/data/repositories/note_repository.dart` | Data, kontrak+impl tercampur | Class konkret query/insert/update/delete sekaligus menjadi kontrak |
| `lib/data/providers.dart` | DI/state di layer data | Provider membuat `PrefsRepository()`, `NoteRepository()`, `Dio` konkret; mengembalikan raw map untuk posts |
| `lib/data/sync.dart` | Data/infrastruktur | Dio + SQLite + JSON + cache-first + orchestration tercampur |
| `test/note_test.dart` | Test | `FakeNoteRepository` mewarisi repository SQLite konkret |

## Tiga pencarian `rg` pada project lama

1. **Akses DB/API/storage dari presentation:**

   ```bash
   rg 'Dio\(|http\.|openDatabase|SharedPreferences\.getInstance|FlutterSecureStorage' lib/pages lib/widgets
   ```

   Hasil: tidak ada output — boundary langsung sudah cukup baik, tetapi pages tetap mengimpor `data/providers.dart`.

2. **Parsing JSON / formatting tanggal di presentation:**

   ```bash
   rg 'DateFormat|jsonDecode|\.toIso8601String' lib/pages lib/widgets
   ```

   Hasil: tidak ada output. Catatan: `note_detail_page.dart:29` memakai `value.updatedAt.toLocal()` — tidak tertangkap pola di atas, tetap dicatat sebagai kandidat refactor (kemudian diekstrak ke `core/format.dart`).

3. **Instansiasi repository/client manual:** perintah codelab menargetkan `lib/providers` yang tidak ada di project ini (`rg: lib/providers: No such file or directory`), sehingga disesuaikan:

   ```bash
   rg 'Repository\(|Dio\(BaseOptions' lib/pages lib/widgets lib/data/providers.dart
   ```

   Hasil aktual:

   ```text
   lib/data/providers.dart:final prefsRepositoryProvider = Provider<PrefsRepository>((ref) => PrefsRepository());
   lib/data/providers.dart:final noteRepositoryProvider = Provider<NoteRepository>((ref) => NoteRepository());
   lib/data/providers.dart:  return Dio(BaseOptions(
   ```

   Instansiasi konkret ada di provider (bukan widget) — menjadi kandidat pemisahan DI.

## Tabel temuan → rencana (ringkas)

| ID | Temuan | Rencana | Status final |
|---|---|---|---|
| A-01 | Entity tercampur mapping SQLite | Entity domain murni + `NoteModel` di data | ✅ Selesai |
| A-02 | Kontrak+implementasi tercampur | `NoteRepository` (domain) + `NoteRepositoryImpl` (data) | ✅ Selesai |
| A-03 | Mapping di repository | Mapping pindah ke `NoteModel.toEntity` | ✅ Selesai |
| A-04 | Format tanggal di UI | Pure `formatDate` di `core/format.dart` | ✅ Selesai |
| A-05 | Widget impor tipe data/local | Widget menerima entity domain | ✅ Selesai |
| A-06 | Page bergantung `data/providers.dart` | Provider fitur sebagai boundary | ✅ Selesai (compatibility seam dipertahankan) |
| A-07 | Page render raw map posts | Typed `AnnouncementsPage` + model | ✅ Selesai (Praktikum 6) |
| A-08 | Provider buat implementasi konkret | Wiring dipusatkan di provider fitur | ✅ Selesai |
| A-09 | File provider campur DI+state | Provider dipisah per fitur | ✅ Selesai |
| A-10 | Sync campur Dio/SQLite/JSON | Dipakai via injected cache loader | ✅ Selesai (seam) |
| A-11 | Fake mewarisi repo konkret | Fake `implements` kontrak domain | ✅ Selesai |
| A-12 | Sync menerima repo konkret | Dipertahankan sebagai seam bertahap | ⚠️ Dipertahankan (trade-off) |

## Struktur folder target (hasil akhir)

```text
lib/
├── core/
│   ├── failures.dart        # Failure, LocalFailure, NetworkFailure
│   └── format.dart          # formatDate, normalizeRoute, parseRouteId (pure)
├── data/                    # legacy seam Week 5 (db, prefs, sync, providers lama)
├── features/
│   ├── notes/
│   │   ├── domain/    entities/  repositories/  usecases/
│   │   ├── data/      models/    repositories/
│   │   └── presentation/ pages/  providers/
│   └── announcements/
│       ├── domain/    entities/  repositories/  usecases/
│       ├── data/      models/    repositories/
│       └── presentation/ pages/  providers/
├── pages/                   # note_detail, posts (wrapper), settings (compat)
├── widgets/note_tile.dart
└── main.dart                # composition root + router + theme
```

---

# PRAKTIKUM 3 — Domain dan Data per Fitur

Dokumen asli: [`docs/step-4-domain-data.md`](docs/step-4-domain-data.md).

## Yang diimplementasikan (feature `notes`)

1. **Failure** (`lib/core/failures.dart`) — `sealed class Failure` dengan `LocalFailure` dan `NetworkFailure`; repository tidak membocorkan exception mentah:

   ```dart
   sealed class Failure {
     const Failure(this.message);
     final String message;
   }
   ```

2. **Entity** (`features/notes/domain/entities/note.dart`) — data bisnis murni: `id`, `title`, `body`, `updatedAt`, `dirty`. Tanpa `toMap`/`fromMap`, tanpa import infrastruktur.

3. **Repository interface** (`domain/repositories/note_repository.dart`) — memakai Dart records agar sukses/gagal eksplisit:

   ```dart
   abstract interface class NoteRepository {
     Future<({List<Note> notes, Failure? failure})> fetchNotes();
     Future<({Note? note, Failure? failure})> addNote({required String title, String body = ''});
   }
   ```

4. **Use case** (`domain/usecases/get_notes.dart`) — `GetNotes` sebagai entry point read.

5. **Model + mapping** (`data/models/note_model.dart`) — `fromMap`/`toMap` untuk kolom `updated_at` (ISO-8601) dan `dirty` (int 1/0), `toEntity()` untuk konversi. Fallback aman: tipe invalid → string kosong/epoch/`false`.

6. **Repository implementation** (`data/repositories/note_repository_impl.dart`) — `NoteRepositoryImpl` menerima `Future<Database> Function() openDb` lewat constructor (testable), query `ORDER BY updated_at DESC`, dan menerjemahkan error SQLite menjadi `LocalFailure` berpesan stabil (`Gagal memuat catatan dari penyimpanan lokal.`).

7. **Pemisahan domain/data + feature-first** — terbukti oleh Check 1 (domain bebas import infrastruktur) dan Check 2 (entity bebas mapping) pada bagian Tiga Grep Verifikasi.

---

# PRAKTIKUM 4 — Presentation, DI, dan Verifikasi

Dokumen asli: [`docs/step-5-presentation-di.md`](docs/step-5-presentation-di.md).

## Provider repository dan use case (DI dengan Riverpod 3.4)

`features/notes/presentation/providers/notes_providers.dart` menjadi composition boundary:

```dart
final noteRepositoryProvider = Provider<NoteRepository>((ref) {
  return NoteRepositoryImpl(openDb: openNotesDb);
});

final getNotesProvider = Provider<GetNotes>((ref) {
  return GetNotes(ref.watch(noteRepositoryProvider));
});
```

`notesProvider` (FutureProvider) memanggil use case dan meneruskan `Failure` typed. Page membaca state tersebut.

## Loading / error / data state

`NotesPage` menampilkan empat state: **loading** (spinner), **error** (pesan + tombol retry via `ref.invalidate`), **empty** (teks kosong), dan **data** (list `NoteTile`). Pull-to-refresh tersedia. `NoteTile` kini menerima entity domain `Note`, bukan tipe dari `data/local`.

## Tiga pemeriksaan dependency rule

Hasil tiga pemeriksaan didokumentasikan di bagian **Tiga Grep Verifikasi** di bawah (dijalankan ulang dan dikonfirmasi pada verifikasi final).

## Verifikasi tahap ini

- `dart format`: 0 changed pada pemeriksaan akhir.
- Boundary scan presentation/domain: tidak ada pelanggaran.
- `flutter analyze` dan `flutter test`: pada tahap historis masih **BLOCKED** (tanpa `pubspec.yaml`). Pada verifikasi final (Praktikum 7) keduanya sudah **PASS nyata** — lihat bagian Hasil Verifikasi.

---

# PRAKTIKUM 5 — AI Challenge

Dokumen asli: [`docs/step-6-ai-challenge.md`](docs/step-6-ai-challenge.md).

## Prompt AI

Prompt resmi codelab (ringkas): minta AI mengaudit project `campus_notify` (auth + FCM + pengumuman) dan mengusulkan struktur feature-first Clean Architecture, pemetaan file lama, tanda over-engineering, dan wiring DI Riverpod beserta trade-off. Prompt yang benar-benar dipakai ditajamkan agar AI ter-grounding pada source Week 6 yang nyata ada di repository, tidak mengimplementasi di luar scope, dan tidak mengarang hasil verifikasi.

## Output AI (ringkasan proposal)

AI mengusulkan struktur `app/` + `core/` + `features/auth` dan `features/announcements` lengkap (entity, repository interface, use case `login`/`restore_session`/`logout`, remote data source, repository impl, provider), dengan Riverpod sebagai DI tanpa package tambahan, dan menilai use case wajib untuk alur auth tetapi opsional untuk read sederhana.

## Tabel usulan AI vs keputusan final

| Concern | Usulan AI | Keputusan final | Status | Alasan |
|---|---|---|---|---|
| Struktur feature | `features/auth`, `features/announcements` | `features/notes` + `features/announcements` (adapter cache) | Disesuaikan | Target Week 7 adalah project notes; auth Week 6 punya perubahan lokal yang dijaga |
| Arah dependency | presentation → domain ← data | Sama | Diterima | Sesuai dependency rule |
| Repository contract di domain | Ya | Ya (`NoteRepository`, `AnnouncementRepository`) | Diterima | Testable via fake |
| Implementation di data | Ya | Ya | Diterima | Detail SQLite/cache tetap di data |
| Entity murni, mapping di model | Ya | Ya | Diterima | `updated_at`/`dirty` int tidak bocor ke entity |
| Granularitas use case | Use case untuk auth; read boleh langsung | `GetNotes`, `GetAnnouncements` saja | Disesuaikan | Hindari use case satu-baris tanpa policy |
| DI Riverpod | Ya, tanpa package DI | Ya | Diterima | Provider = composition boundary |
| Composition root `app/` | Tambah `app/` besar | Tidak; `main.dart` + provider fitur cukup | Ditolak | Over-engineering untuk project kecil |
| Migrasi auth Week 6 | Migrasikan | Tidak dimigrasikan | Ditolak | Kontrak backend tidak terverifikasi; scope Step 6 adalah dokumentasi |
| Screenshot/verifikasi | Klaim bila runnable | Tidak diklaim sampai benar-benar dijalankan | Disesuaikan | Anti klaim palsu |

## Trade-off dan over-engineering

Proposal AI diterima pada prinsip (dependency direction, kontrak di domain, mapping di model, DI Riverpod, larangan widget membuat repository), tetapi disederhanakan: tanpa struktur `app/` besar, tanpa use case untuk seluruh CRUD, dan compatibility seam dipertahankan. Alasan lengkap tiap keputusan ada di dokumen Step 6 dan Refleksi poin 4.

---

# PRAKTIKUM 6 — Refactoring, Testing, dan Error Umum

Dokumen asli: [`docs/step-7-refactoring-testing.md`](docs/step-7-refactoring-testing.md).

## Clean Architecture pada fitur kedua: `announcements`

Fitur kedua mengikuti pola penuh feature-first (domain → data → presentation), dengan sumber data berupa **adapter cache lokal** `cached_posts` yang sudah ada — secara eksplisit **bukan** klaim integrasi backend:

```text
AnnouncementsPage → announcementsProvider → GetAnnouncements
  → AnnouncementRepository → AnnouncementRepositoryImpl → injected loader → cache
```

- Domain: entity `Announcement`, kontrak `AnnouncementRepository`, use case `GetAnnouncements`.
- Data: `AnnouncementModel.fromMap` menyerap variasi payload cache; `AnnouncementRepositoryImpl` menerima `AnnouncementRowsLoader` via constructor dan menerjemahkan error menjadi `LocalFailure`.
- Presentation: `AnnouncementsPage` typed dengan loading/error/empty/data, retry, refresh. Route baru `/announcements`; route lama `/posts` dipertahankan sebagai compatibility wrapper.

## Ekstraksi fungsi murni

`lib/core/format.dart` (tanpa Flutter/dependency eksternal): `formatDate` (format `dd/MM/yyyy HH:mm` deterministik), `normalizeRoute`, `parseRouteId`. Dipakai oleh `NoteDetailPage` dan router `/note/:id`.

## Penanganan Failure

`Failure.toString()` mengembalikan pesan user-facing; provider meneruskan objek `Failure` typed (bukan dibungkus `Exception` generik), sehingga tipe failure tidak hilang sampai UI.

## Fake Repository dan pengujian

- `test/get_notes_test.dart` — fake success + fake `LocalFailure` (termasuk assert pesan friendly).
- `test/get_announcements_test.dart` — fake success + fake `LocalFailure`.
- `test/format_test.dart` — zero-padding tanggal, normalisasi route, parsing ID valid/invalid.
- `test/note_test.dart` — mapping `NoteModel` aman terhadap field hilang, flag `dirty` bertahan saat serialisasi, provider error dengan repository palsu.

Semua test **tidak** menyentuh SQLite, Dio, Firebase, atau jaringan sungguhan.

## Error umum dan solusi

| Error umum | Penyebab | Solusi yang diterapkan |
|---|---|---|
| `Target of URI doesn't exist: 'package:...'` (ratusan issue) | Folder Week 7 tidak punya `pubspec.yaml`/metadata dependency | Metadata runnable dibuat **lokal saja** (tidak di-commit); setelah `flutter pub get`, analyze bersih |
| `Error: No pubspec.yaml file found.` pada `flutter test` | Sama: metadata hilang | Sama; setelah metadata lokal ada, test berjalan dan PASS |
| Fake test mewarisi repository konkret | `class Fake extends NoteRepositoryImpl` membuka SQLite | Ubah menjadi `implements NoteRepository` (kontrak domain) |
| Exception mentah bocor ke UI | Repository melempar error SQLite langsung | Terjemahkan ke `LocalFailure` berpesan stabil di boundary data |
| `flutter_lints` info `prefer_initializing_formals` | Constructor pola `X({required f}) : _f = f;` | Ganti ke initializing formal `X({required this._f});` (diperbaiki pada verifikasi final) |
| Scan entity menemukan `dirty` | `dirty` dikira pelanggaran mapping | `dirty` adalah business state offline-first; konversi int 1/0 tetap di `NoteModel` |

---

# PRAKTIKUM 7 — Tugas Utama, Refleksi, dan Referensi

## Checklist tugas utama codelab

| Requirement | Status | Bukti |
|---|---|---|
| Satu fitur lengkap Clean Architecture | ✅ | `features/notes` (domain+data+presentation) |
| Fitur kedua | ✅ | `features/announcements` (adapter cache lokal) |
| Entity | ✅ | `Note`, `Announcement` |
| Repository interface | ✅ | di `domain/repositories/` |
| Use case | ✅ | `GetNotes`, `GetAnnouncements` |
| Failure | ✅ | `core/failures.dart`, `LocalFailure` |
| Model | ✅ | `NoteModel`, `AnnouncementModel` |
| Repository implementation | ✅ | di `data/repositories/` |
| Presentation dan DI | ✅ | Riverpod providers per fitur |
| Bukti tiga dependency rule | ✅ | bagian Tiga Grep Verifikasi |
| Minimal dua unit test | ✅ | 4 file test, 11 test, **All tests passed!** |
| Aplikasi berjalan | ✅ | `flutter run -d macos` build sukses (`✓ Built build/macos/Build/Products/Debug/week5_offline_notes.app`) |
| Screenshot aplikasi dan verifikasi | ✅ | lihat bagian Screenshot — `aplikasi-after.png`, `flutter-analyze-test.png` |
| Dokumentasi AI Challenge | ✅ | Praktikum 5 + `docs/step-6-ai-challenge.md` |

## Hasil `flutter analyze` (nyata, 11 Des 2026)

```text
Analyzing 07-week-7-clean-architecture...
No issues found! (ran in 4.2s)
```

## Hasil `flutter test` (nyata, 11 Des 2026)

```text
00:02 +11: All tests passed!
```

11 test: `get_notes_test` (2), `get_announcements_test` (2), `format_test` (3), `note_test` (4).

## Tiga Grep Verifikasi (dijalankan dari repository root)

1. **Domain/Core bebas import infrastruktur:**

   ```bash
   rg -n "import 'package:(flutter|dio|sqflite|firebase|shared_preferences)'" \
     07-week-7-clean-architecture/lib/core 07-week-7-clean-architecture/lib/features/*/domain
   ```

   Hasil: **exit 1, tanpa output** — domain dan core bersih.

2. **Entity bebas persistence mapping:**

   ```bash
   rg -n "(fromMap|toMap|fromJson|toJson|updated_at|dirty)" \
     07-week-7-clean-architecture/lib/features/*/domain/entities
   ```

   Hasil: hanya `dirty` pada `Note` (business state offline-first, bukan mapping). Tidak ada `fromMap`/`toMap`/`fromJson`/`toJson`/`updated_at` di entity.

3. **Presentation tanpa concrete infrastructure:**

   ```bash
   rg -n "(Dio\(|openDatabase|getDatabasesPath|FlutterSecureStorage|SharedPreferences\.getInstance|jsonDecode|NoteRepositoryImpl|openNotesDb|readCachedPosts)" \
     07-week-7-clean-architecture/lib/features/*/presentation \
     07-week-7-clean-architecture/lib/pages 07-week-7-clean-architecture/lib/widgets
   ```

   Hasil: satu kecocokan di `notes_providers.dart:11` (`NoteRepositoryImpl(openDb: openNotesDb)`) — itu adalah **provider composition boundary** yang memang bertugas merakit dependency data, bukan page/widget. Page dan widget bersih.

## Cara menjalankan aplikasi

```bash
cd 07-week-7-clean-architecture
flutter pub get     # memakai pubspec.yaml lokal (tidak ikut commit)
flutter analyze
flutter test
flutter run -d macos   # atau device lain yang tersedia
```

## Refleksi (empat pertanyaan resmi)

Dokumen asli: [`docs/reflection.md`](docs/reflection.md).

1. **Mengapa interface repository di Domain, bukan Data?** Karena domain membutuhkan kemampuan bisnis (ambil daftar `Note`) tanpa tahu sumber datanya. Bukti di project: fake repository cukup `implements NoteRepository` tanpa SQLite. Jika dibalik, use case harus mengimpor layer data, fake berisiko mewarisi implementasi konkret, dan penggantian SQLite→API memaksa perubahan domain — dependency rule berbalik.

2. **Kapan use case dibutuhkan vs repository langsung?** Use case layak bila ada validasi, orkestrasi beberapa repository, retry/cache policy, atau boundary yang perlu diuji terpisah (`GetNotes`, `GetAnnouncements`). Untuk operasi tipis satu panggilan tanpa aturan bisnis, repository langsung ke provider sudah cukup.

3. **Biaya over-engineering use case satu-baris untuk tim kecil?** Lebih banyak file, boilerplate, waktu review, dan beban kognitif tanpa perilaku baru. Sepadan hanya bila aturan bisnis berkembang, dipakai lebih dari satu UI, atau perlu observability konsisten. Keputusan project ini: selektif.

4. **Bagian usulan AI yang ditolak/disederhanakan?** (a) Migrasi auth/announcements Week 6 ditolak — kontrak backend tidak terverifikasi dan Week 6 punya perubahan lokal; (b) struktur `app/` besar tidak ditambahkan — `main.dart` + provider fitur cukup; (c) tidak ada use case untuk semua method CRUD; (d) compatibility seam dipertahankan untuk menjaga perilaku existing; (e) tidak ada dependency/konfigurasi baru di-commit.

## Referensi

- [Codelab Clean Architecture Week 7 — JTI Polinema](https://jti-polinema.github.io/flutter-codelab/07-minggu-7-clean-architecture/index.html#1)
- [Flutter App Architecture Guide](https://docs.flutter.dev/app-architecture/guide)
- [Robert C. Martin — The Clean Architecture](https://blog.cleancoder.com/uncle-bob/2012/08/13/the-clean-architecture.html)
- [Riverpod — Providers](https://riverpod.dev/docs/concepts/providers)
- [Dart — Records](https://dart.dev/language/records)
- [GoRouter](https://go_router.dev/)
- [fpdart](https://pub.dev/packages/fpdart) (pembanding konsep result type)
- [Learn Dart in Y Minutes](https://learnxinyminutes.com/docs/dart/)
- Path slide `../00-slides/Week_07_Clean_Architecture.html` yang dicantumkan codelab tidak tersedia pada checkout ini (dicatat sebagai tidak tersedia, bukan diklaim dibaca).

## Screenshot

> **Status: diambil 11 Des 2026 (malam)** setelah izin **System Settings → Privacy & Security → Screen & System Audio Recording** diaktifkan secara manual. Tidak ada screenshot palsu/mockup.

- `screenshots/aplikasi-after.png` — aplikasi Week 7 (`week5_offline_notes`, hasil refactor Clean Architecture) berjalan di macOS dengan data nyata: daftar catatan "Tes Offline 1/2", toggle Force Offline, tombol Sinkronkan Catatan, dan FAB Tambah Catatan.
- `screenshots/flutter-analyze-test.png` — jendela terminal yang menampilkan hasil nyata `flutter analyze` (**No issues found!**) dan `flutter test` (**+11: All tests passed!**) untuk proyek Week 7.

Catatan kejujuran bukti: screenshot `aplikasi-before.png` (tampilan kode Week 5 sebelum refactor) tidak dapat diambil karena kode lama sudah tergantikan oleh hasil refactor; sebagai gantinya, struktur arsitektur lama didokumentasikan secara tekstual pada bagian Audit Arsitektur Lama di atas, dan bukti kondisi akhir ditunjukkan lewat `aplikasi-after.png`.

## Dokumen pendukung (arsip per tahap)

- [Step 4 — Domain dan Data](docs/step-4-domain-data.md)
- [Step 5 — Presentation dan DI](docs/step-5-presentation-di.md)
- [Step 6 — AI Challenge](docs/step-6-ai-challenge.md)
- [Step 7 — Refactoring, Testing, dan Boundary](docs/step-7-refactoring-testing.md)
- [Step 8 — Finalisasi dan Definition of Done](docs/step-8-finalization.md)
- [Refleksi resmi](docs/reflection.md)
- [Konsep SOLID/Clean Architecture (Week 5 docs)](../05-week-5-local-storage-offline-first/docs/clean-architecture-concepts.md)
- [Audit arsitektur (Week 5 docs)](../05-week-5-local-storage-offline-first/docs/architecture-audit.md)

> Catatan: folder `docs/` dipertahankan sebagai arsip per-tahap yang ditautkan README; seluruh isi wajib ketujuh praktikum sudah dikonsolidasikan langsung di README ini.
