# Log AI — Week 10 Asisten Belajar

Log ini memisahkan prompt yang benar-benar tertulis di aplikasi, bantuan AI selama implementasi, dan bukti yang belum tersedia. Percakapan untuk mengerjakan repo bukan contoh respons live dari aplikasi.

## Prompt aplikasi (verbatim)

Sumber: [`lib/features/study_assistant/domain/study_assistant.dart`](../lib/features/study_assistant/domain/study_assistant.dart).

**System**

```text
Kamu tutor Flutter pemula. Jawab dalam Bahasa Indonesia dengan maksimal tiga poin singkat dan satu contoh kecil. Jangan meminta data pribadi. Jika tidak yakin, katakan.
```

**User — `reload`**

```text
Apa perbedaan hot reload dan hot restart di Flutter?
```

**User — `riverpod`**

```text
Kapan saya memakai ref.watch dan ref.read di Riverpod?
```

**User — `widgetTest`**

```text
Bagaimana cara mulai menulis widget test di Flutter?
```

Satu pilihan menjadi satu pesan `user`. Tidak ada rangkaian histori. Instruksi membatasi bentuk dan bahasa jawaban serta menyatakan agar tidak meminta data pribadi; instruksi bukan jaminan bahwa jawaban akan benar atau sepenuhnya mengikuti format.

## Konfigurasi dan keputusan yang diterapkan

- Aplikasi Flutter memakai raw HTTPS/Dio ke Claude Messages API karena panduan yang tersedia tidak menyediakan SDK Dart resmi. Default model `claude-opus-5-5`; header API versi `2026-10-21`; adaptive thinking dengan `effort: low`; `stream: true`; `max_tokens: 512`. Lihat [konfigurasi](../README.md#arsitektur-dan-konfigurasi) dan [petunjuk demo](../README.md#persiapan-dan-demo) untuk `--dart-define`. Cloud dinonaktifkan secara default dan tidak ada pemilihan model alternatif otomatis.
- Isi dikirim hanya lewat tombol **Kirim ke Claude**; tidak berisi catatan, histori, lampiran, atau ID perangkat. Kunci demo dikirim sebagai header autentikasi dan disimpan lewat secure storage. Tidak ada kunci asli atau log mentah dalam dokumentasi ini. Cache jawaban valid hanya ada selama sesi, dan preferensi kuota hanya menyimpan tanggal UTC serta jumlah percobaan.
- Parser SSE hanya menampilkan teks yang tampak bagi pengguna, bukan thinking. `message_stop`, `end_turn`, dan teks nonkosong membedakan sukses dari stream yang terputus. Timeout koneksi 10 detik, idle stream 20 detik, total jaringan 60 detik; fallback menampilkan panduan offline terpisah. Pembatalan eksplisit tidak diberi label timeout. Tidak ada retry otomatis.
- Tarif referensi Opus 5.5 dari panduan resmi Claude Code yang dibundel pada audit sebelumnya: USD 4/20 per juta token input/output. Asumsi 300 token input dan 512 token output memberi USD 0,01144 per percobaan atau USD 0,0572 untuk lima. Angka ini bukan hasil pengukuran token atau tagihan. Batas lima percobaan per instalasi per hari UTC dipakai sebagai mitigasi demo, bukan kuota per pengguna dan bukan batas tagihan Anthropic.

Rujukan: [Messages API](https://platform.claude.com/docs/en/api/messages), [versi API](https://platform.claude.com/docs/en/api/migration-2026-10-21), [streaming SSE](https://platform.claude.com/docs/en/build-with-claude/streaming), dan [harga](https://platform.claude.com/docs/en/about-claude/pricing). Halaman publik yang diperiksa pada audit sebelumnya tidak dapat dibaca (HTTP 403); format dan tarif referensi di atas merujuk pada panduan resmi yang dibundel, bukan konfirmasi terbaru melalui web atau API.

## Bantuan AI dan pemeriksaan

| Tahap | Bantuan yang digunakan | Pemeriksaan dan keterbatasan |
| --- | --- | --- |
| Rencana | Mencocokkan [Codelab](https://jti-polinema.github.io/flutter-codelab/10-minggu-10-ai-feature-integration/index.html) dan slide, mempertimbangkan salinan mandiri, dan memilih chat terpandu dengan loading sekaligus streaming. | Codelab dan slide sebagai acuan; keputusan memakai runner terpisah adalah desain proyek, bukan syarat resmi. |
| Implementasi awal | Menulis route, lapisan domain/data/presentasi, penyimpanan kunci, batas kuota, serta fixture. | Source dan konfigurasi macOS diperiksa; lint plist entitlement lulus pada tahap awal. Bukan bukti signing atau operasi Keychain. |
| Penyelesaian kode offline | Meninjau jalur `CancelToken` dan controller. Menjaga pembatalan pengguna tetap senyap dan mengutamakan klasifikasi deadline sebelum error parser. Menambah lima kasus transport dengan adapter palsu. | `Contoh é 👍` berasal dari fixture UTF-8, bukan jawaban Claude. |
| Dokumentasi | Menyalin prompt dari source, membedakan estimasi dan tagihan, serta menyiapkan [demo dan empat refleksi](../README.md#empat-refleksi). | Petunjuk demo dipisahkan dari hasil yang benar-benar diamati. |
| Verifikasi otomatis | Mereproduksi tiga kegagalan setelah delta SSE. Cleanup stream belum selesai saat assertion berjalan; satu giliran event loop nyata tanpa memajukan jam virtual membuat ketiganya lulus pada tes yang memakai adapter palsu dan parser aplikasi. Perbaikan hanya pada penjadwalan tes; assertion tetap. | Format lulus (46 berkas, 0 berubah). Analyzer: `No issues found!`. Suite Week 10: 45 lulus, termasuk 8 tes transport yang juga dijalankan terpisah. Tidak ada request live. |

## Hasil demo macOS dan pemeriksaan penyimpanan

- **Build dan smoke test offline:** Build debug macOS berhasil dengan `STUDY_ENABLE_CLOUD=false`. Halaman Catatan terbuka, **Force Offline** bisa dinyalakan, dan tombol **Kirim ke Claude** tidak aktif di **Asisten Belajar**. Panduan lokal Hot reload, Riverpod, dan Widget test tampil. Saat kembali ke Catatan, **Force Offline** masih aktif. Loading dan streaming diuji dengan fixture, bukan lewat layanan live pada smoke test ini.
- **Database saat runtime:** Pemeriksaan file yang sedang dibuka menunjukkan Week 10 memakai `offline_notes_week10.db` di kontainernya sendiri, sedangkan proses aplikasi sumber memakai `offline_notes.db` di kontainer berbeda. Isi database tidak dibaca untuk pemeriksaan ini. Lihat [hasil verifikasi di README](../README.md#bukti-dan-verifikasi).
- **Bukti konfigurasi Keychain:** Di plugin Darwin, opsi `accountName` menjadi service (`kSecAttrService`), sedangkan argumen `key` menjadi account/item (`kSecAttrAccount`). Pasangan Week 10 adalah `edu.polinema.praktikum.offlineNotesWeek10` dan `polinema.week10.study.claude_demo_key.v1`. Aplikasi sumber tidak ditemukan memakai Keychain pada bagian kode dan konfigurasi yang diperiksa, jadi tidak ada pasangan service/account sumber untuk dibandingkan langsung.
- **Uji Keychain dengan item sintetis:** Skrip Swift memakai Security Framework di luar aplikasi. Pasangan uji tidak ditemukan sebelum ditambah (`-25300`), ditemukan setelah ditambah (`0`), dan tidak ditemukan saat service diganti dengan nama pembanding sintetis (`-25300`). Penghapusan item uji berhasil (`0`) dan cek akhir tidak menemukannya lagi (`-25300`). Lookup hanya meminta status; tidak ada nilai item atau kredensial asli yang dibaca. Uji ini menunjukkan pembedaan service/account, bukan akses plugin Flutter saat runtime atau isolasi akses antar-aplikasi.

## Bukti yang belum tersedia

| Bukti | Status dan cara mencatat saat tersedia |
| --- | --- |
| Tangkapan layar untuk pengumpulan | Tangkapan asli dari smoke test offline sudah diambil dan masih tersimpan sementara. Belum ada tangkapan yang dimasukkan ke `screenshots/`. |
| Respons live pertama | **Belum tersedia.** Build debug dengan `STUDY_ENABLE_CLOUD=true` berhasil dibuka pada 14 Desember 2026. Layar **Asisten Belajar** menampilkan preset Hot reload dan tombol **Kirim ke Claude**, dengan **Force Offline** nonaktif pada proses uji. Kontrol izin sesi menghentikan klik otomatis sebelum tombol ditekan. Tidak ada request dikirim; loading, streaming, dan respons live belum teramati. Kunci tidak dibaca atau ditampilkan. Proses uji ditutup dan proses offline sebelumnya dibiarkan berjalan tanpa mengubah **Force Offline**. |
| Akses Keychain melalui plugin dan isolasi antar-aplikasi | Belum terbukti. Uji item sintetis tidak dijalankan melalui binary Week 10 atau aplikasi sumber. |
| Umpan balik pengguna | Belum ada. Jika ada uji sukarela, catat apakah peserta memahami data yang dikirim dan bisa membedakan jawaban cloud dari panduan offline. Tidak perlu mencatat identitas. |
