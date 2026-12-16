# Week 10 — Integrasi Fitur AI di Offline Notes

Pada praktikum ini saya menambahkan **Asisten Belajar** ke Offline Notes Week 9. Fiturnya berupa chat terpandu dengan tiga topik Flutter: Hot reload, Riverpod, dan Widget test. Tampilan dan panduan lokal sudah dicoba di macOS. Jalur ke Claude sudah ada di kode, tetapi belum diuji dengan permintaan langsung ke API.

Acuan: [Codelab Week 10](https://jti-polinema.github.io/flutter-codelab/10-minggu-10-ai-feature-integration/index.html#0) dan [slide Week 10](https://jti-polinema.github.io/flutter-codelab/00-slides/Week_10_AI_Feature_Integration.html).

## 1. Tujuan dan persiapan praktikum

### Persiapan dan demo

Saya memakai proyek Offline Notes yang sudah menggunakan Flutter, Riverpod, GoRouter, dan SQLite. Tujuannya menambahkan bantuan belajar tanpa membuat pengguna bergantung pada internet untuk membuka panduan.

Untuk menjalankan versi offline di macOS, siapkan Xcode dan Flutter dengan Dart yang memenuhi `^3.13.2`. Dari root repository, masuk ke folder `10-week-10-ai-feature-integration`, lalu jalankan:

```sh
flutter pub get
flutter run -d macos --no-pub
```

Mode cloud mati secara default. Untuk mencoba panduan, buka **Asisten Belajar** dari halaman Catatan, pilih topik, lalu tekan **Lihat panduan offline**. Kunci API tidak diperlukan. **Force Offline** bisa diaktifkan di halaman Catatan untuk menguji bahwa tombol kirim tidak tersedia.

Jika nanti demo cloud diizinkan, build demo dapat dijalankan dengan `flutter run -d macos --no-pub --dart-define=STUDY_ENABLE_CLOUD=true`. Matikan **Force Offline** dan masukkan kunci demo dari akun provider sendiri melalui **Kelola kunci demo**. Kolom kunci tersamar; jangan menaruh kunci di source, argumen perintah, log, atau screenshot. Setelah demo, gunakan **Kelola kunci demo → Hapus kunci**. Ini petunjuk untuk pengujian berikutnya, bukan hasil uji live.

## 2. Pengenalan, arsitektur, dan desain prompt

### Arsitektur dan konfigurasi

Codelab menggunakan Gemini sebagai contoh. Di proyek ini, aplikasi memakai Claude Messages API untuk menghasilkan jawaban teks. Alurnya: halaman Asisten Belajar meneruskan topik ke controller Riverpod, lalu controller memanggil service yang mengirim permintaan lewat HTTPS. Fitur asisten tidak membaca database catatan. Jika mode cloud tidak bisa dipakai, panduan tiap topik tetap bisa dibuka dari materi lokal.

Model, versi API, dan opsi *adaptive thinking* dapat diatur lewat `STUDY_CLAUDE_MODEL`, `STUDY_CLAUDE_VERSION`, dan `STUDY_CLAUDE_ADAPTIVE`. Nilai bawaan dan bentuk permintaannya dicatat di [log konfigurasi AI](docs/ai-log.md#konfigurasi-dan-keputusan-yang-diterapkan). Kecocokan konfigurasi tersebut dengan API dan akses akun belum diuji langsung.

### Desain prompt

Saya memakai satu instruksi tutor dan satu pertanyaan bawaan per permintaan, tanpa riwayat percakapan atau kolom tanya bebas. Instruksi meminta jawaban dalam bahasa Indonesia, maksimal tiga poin singkat dan satu contoh kecil. Tutor juga diminta untuk tidak meminta data pribadi dan untuk mengatakan jika tidak yakin. Ini arahan untuk model, bukan jaminan isi jawabannya. Teks persis system prompt dan ketiga pertanyaan ada di [log prompt aplikasi](docs/ai-log.md#prompt-aplikasi-verbatim).

## 3. Membuat chat dan streaming respons

1. **Dependensi.** Saya menambahkan `flutter_secure_storage` untuk kunci demo. `dio`, `flutter_riverpod`, dan `shared_preferences` dipakai kembali untuk koneksi API, status layar, dan hitungan kuota. Daftar dependensi tercantum di [`pubspec.yaml`](pubspec.yaml).
2. **AI Service.** [`ClaudeMessagesClient`](lib/features/study_assistant/data/claude_messages_client.dart) mengirim permintaan streaming dengan Dio. Respons dibaca sebagai Server-Sent Events (SSE), sehingga teks jawaban bisa tampil bertahap tanpa menampilkan bagian *thinking* model.
3. **Chat Screen.** Di versi Week 9, halaman Catatan sudah punya pencarian dan pengaturan **Force Offline**, tetapi belum punya tombol **Asisten Belajar**. Sebagai pembanding, saya pakai screenshot asli dari dokumentasi Week 9 yang sudah ada sebelum integrasi (`903a9fe`).

![Halaman Catatan Week 9 sebelum ada tombol Asisten Belajar](../09-week-9-ai-assisted-development/screenshots/07-kueri-kosong.png)

*Pembanding dari Week 9. **Force Offline** nonaktif dan tombol Asisten Belajar belum ada; pengaturannya tidak sama dengan Gambar 1.*

Di Week 10, saya menambahkan tombol **Asisten Belajar** yang membuka rute `/study-assistant`. Saat mencoba build offline di macOS, saya mengaktifkan **Force Offline** dari halaman Catatan sebelum membuka fitur baru.

![Halaman Catatan dengan tombol Asisten Belajar dan Force Offline aktif](screenshots/01-force-offline.png)

*Gambar 1. Halaman Catatan setelah fitur ditambahkan, dengan Force Offline aktif.*

Di halaman asisten, saya bisa memilih satu dari tiga topik dan melihat pertanyaan serta keterangan data yang akan dikirim. Tombol **Kirim ke Claude** tidak aktif saat **Force Offline** menyala.

![Halaman Asisten Belajar dengan tiga topik dan tombol kirim nonaktif](screenshots/02-asisten-belajar.png)

*Gambar 2. Topik Hot reload terpilih. Pertanyaan tampil, tetapi tidak dikirim.*

Untuk jalur cloud, layar memberi tanda **Menunggu jawaban Claude…** sebelum ada teks, lalu **Jawaban AI sedang diterima** saat potongan teks mulai tampil. Label **Jawaban AI** dipakai setelah respons lengkap. Perubahan status ini diuji dengan respons uji pada widget test, bukan melalui sesi cloud.

## 4. OCR, Speech-to-Text, dan Image Understanding

- **OCR** membaca teks dari gambar, misalnya tulisan pada foto. Fitur ini tidak dibuat.
- **Speech-to-Text** mengubah ucapan menjadi teks. Fitur ini tidak dibuat.
- **Image Understanding** memakai gambar sebagai masukan untuk menjawab pertanyaan atau menjelaskan isinya. Fitur ini tidak dibuat.

Saya memilih satu fitur untuk mini project, yaitu chat terpandu berbasis teks. Tidak ada pengambilan foto, perekaman suara, atau pengiriman lampiran di Asisten Belajar.

## 5. Privasi, biaya, dan penanganan error

| Risiko | Mitigasi dan batasnya |
| --- | --- |
| Data pribadi terkirim | Membuka halaman tidak mengirim permintaan. Pengguna melihat pertanyaan sebelum menekan **Kirim ke Claude**. Yang dikirim hanya instruksi tutor dan satu pertanyaan bawaan, tanpa isi catatan, histori, lampiran, atau ID perangkat. Provider tetap menerima autentikasi dan metadata koneksi. |
| Kunci API bocor | Kolom kunci demo tersamar. Kunci disimpan lewat penyimpanan aman, bukan di source. Akses plugin ke Keychain saat aplikasi berjalan belum diuji. |
| Biaya bertambah | Maksimal satu permintaan aktif dan lima percobaan per instalasi per hari UTC. Percobaan dihitung sebelum akses jaringan. Jawaban lengkap disimpan di memori per topik selama sesi. Ini bukan kuota per akun atau batas tagihan. Biaya aktual belum diukur. |
| API gagal | Jika API gagal atau stream terputus, pesan dan panduan offline menggantikan teks parsial. Respons harus berisi teks dan penutup SSE yang valid (`end_turn` dan `message_stop`). Ini memeriksa kelengkapan, bukan kebenaran jawaban. Tidak ada retry otomatis. |

Panduan offline tersedia lewat tombol terpisah, jadi pengguna tidak perlu menunggu error untuk membukanya. Tampilan panduan dicoba langsung pada kegiatan berikut. Peralihan otomatis saat terjadi error diperiksa lewat tes, bukan lewat kegagalan API live.

## 6. Mini project dan pengujian

### Uji panduan offline di macOS

Saya mencoba build debug macOS dalam mode offline. Dengan **Force Offline** aktif, saya memilih **Hot reload** dan menekan **Lihat panduan offline**. Kartu lokal menjelaskan perbedaan hot reload dan hot restart.

![Kartu panduan offline Hot reload](screenshots/03-panduan-hot-reload.png)

*Gambar 3. Panduan Hot reload tampil tanpa panggilan ke Claude.*

Saya mengganti topik ke **Riverpod** dan membuka panduannya. Kartu menjelaskan kapan memakai `ref.watch` dan `ref.read`.

![Kartu panduan offline Riverpod](screenshots/04-panduan-riverpod.png)

*Gambar 4. Panduan Riverpod berisi penjelasan `ref.watch` dan `ref.read`.*

Saya melakukan hal yang sama pada topik **Widget test**. Yang tampil adalah panduan mulai menulis tes, bukan keluaran perintah `flutter test`.

![Kartu panduan offline Widget test](screenshots/05-panduan-widget-test.png)

*Gambar 5. Panduan lokal Widget test tampil di aplikasi.*

Saat kembali ke halaman Catatan, **Force Offline** masih aktif. Kelima gambar berasal dari aplikasi Week 10 di macOS. Tidak ada jawaban AI yang dihasilkan pada demo offline ini.

### Bukti dan verifikasi

Saya menjalankan ulang pemeriksaan dari folder Week 10 pada 17 Desember 2026 (WIB). `flutter analyze --no-pub` selesai tanpa masalah: `No issues found! (ran in 2.6s)`.

![Terminal menampilkan flutter analyze tanpa masalah dan exit code 0](screenshots/06-flutter-analyze.png)

*Gambar 6. Hasil `flutter analyze --no-pub`: tidak ada masalah.*

Lalu saya menjalankan `flutter test --no-pub --reporter expanded`. Semua **45 tes lulus**. Gambar berikut menampilkan baris ringkasan terakhir dari keluaran tes.

![Terminal menampilkan ringkasan 45 tes Flutter lulus dan exit code 0](screenshots/07-flutter-test.png)

*Gambar 7. Ringkasan `flutter test`: `00:01 +45: All tests passed!`*

[Tes widget](test/study_assistant_page_test.dart) memeriksa loading, streaming, klik ganda, cache sesi, Force Offline, dan fallback. [Tes parser SSE](test/study_sse_test.dart) memeriksa respons lengkap dan rusak. [Delapan tes transport](test/study_transport_test.dart) memeriksa antara lain timeout, kegagalan stream, dan kuota; semuanya termasuk dalam 45 tes di atas. Tes fitur AI memakai fixture atau adapter palsu, bukan Claude live.

Build debug offline berhasil. Proses Week 10 terlihat membuka `offline_notes_week10.db` di kontainer berbeda dari aplikasi sumber; isi database tidak diperiksa. Catatan build, pemeriksaan Keychain dengan item uji di luar aplikasi, serta hasil pemeriksaan format sebelumnya ada di [log AI](docs/ai-log.md). Pemeriksaan item tersebut tidak membuktikan akses plugin saat runtime atau isolasi antar-aplikasi.

### Bukti yang belum tersedia

- Uji Claude langsung belum dijalankan. Mode cloud perlu diaktifkan saat build dan aplikasi memerlukan kunci demo yang tersimpan. Build cloud sebelumnya sampai ke layar asisten, tetapi tombol kirim tidak ditekan. Untuk pemeriksaan ini, saya tidak membuka Keychain, tidak mengubah kunci atau konfigurasi rahasia, dan tidak mengirim permintaan ke API. Jadi belum ada screenshot pengiriman, loading, streaming, jawaban pertama, atau fallback akibat error API live. Panduan lokal dan hasil tes dengan fixture bukan bukti respons live.
- Belum ada bukti akses Keychain lewat plugin saat aplikasi berjalan, bukti isolasi Keychain antar-aplikasi, atau umpan balik pengguna.

## 7. Refleksi

### Empat refleksi

1. **Fitur AI mana yang Anda integrasikan dan mengapa?** Saya memilih chat terpandu untuk tiga pertanyaan Flutter. Topik yang sudah disiapkan memberi titik awal untuk belajar tanpa harus menulis prompt sendiri atau mengirim isi catatan.
2. **Bagaimana Anda melindungi privasi pengguna saat menggunakan AI API?** Saya menampilkan pertanyaan sebelum dikirim dan membatasi pesannya pada instruksi tutor serta pertanyaan pilihan. Kunci demo ditangani lewat penyimpanan aman, bukan ditulis di kode.
3. **Fallback apa yang Anda sediakan jika layanan AI error?** Tiap topik punya panduan lokal. Jika stream gagal di tengah jalan, potongan jawaban diganti dengan pesan dan panduan itu. Panduan juga bisa dibuka langsung tanpa jaringan.
4. **Satu hal yang Anda pelajari tentang UX fitur AI di mobile?** Teks yang sudah mulai tampil belum tentu jawaban lengkap. Karena itu saya membedakan label menunggu, menerima jawaban, jawaban selesai, dan panduan offline. Perbedaannya sudah diperiksa di tes widget, tetapi belum diuji dengan pengguna.
