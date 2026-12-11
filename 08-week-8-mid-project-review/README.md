# Pertemuan Minggu 8 — Mid Project Review & Code Review

Praktikum minggu ini mereview ulang project paruh semester (Week 5–7)
memakai alur code review: audit git, issue, PR kecil, CI, dan review AI.
Objek yang direview adalah proyek Clean Architecture Week 7
(`07-week-7-clean-architecture/`).

## Audit Riwayat Git

**1. Jalankan `git log --oneline -15`, `git branch -a`, dan `git status`. Tandai masalah seperti commit langsung ke `main`, pesan commit tidak jelas, branch berumur panjang, dan file tidak terlacak.**

Dari audit ditemukan: branch `main` dan `develop` masih di titik Week 6
(`b61eeed`) sehingga hasil Week 7 (11 commit di branch
`praktikum/week-7-clean-architecture`) belum terintegrasi, ada branch kosong
`feature/week8-review-preparation` tanpa commit unik, tidak ada commit
langsung ke `main`, dan ada perubahan lokal Week 6 yang belum di-commit
(sengaja dibiarkan utuh, bukan bagian praktikum ini). Tiga pesan commit lama
juga kurang jelas (misalnya "AI Challenge" dan "Refactoring, testing, dan
error umum").

![Audit git](screenshots/02-git-history-audit.png)

Hasil lengkap audit dan tabel penulisan ulang commit ada di
[docs/review-checklist.md](docs/review-checklist.md).

## Integrasi Week 7 ke develop

**2. Hasil Week 7 harus masuk ke `develop` dulu supaya objek review benar-benar tersedia di branch integrasi.**

Karena Week 7 belum masuk `develop`, saya buka PR #3 dari
`praktikum/week-7-clean-architecture` ke `develop` dan meng-merge-nya
(merge commit `d07b576`). Setelah itu `develop` disinkronkan ke lokal dan
branch kerja dibuat dari sana.

![Issue dan PR integrasi](screenshots/04-issue-dan-pr-integrasi.png)

## Issue Tracking dan PR Kecil

**3. Buat issue yang jelas, kerjakan di branch dari `develop`, lalu buka PR kecil dengan template lengkap dan `Closes #`.**

Issue yang dibuat adalah masalah nyata yang ditemukan saat membaca ulang
kode: validasi judul kosong pada fitur Notes hanya ada di widget
(`AddNoteDialog._save()`), sedangkan domain layer belum punya use case
`AddNote` — jadi pemanggilan repository di luar alur dialog bisa menyimpan
catatan berjudul kosong. Masalah ini dicatat sebagai Issue #2.

Perbaikan dikerjakan di branch `feat/notes-validation` (dari `develop`):

- `lib/core/failures.dart` — tambah `ValidationFailure`.
- `lib/features/notes/domain/usecases/add_note.dart` — use case `AddNote`
  baru: judul di-trim, judul kosong/hanya spasi ditolak dengan
  `ValidationFailure` tanpa menyentuh repository.
- `notes_providers.dart` — tambah `addNoteProvider`.
- `notes_page.dart` — `_addNote()` lewat use case, bukan controller legacy.
  Validasi di dialog tetap dipertahankan sebagai lapis UI.
- `test/add_note_test.dart` — 3 unit test: judul kosong, judul hanya spasi,
  judul valid ter-trim.

PR #4 dibuka ke `develop` dengan isi masalah → solusi → cara uji dan
`Closes #2`. Hasil pemeriksaan mesin saat itu: `flutter analyze` bersih dan
`flutter test` 14/14 lulus (11 test lama + 3 test baru).

![Analyze dan test AddNote](screenshots/05-add-note-analyze-test.png)

Detail perubahan per file ada di
[docs/issue-2-validasi-add-note.md](docs/issue-2-validasi-add-note.md).

## Peer Review

**4. Tukar PR dengan pasangan; reviewer memberi temuan kebenaran, arsitektur, test, keterbacaan, lalu memutuskan Approve atau Request changes.**

Bagian ini **belum bisa dilakukan** karena praktikum dikerjakan tanpa
pasangan reviewer. Tidak ada komentar review, approval, atau request changes
dari orang lain pada PR #4, dan tidak ada yang dibuat-buat untuk melengkapi
bagian ini.

Sebagai gantinya, PR #4 diperiksa ulang lewat self-review terhadap diff,
verifikasi mesin (analyze, test, CI), dan review AI yang setiap temuannya
diverifikasi manual (bagian AI di bawah). PR #4 lalu di-merge oleh pemilik
repository (merge commit `0c0cbd0`) dan Issue #2 tertutup otomatis.

## Follow Up dan Merge

**5. Setelah review: perbaiki, minta re-review, merge, pastikan issue tertutup.**

Karena tidak ada request changes dari reviewer eksternal, tindak lanjut
dilakukan dari temuan review AI: satu perbaikan konkret diterapkan (trim
body di use case `AddNote`, commit `4fe6510`) dan satu temuan arsitektur
dijadikan issue lanjutan (Issue #6: alur hapus dan sinkronisasi catatan
belum melalui domain layer). Peta issue dan PR setelah semua proses:

![Daftar PR dan issue](screenshots/08-daftar-pr-github.png)

Terlihat PR #1, #3, #4, #5 semuanya MERGED, Issue #2 CLOSED, dan Issue #6
OPEN sebagai pekerjaan lanjutan.

## Clean Up with Machines

**6. Jalankan hingga hijau: `flutter analyze`, `dart format --set-exit-if-changed .`, `flutter test`.**

`dart format --set-exit-if-changed .` awalnya gagal karena 7 file lama
belum pernah diformat dengan formatter Flutter 3.47.2. Ini diperbaiki dengan
menjalankan `dart format` ke seluruh proyek Week 7 (commit `9b92085`,
murni perubahan format tanpa mengubah perilaku). Setelah itu ketiga
pemeriksaan hijau: format bersih, analyze tanpa issue, test 15/15.

## CI GitHub Actions

**7. Buat `.github/workflows/ci.yml` yang minimal menjalankan dependency resolution, formatter check, `flutter analyze`, dan `flutter test`.**

Workflow dibuat dengan job `verify`: checkout, setup Flutter (dipin ke
3.47.2 sesuai environment lokal), `flutter pub get`,
`dart format --set-exit-if-changed .`, `flutter analyze`, dan
`flutter test` pada push ke `main`/`develop` dan setiap pull request.

Ada satu masalah yang baru ketahuan saat menyiapkan CI: `pubspec.yaml`
proyek Week 7 belum pernah terlacak di git, sehingga `flutter pub get` di CI
pasti gagal. Ini diperbaiki dengan me-commit `pubspec.yaml`,
`pubspec.lock`, dan `analysis_options.yaml` (commit `a25742a`).

Hasil run nyata di GitHub Actions (3 run pertama semuanya success):

![CI GitHub Actions](screenshots/06-ci-github-actions.png)

## Mid-Semester Readiness

**8. Nilai kesiapan project: struktur, mesin hijau, PR kecil, README lengkap.**

| Aspek | Status |
|---|---|
| Aplikasi identik dengan akhir Week 7 | ✅ |
| `flutter analyze` bersih | ✅ No issues found (12 Des 2026) |
| `flutter test` hijau | ✅ 15/15 passed |
| Format konsisten | ✅ `dart format --set-exit-if-changed .` bersih |
| CI GitHub Actions | ✅ 3 run success di `develop` |
| PR kecil via Git Flow | ✅ PR #4 (Issue #2 → `feat/notes-validation` → `develop`) |
| Peer review sejawat | ⚠️ Belum — tidak ada pasangan reviewer |

Checklist lengkap beserta audit branch dan simulasi penulisan ulang commit
ada di [docs/review-checklist.md](docs/review-checklist.md).

## AI Prompt Challenge

**9. Minta AI mereview PR sebagai senior Flutter developer: 5 temuan teratas dengan level, alasan, dan usulan kode.**

Prompt yang benar-benar dipakai (selengkapnya di
[docs/ai-review-vs-keputusan.md](docs/ai-review-vs-keputusan.md)):

> Bertindaklah sebagai senior Flutter developer yang memegang prinsip Clean
> Architecture. Review kode fitur notes di proyek ini — terutama
> `lib/features/notes/` (domain, data, presentation), `lib/core/failures.dart`,
> dan interaksinya dengan modul legacy `lib/data/` — setelah perubahan PR #4
> (use case `AddNote`). Berikan tepat 5 temuan dengan level severity,
> kategori, alasan teknis, dan usulan perbaikan konkret.

Keluaran AI menghasilkan 5 temuan, misalnya: alur hapus/sync masih memakai
controller legacy, `AddNote` men-trim judul tetapi tidak men-trim body, dan
usulan menghapus validasi judul kosong di dialog karena dianggap duplikat
dengan domain layer.

## AI Verification Checklist

**10. Verifikasi setiap temuan AI terhadap kode aktual: minimal 2 terbukti benar, minimal 1 ditolak dengan alasan.**

Setiap temuan saya cek ulang dengan `grep`/`ls`/test, bukan langsung
dipercaya:

- **Terbukti benar (diperbaiki):** `add_note.dart` memang meneruskan `body`
  mentah padahal judul di-trim (`grep` menunjukkan baris
  `addNote(title: trimmedTitle, body: body)`). Diperbaiki menjadi
  `body.trim()` plus unit test baru — commit `4fe6510`, test naik 14 → 15.
- **Terbukti benar (dijadikan issue):** `notes_page.dart` masih memanggil
  `notesControllerProvider.notifier` untuk hapus/sync, dan folder
  `domain/usecases/` memang hanya berisi `add_note.dart` dan
  `get_notes.dart`. Karena di luar scope PR, dilacak sebagai Issue #6.
- **Ditolak:** saran menghapus validasi `title.isEmpty` di
  `AddNoteDialog._save()`. Alasannya validasi UI bekerja sinkron (dialog
  tetap terbuka, input tidak hilang), sedangkan validasi domain baru jalan
  setelah submit — menghapus validasi UI memperburuk UX tanpa manfaat
  arsitektur. Dua lapis ini concern-nya berbeda, bukan duplikasi.

Tabel lengkap usulan-vs-keputusan beserta bukti perintah ada di
[docs/ai-review-vs-keputusan.md](docs/ai-review-vs-keputusan.md).

## Refactoring Challenge

**11. Otomatiskan temuan style berulang via `dart format` + CI; terapkan hasil review.**

- Temuan style diotomatisasi: seluruh proyek diformat (`9b92085`) dan CI
  kini menolak kode yang tidak lolos `dart format --set-exit-if-changed`.
- Perbaikan dari review: normalisasi body di `AddNote` (`4fe6510`).
- Tidak ada PR > 300 baris pada praktikum ini, jadi tidak ada PR yang perlu
  dipecah.

## Testing

**12. Setiap PR yang mengubah perilaku wajib: analyze, test, dan uji manual 5 menit + screenshot.**

Selain test otomatis, aplikasi dijalankan di macOS dan diuji manual: daftar
catatan tampil dari SQLite (dua catatan "Tes Offline" dari pengujian Week 5
terbaca), tombol tambah catatan dan toggle force offline berfungsi, dan
penghitung "Belum tersinkron" tampil normal.

![Uji manual aplikasi](screenshots/07-uji-manual-aplikasi.png)

## Common Errors and Fixes

Kendala yang benar-benar ditemui selama praktikum ini:

| Gejala | Penyebab | Solusi |
|---|---|---|
| `git checkout develop` gagal | `develop` dipakai worktree lama `.claude/worktrees/develop` | `git worktree remove` lalu checkout ulang |
| CI pasti gagal di `flutter pub get` | `pubspec.yaml` Week 7 belum terlacak di git | Commit pubspec + lockfile (`a25742a`) |
| `dart format --set-exit-if-changed` gagal | 7 file lama belum diformat dengan formatter Flutter 3.47.2 | Format seluruh proyek sekali (`9b92085`) |
| `git credential fill` untuk auth | Berisiko memancing kredensial | Pakai `gh auth login --web` yang resmi |

## Self-Verification Checklist

- [x] Branch kerja dibuat dari `develop` (`feat/notes-validation`).
- [x] PR kecil dengan template masalah → solusi → cara uji dan `Closes #2`.
- [x] `flutter analyze`, `dart format --set-exit-if-changed .`, `flutter test` hijau.
- [x] CI GitHub Actions hijau pada run nyata, bukan klaim.
- [x] Tabel usulan AI vs keputusan tersimpan di `docs/`.
- [x] Screenshot asli tersimpan di `screenshots/` tanpa subfolder.
- [ ] ≥ 3 komentar review sejawat ditindaklanjuti — **belum terpenuhi**,
      karena peer review eksternal tidak dilakukan (tidak ada pasangan
      reviewer). Tidak ada komentar yang dikarang untuk melengkapi ini.

## Mini Project / Industry Challenge

**13. Lanjutkan project Week 5–7: minimal 1 issue + 1 PR kecil di-merge, template PR lengkap, bukti mesin hijau, dokumentasi AI di `docs/`.**

Yang dikerjakan untuk bagian ini adalah siklus penuh Issue #2 → PR #4 →
merge ke `develop`, ditambah tindak lanjut review AI (Issue #6) dan rilis
paruh semester ke `main` lewat PR #7 (merge commit `36474b8`). Isi PR,
template, dan bukti mesin hijau sama seperti bagian-bagian di atas.

Fitur utama project saat ini: catatan offline dengan SQLite (tambah, lihat,
hapus, tandai dirty/synced), validasi input dua lapis (dialog UI + use case
`AddNote`), announcements cache-first dengan force offline, dan dark mode
yang tersimpan di preferences. Stack: Flutter 3.47.2, Riverpod, GoRouter,
sqflite, Dio, Clean Architecture feature-first.

Cara menjalankan:

```bash
cd 07-week-7-clean-architecture
flutter pub get
flutter run -d macos
```

## Refleksi

**1. Apa beda LGTM buta dengan approve yang bertanggung jawab? Apa risikonya bagi tim?**

LGTM buta berarti reviewer menyetujui tanpa membaca diff, sehingga semua
beban kualitas kembali ke author dan tidak ada jaring pengaman kedua.
Approve yang bertanggung jawab berarti reviewer benar-benar memeriksa
kebenaran, error path, dan dampak arsitektur sebelum setuju. Risikonya bagi
tim: bug lolos tanpa ada orang kedua yang paham perubahannya, dan lama-kelamaan
approval kehilangan makna karena dianggap stempel kosong.

**2. Kapan komentar wajib berstatus request changes, dan kapan cukup saran?**

Request changes kalau menyangkut kebenaran atau aturan yang disepakati:
bug nyata, error path salah, data tidak valid bisa masuk, pelanggaran
dependency rule, atau test wajib belum ada. Cukup saran kalau masih bisa
diperdebatkan: penamaan, struktur yang sama-sama valid, atau nitpick style.
Di praktikum ini contohnya: validasi judul kosong di domain layak request
changes, sedangkan gaya `StateProvider` legacy cukup jadi saran.

**3. Bagian mana dari review AI yang Anda tolak atau sederhanakan, dan mengapa?**

Saya menolak saran menghapus validasi `title.isEmpty` di dialog. Validasi UI
bekerja sinkron dan menjaga input pengguna tidak hilang, sementara validasi
domain baru berjalan setelah submit — keduanya concern berbeda, bukan
duplikasi. Saya juga menunda saran menambah widget test untuk SnackBar
karena butuh setup `sqflite_common_ffi`; aturan bisnisnya sendiri sudah
dijamin unit test `add_note_test.dart`.

**4. Satu hal konkret yang Anda perbaiki setelah review — apa dampaknya?**

Menambahkan `body.trim()` di use case `AddNote` (commit `4fe6510`).
Sebelumnya judul di-trim tapi body tidak, jadi pemanggil non-UI bisa
menyimpan isi catatan dengan spasi berlebih. Setelah diperbaiki, semua
input lewat domain layer ternormalisasi sama, dibuktikan unit test baru;
total test naik dari 14 ke 15 dan tetap hijau di CI.
