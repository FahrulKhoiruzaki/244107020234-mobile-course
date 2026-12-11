# Perbaikan Issue #2 — Validasi Judul Kosong di Domain Layer

Dibuat: 12 Des 2026. Branch: `feat/notes-validation` (dari `develop`).
Issue: https://github.com/FahrulKhoiruzaki/244107020234-mobile-course/issues/2

## Masalah

Validasi judul kosong sebelumnya hanya ada di widget `AddNoteDialog._save()`
(`notes_page.dart`). Lapisan domain belum punya use case `AddNote`, jadi kode
yang memanggil repository tanpa lewat dialog (misalnya sinkronisasi atau fitur
lain) bisa menyimpan catatan berjudul kosong ke SQLite.

## Perubahan yang dilakukan

Semua perubahan di proyek `07-week-7-clean-architecture/`:

1. **`lib/core/failures.dart`** — menambah `ValidationFailure` sebagai jenis
   `Failure` baru untuk kesalahan validasi input (pelengkap `LocalFailure` dan
   `NetworkFailure` yang sudah ada).
2. **`lib/features/notes/domain/usecases/add_note.dart`** (baru) — use case
   `AddNote` yang men-trim judul, menolak judul kosong dengan
   `ValidationFailure` tanpa menyentuh repository, dan meneruskan judul valid
   (sudah ter-trim) ke `NoteRepository.addNote()`.
3. **`lib/features/notes/presentation/providers/notes_providers.dart`** —
   menambah `addNoteProvider` yang menyuntikkan `AddNote` dengan repository
   yang sama (`noteRepositoryProvider`).
4. **`lib/features/notes/presentation/pages/notes_page.dart`** — `_addNote()`
   sekarang memanggil use case lewat `addNoteProvider`, bukan
   `notesControllerProvider` legacy. Bila use case mengembalikan failure,
   pesan ditampilkan lewat SnackBar. Validasi di dialog (`_save()`) tetap
   dipertahankan sebagai umpan balik cepat di UI — sekarang ada dua lapis
   pertahanan: UI untuk respons langsung, domain untuk aturan bisnis.
5. **`test/add_note_test.dart`** (baru) — 3 unit test dengan fake repository:
   judul kosong ditolak (`ValidationFailure`, repository tidak dipanggil),
   judul hanya spasi ditolak, dan judul valid diteruskan dalam keadaan
   ter-trim.

Catatan: `NoteRepositoryImpl` (clean architecture) dan repository legacy sama-
sama membuka `offline_notes.db` lewat `openNotesDb()`, jadi catatan yang
ditambahkan lewat use case tetap terlihat oleh alur lama (sinkronisasi, dirty
count, detail).

## Hasil verifikasi

Perintah dijalankan di `07-week-7-clean-architecture/` pada 12 Des 2026:

- `dart format` pada 5 file yang berubah → selesai, 2 file terformat ulang.
- `flutter analyze` → **No issues found!**
- `flutter test` → **14/14 passed** (11 test lama + 3 test `AddNote` baru).

Bukti: [screenshots/05-add-note-analyze-test.png](../screenshots/05-add-note-analyze-test.png)
