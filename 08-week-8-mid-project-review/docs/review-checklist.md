# Review Checklist — Week 8

Dibuat: 12 Des 2026. Objek review: proyek Clean Architecture Week 7
(`07-week-7-clean-architecture/`), branch `praktikum/week-7-clean-architecture`.

## Audit riwayat Git

Perintah yang dijalankan:

```bash
git log --oneline -15
git branch -a
git status --short
```

### Kondisi branch

| Branch | Posisi | Keterangan |
|---|---|---|
| `main` | `b61eeed` | Sama persis dengan `develop`, isi masih Week 6 |
| `develop` | `b61eeed` | Sudah ada di origin, belum berisi Week 7 |
| `feature/week8-review-preparation` | `b61eeed` | Branch kosong peninggalan persiapan, tidak ada commit unik |
| `praktikum/week-7-clean-architecture` | `a159942` | Berisi seluruh hasil Week 7 (11 commit), belum terintegrasi |

Temuan:

1. **Week 7 belum masuk `develop`/`main`.** Semua branch integrasi masih di
   titik Week 6 (`b61eeed`). Untuk praktikum ini Week 7 perlu masuk ke
   `develop` dulu supaya objek review benar-benar tersedia di branch integrasi.
2. **Branch `feature/week8-review-preparation` tidak dipakai** — tidak ada
   commit yang tidak ada di `main`. Kandidat untuk dihapus setelah praktikum,
   tapi untuk sekarang dibiarkan agar tidak mengubah apa pun tanpa kebutuhan.
3. **Tidak ditemukan commit langsung ke `main` yang melompati review** pada
   riwayat yang diperiksa; `main` hanya berisi rangkaian commit Week 5–6.
4. **Perubahan lokal Week 6 belum di-commit** (6 file modified, 2 file test
   untracked). Ini sengaja dibiarkan utuh sesuai instruksi dan tidak akan
   dibawa ke commit Week 8.

### Tabel kualitas pesan commit (simulasi penulisan ulang)

Tiga contoh pesan commit lama yang kurang jelas, ditulis ulang ke format
Conventional Commits. Ini hanya simulasi dokumentasi — commit asli yang sudah
dipublikasikan **tidak diubah**.

| Sebelum | Sesudah | Alasan |
|---|---|---|
| `Refactoring, testing, dan error umum` (`b61eeed`) | `refactor(auth): tangani error umum dan lengkapi testing` | Menyebut scope (`auth`), jenis perubahan (`refactor`), dan apa yang diperbaiki — bukan deskripsi generik "error umum" |
| `AI Challenge` (`a48a7dd`) | `docs: dokumentasikan AI challenge week 6` | "AI Challenge" tidak menjelaskan apakah itu kode, dokumen, atau konfigurasi; bentuknya label, bukan pesan commit |
| `P1_Login + secure storage + token refresh` (`2946360`) | `feat(auth): login dengan secure storage dan token refresh` | Awalan `P1_` adalah penanda internal praktikum, bukan tipe perubahan; nama fitur dan komponen lebih informatif |

Sebagai pembanding, pesan commit Week 7 (mis. `docs: consolidate week 7 README
and verify analyzer/tests`, `refactor: wire notes presentation through DI`)
sudah mengikuti format yang baik, jadi tidak perlu ditulis ulang.

## File tidak terlacak yang perlu diperhatikan

- `06-week-6-authentication-security-fcm/test/api_errors_test.dart` dan
  `auth_push_test.dart` — milik Week 6, menunggu keputusan terpisah.
- `07-week-7-clean-architecture/pubspec.yaml`, `pubspec.lock`,
  `analysis_options.yaml`, `.gitignore`, `.metadata`, `macos/` — file scaffold
  proyek Flutter yang belum pernah di-commit; di luar batas path Week 8.
- Berbagai `.DS_Store` — file sistem macOS, tidak relevan untuk repository.

## Checklist kesiapan tengah semester

| Aspek | Status | Bukti |
|---|---|---|
| Branching model dipahami | ✅ | `main`/`develop`/`feat/*` teridentifikasi di atas |
| Objek review jelas | ✅ | Proyek Clean Architecture Week 7 |
| Analyzer bersih | ✅ | `flutter analyze` → No issues found (12 Des 2026) |
| Test hijau | ✅ | `flutter test` → 15/15 passed (12 Des 2026) |
| Integrasi Week 7 ke develop | ✅ | PR #3 merged (`d07b576`) |
| Issue + PR kecil | ✅ | Issue #2 → PR #4 merged (`0c0cbd0`), issue tertutup otomatis |
| Peer review eksternal | ⚠️ | **Belum dilakukan** — tidak ada reviewer eksternal; PR #4 di-merge pemilik setelah self-review + verifikasi mesin. Keterbatasan ini didokumentasikan, bukan diklaim sebaliknya |
| CI GitHub Actions | ✅ | `.github/workflows/ci.yml`; run pada push `81ad6e1` success (1m32s) |
| AI code review | ✅ | `docs/ai-review-vs-keputusan.md` — 2 temuan terbukti, 1 saran ditolak |
