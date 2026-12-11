# AI Code Review vs Keputusan — Week 8

Dibuat: 12 Des 2026. Objek review: proyek `07-week-7-clean-architecture/`
(fitur notes), branch `develop` setelah merge PR #4.
Review dilakukan dengan bantuan AI (Claude) pada sesi yang sama dengan
pengerjaan Week 8; setiap temuan **diverifikasi ulang secara manual terhadap
kode aktual** sebelum diputuskan. Bagian "Temuan AI" adalah keluaran mentah
review; bagian "Verifikasi" adalah hasil pemeriksaan sendiri (grep/ls/test).

## Prompt yang benar-benar digunakan

> Bertindaklah sebagai senior Flutter developer yang memegang prinsip Clean
> Architecture. Review kode fitur notes di proyek ini — terutama
> `lib/features/notes/` (domain, data, presentation), `lib/core/failures.dart`,
> dan interaksinya dengan modul legacy `lib/data/` — setelah perubahan PR #4
> (use case `AddNote`). Berikan tepat 5 temuan dengan: level severity
> (critical/major/minor/nitpick), kategori (kebenaran/arsitektur/test/
> keterbacaan), alasan teknis, dan usulan perbaikan konkret. Prioritaskan
> temuan kebenaran (null, error path, edge case), pelanggaran dependency
> rule, dan kebocoran antar layer. Bedakan nitpick style dari temuan
> substantif.

## Ringkasan keluaran awal AI (5 temuan)

| # | Level | Kategori | Temuan |
|---|---|---|---|
| F1 | Major | Arsitektur | `deleteNote` dan `syncNotesNow` masih memanggil controller legacy; belum ada use case `DeleteNote`/`SyncNotes` di domain |
| F2 | Minor | Kebenaran | `AddNote` men-trim judul tetapi tidak men-trim body — tidak konsisten untuk pemanggil non-UI |
| F3 | Minor | Arsitektur | `notes_providers.dart` mengekspos ulang 7 provider legacy; presentation masih bergantung modul `data/` lama |
| F4 | Minor | Test | Tidak ada widget test yang membuktikan pesan `ValidationFailure` tampil di UI |
| F5 | Nitpick | Keterbacaan | Validasi `title.isEmpty` di `AddNoteDialog._save()` duplikat dengan use case — AI mengusulkan menghapus validasi UI |
| — | Nitpick | Style | `ref.read(forceOfflineProvider.notifier).state = value` memakai gaya `StateProvider` legacy Riverpod |

## Verifikasi terhadap kode aktual

### F1 — TERBUKTI BENAR → diterima, dijadikan issue lanjutan

Bukti (dijalankan 12 Des 2026):

```
$ ls lib/features/notes/domain/usecases/
add_note.dart
get_notes.dart

$ grep -n 'notesControllerProvider' .../pages/notes_page.dart
37:    await ref.read(notesControllerProvider.notifier).deleteNote(id);
44:        .read(notesControllerProvider.notifier)
```

Memang benar: hanya ada `AddNote` dan `GetNotes`; hapus dan sinkronisasi
masih lewat `lib/data/providers.dart` (legacy). **Keputusan:** diterima
sebagai temuan nyata, tetapi tidak diperbaiki diam-diam di luar scope PR —
dibuat GitHub Issue #6 ("Alur hapus dan sinkronisasi catatan belum melalui
domain layer") sebagai pekerjaan lanjutan yang terlacak.

### F2 — TERBUKTI BENAR → diterima, langsung diperbaiki

Bukti sebelum perbaikan:

```
$ grep -n 'trim\|body' lib/features/notes/domain/usecases/add_note.dart
14:    final trimmedTitle = title.trim();
22:    return _repository.addNote(title: trimmedTitle, body: body);
```

Baris 22 memang meneruskan `body` mentah. **Keputusan:** diterima.
Perbaikan: `body: body.trim()` di use case + unit test baru
`AddNote men-trim isi catatan sebelum disimpan`. Hasil setelah perbaikan
(commit `4fe6510`): `flutter analyze` bersih, `flutter test` 15/15 passed
(14 sebelumnya + 1 test baru). Dampak: pemanggil non-UI (sinkronisasi,
import) kini menyimpan data yang ternormalisasi sama seperti alur dialog.

### F3 — TERBUKTI BENAR → diterima, ditunda dengan alasan

Bukti:

```
$ grep -n 'legacy\.' .../providers/notes_providers.dart
36:final appOpenedProvider = legacy.appOpenedProvider;
...
42:final noteDetailProvider = legacy.noteDetailProvider;
```

Benar ada 7 re-export. Komentar di file itu sendiri sudah menyatakan ini
seam migrasi sementara ("Existing app flows remain behind this presentation
boundary until their own feature contracts are migrated in a later stage").
**Keputusan:** diterima sebagai pelanggaran dependency rule yang *disengaja
dan terdokumentasi*; perbaikan penuh berarti memigrasikan prefs/sync/dark
mode — di luar scope praktikum Week 8. Dicatat di Issue #6.

### F4 — TERBUKTI BENAR → ditolak untuk sekarang, dengan alasan teknis

Bukti: `ls test/` → `add_note_test.dart`, `format_test.dart`,
`get_announcements_test.dart`, `get_notes_test.dart`, `note_test.dart` —
semuanya unit test domain/data, tidak ada widget test untuk `NotesPage`.

**Keputusan: tidak dikerjakan.** Alasan teknis: widget test `NotesPage`
membutuhkan sqflite berjalan di test environment (setup
`sqflite_common_ffi` + override `openNotesDb`), yang menambah dependensi dev
dan kompleksitas fixture hanya untuk menguji tampilan satu SnackBar.
Aturan bisnisnya sendiri sudah dijamin 4 unit test `add_note_test.dart`,
dan dialog UI sudah mencegah submit kosong sebelum use case dipanggil.
Dicatat sebagai kandidat pengujian lanjutan bila infrastruktur test
database tersedia.

### F5 — DITOLAK (saran AI tidak diambil)

AI mengusulkan menghapus pengecekan `title.isEmpty` di
`AddNoteDialog._save()` dengan alasan "sudah divalidasi di domain layer,
hindari duplikasi".

**Alasan penolakan:**

1. Validasi UI bekerja **sinkron** — dialog tetap terbuka, input pengguna
   tidak hilang, dan tidak ada round-trip async ke use case/repository
   hanya untuk menolak input kosong.
2. Clean Architecture justru menganjurkan pertahanan berlapis: validasi
   format/kehadiran input di presentation, aturan bisnis di domain. Dialog
   memvalidasi "input belum diisi"; use case memvalidasi "catatan tidak
   boleh berjudul kosong" — dua concern berbeda yang kebetulan mirip.
3. Bila validasi UI dihapus, submit kosong akan menutup dialog lalu
   memunculkan SnackBar setelahnya — UX secara objektif lebih buruk.

Duplikasi dua baris ini dibiarkan dengan sadar.

### Nitpick style — dibedakan, tidak diubah

`ref.read(forceOfflineProvider.notifier).state = value` adalah gaya legacy
Riverpod. Dikategorikan nitpick: tidak memengaruhi kebenaran, dan perubahan
gaya massal justru menambah noise di riwayat. Penegakan style diserahkan ke
`dart format` + lint di CI, sesuai refactoring challenge codelab.

## Tabel usulan vs keputusan

| Temuan | Usulan AI | Keputusan | Alasan singkat |
|---|---|---|---|
| F1 | Buat use case DeleteNote/SyncNotes | Diterima → Issue #6 | Benar, tapi di luar scope PR; dilacak sebagai issue |
| F2 | Trim body di AddNote | **Diterapkan** (`4fe6510`) | Konsistensi normalisasi input di domain |
| F3 | Migrasikan provider legacy | Ditunda | Seam migrasi terdokumentasi; scope terlalu besar |
| F4 | Tambah widget test SnackBar | Ditolak sementara | Butuh sqflite_ffi; aturan sudah dijamin unit test |
| F5 | Hapus validasi di dialog | **Ditolak** | Pertahanan berlapis; UX lebih buruk bila dihapus |

## Bukti pemeriksaan mesin setelah perbaikan

- `dart format` pada file yang berubah → 0 perlu diubah.
- `flutter analyze` → **No issues found!**
- `flutter test` → **15/15 passed**.
- GitHub Actions run pada push `81ad6e1` → **success** (1m32s).
