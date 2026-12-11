# Pertemuan Minggu 8 — Mid Project Review & Code Review

Praktikum ini mereview ulang pekerjaan paruh semester (Week 5–7) dengan sudut
pandang code review: audit git, issue tracking, PR kecil, CI, dan AI code
review. Objek review adalah proyek Clean Architecture Week 7
(`07-week-7-clean-architecture/`).

## Status Paruh Semester

| Aspek | Status |
|---|---|
| Aplikasi berjalan | ✅ Offline notes + announcements, identik dengan akhir Week 7 |
| `flutter analyze` | ✅ No issues found (12 Des 2026) |
| `flutter test` | ✅ 15/15 passed (12 Des 2026) |
| Format konsisten | ✅ `dart format --set-exit-if-changed .` bersih |
| CI GitHub Actions | ✅ Workflow `ci` hijau di `develop` (run 48856270899 & 48856689831) |
| Git Flow | ✅ `main` (rilis), `develop` (integrasi), `feat/*` (fitur) |
| Peer review eksternal | ⚠️ Belum dilakukan — lihat bagian Keterbatasan |

## Peta Issue & PR

| Item | Status | Keterangan |
|---|---|---|
| PR #1 | MERGED | Integrasi awal branch Week 7 |
| PR #3 | MERGED (`d07b576`) | Integrasi Week 7 (Clean Architecture) ke `develop` |
| Issue #2 | CLOSED | Validasi judul kosong belum ada di domain layer |
| PR #4 | MERGED (`0c0cbd0`) | `feat(notes): validasi judul kosong melalui use case AddNote` → menutup Issue #2 |
| PR #5 | MERGED (`95586c5`) | Sinkronisasi `develop` → `main` |
| Issue #6 | OPEN | Hapus & sinkronisasi catatan belum melalui domain layer (temuan review, pekerjaan lanjutan) |

## Fitur Utama

- Catatan offline dengan SQLite (tambah, lihat, hapus, tandai dirty/synced).
- Validasi input dua lapis: dialog UI + use case `AddNote` di domain layer.
- Announcements (cached posts) dengan pola cache-first dan force offline.
- Pengaturan dark mode yang tersimpan di preferences.

## Stack Teknologi

Flutter 3.47.2 (stable), Riverpod (state management + DI), GoRouter,
sqflite (SQLite lokal), Dio (HTTP), Clean Architecture feature-first
(`domain` / `data` / `presentation` per fitur).

## Cara Menjalankan

```bash
cd 07-week-7-clean-architecture
flutter pub get
flutter run -d macos      # atau device lain yang tersedia

# Pemeriksaan kualitas
dart format --set-exit-if-changed .
flutter analyze
flutter test
```

## Hasil yang Dicapai

1. **Audit git** — mengidentifikasi Week 7 yang belum terintegrasi, branch
   kosong peninggalan, dan 3 pesan commit lama yang ditulis ulang (simulasi)
   ke Conventional Commits → [docs/review-checklist.md](docs/review-checklist.md).
2. **Issue + PR kecil** — Issue #2 diperbaiki di branch `feat/notes-validation`
   (PR #4, < 300 baris, analyze/test hijau, screenshot disertakan) →
   [docs/issue-2-validasi-add-note.md](docs/issue-2-validasi-add-note.md).
3. **CI** — `.github/workflows/ci.yml` menjalankan `flutter pub get`,
   `dart format --set-exit-if-changed`, `flutter analyze`, dan `flutter test`
   pada push ke `main`/`develop` dan setiap PR. Dua run pertama hijau.
4. **AI code review** — 5 temuan, 2 terbukti benar (1 diperbaiki langsung,
   1 jadi Issue #6), 1 saran ditolak dengan alasan teknis →
   [docs/ai-review-vs-keputusan.md](docs/ai-review-vs-keputusan.md).
5. **Perbaikan konkret** — use case `AddNote` kini men-trim body selain judul
   (commit `4fe6510`), dibuktikan unit test baru.

## Screenshot

| Bukti | File |
|---|---|
| Riwayat & audit git | [screenshots/02-git-history-audit.png](screenshots/02-git-history-audit.png) |
| Issue & PR di GitHub | [screenshots/04-issue-dan-pr-integrasi.png](screenshots/04-issue-dan-pr-integrasi.png) |
| Analyze & test AddNote | [screenshots/05-add-note-analyze-test.png](screenshots/05-add-note-analyze-test.png) |
| CI GitHub Actions hijau | [screenshots/06-ci-github-actions.png](screenshots/06-ci-github-actions.png) |
| Aplikasi berjalan (uji manual) | [screenshots/07-uji-manual-aplikasi.png](screenshots/07-uji-manual-aplikasi.png) |
| Daftar PR GitHub | [screenshots/08-daftar-pr-github.png](screenshots/08-daftar-pr-github.png) |

## Keterbatasan

**Peer review eksternal belum dilakukan.** Praktikum ini dikerjakan tanpa
pasangan reviewer, sehingga tidak ada komentar review, approval, maupun
request changes dari orang lain pada PR #4 — dan tidak ada satu pun yang
dibuat-buat. Sebagai gantinya: PR #4 diperiksa ulang lewat self-review dan
verifikasi mesin (analyze/test/CI), AI code review dijalankan dan
diverifikasi manual, lalu PR di-merge oleh pemilik repository. Bagian
codelab yang membutuhkan interaksi dua orang (tukar PR, komentar
observasi→dampak→usulan dari reviewer, approve/request changes sejawat)
dinyatakan terbuka sebagai keterbatasan, bukan diklaim selesai.

## Refleksi

**1. Risiko LGTM tanpa pemeriksaan?**

LGTM buta menggeser seluruh beban kualitas ke author. Kalau reviewer hanya
menyetujui tanpa membaca diff, bug yang lolos tidak punya jaring pengaman
kedua — dan ketika terjadi di production, tidak ada yang benar-benar paham
perubahannya. Di tim, ini merusak kepercayaan pada proses review itu
sendiri: approval menjadi stempel kosong, sehingga approval yang sungguhan
pun ikut tidak berarti. Risiko teknisnya: error path, null case, dan
pelanggaran arsitektur lolos karena tidak ada mata kedua.

**2. Kapan Request Changes lebih tepat daripada komentar saran?**

Request changes ketika temuan menyangkut **kebenaran atau aturan yang
disepakati**: bug nyata, error path yang salah, data tidak valid bisa masuk,
pelanggaran dependency rule, atau test yang wajib belum ada. Komentar saran
cukup untuk hal yang bisa diperdebatkan: penamaan, struktur yang sama-sama
valid, atau nitpick style — karena memblokir merge untuk selera justru
memperlambat tim tanpa menambah keamanan. Contoh di praktikum ini: validasi
judul kosong di domain (kebenaran/arsitektur) layak request changes;
gaya `StateProvider` legacy cukup jadi saran.

**3. Saran AI yang ditolak/disederhanakan dan alasannya?**

AI mengusulkan menghapus validasi `title.isEmpty` di dialog karena "sudah
divalidasi di domain layer". Saya tolak: validasi UI bekerja sinkron, dialog
tetap terbuka dan input tidak hilang, sedangkan validasi domain baru jalan
setelah submit — menghapus validasi UI memperburuk UX tanpa manfaat
arsitektur. Dua lapis validasi itu bukan duplikasi, melainkan concern yang
berbeda (kehadiran input vs aturan bisnis). Detail lengkap di
`docs/ai-review-vs-keputusan.md`.

**4. Satu perbaikan konkret dan dampaknya?**

Menambahkan `body.trim()` di use case `AddNote` (commit `4fe6510`).
Sebelumnya judul di-trim tapi body tidak, sehingga pemanggil non-UI bisa
menyimpan isi catatan dengan spasi berlebih — tidak konsisten. Setelah
perbaikan, semua input yang masuk lewat domain layer ternormalisasi sama,
dibuktikan unit test baru; total test naik dari 14 ke 15 dan tetap hijau
di CI.
