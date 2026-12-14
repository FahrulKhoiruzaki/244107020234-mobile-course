# Week 10 — Asisten Belajar di Offline Notes

Praktikum ini menambahkan satu fitur AI ke Offline Notes Week 9: **chat terpandu untuk belajar Flutter**. Dari halaman Catatan, buka **Asisten Belajar** dan pilih Hot reload, Riverpod, atau Widget test. Aplikasi menampilkan pertanyaan yang akan dikirim. Pengguna dapat memilih **Kirim ke Claude** atau **Lihat panduan offline**. Panduan offline adalah materi lokal, bukan jawaban AI.

Acuan: [Codelab Polinema](https://jti-polinema.github.io/flutter-codelab/10-minggu-10-ai-feature-integration/index.html) dan [slide Week 10](https://jti-polinema.github.io/flutter-codelab/00-slides/Week_10_AI_Feature_Integration.html). Teks persis system prompt dan ketiga user prompt ada di [log AI](docs/ai-log.md#prompt-aplikasi-verbatim).

## Persiapan dan demo

Jalankan perintah dari `10-week-10-ai-feature-integration/`. Target demo adalah macOS dengan Xcode dan Flutter yang menyertakan Dart sesuai `sdk: ^3.13.2`. Untuk setup awal di checkout baru, jalankan `flutter pub get`. Dependensi checkout ini sudah ter-resolve.

- **Offline (default):** jalankan `flutter run -d macos --no-pub`. Di Catatan, aktifkan **Force Offline** bila ingin memeriksa mode tersebut, lalu buka Asisten Belajar. Pilih topik dan tekan **Lihat panduan offline**; kunci API tidak diperlukan.
- **Cloud (setelah izin terpisah untuk demo dan request live):** jalankan `flutter run -d macos --no-pub --dart-define=STUDY_ENABLE_CLOUD=true`. Matikan **Force Offline**. Buka **Kelola kunci demo**, masukkan kunci demo milik sendiri di kolom tersamar, lalu tekan **Simpan**. Jangan masukkan kunci ke source, argumen perintah, log, atau screenshot. Setelah demo, pilih **Kelola kunci demo → Hapus kunci**.
- **Alur yang akan diperiksa:** setelah pengguna menekan **Kirim ke Claude**, aplikasi menampilkan indikator loading lalu teks yang diterima bertahap. Jika respons gagal, aplikasi menampilkan pesan yang sesuai dan panduan offline. Pengguna dapat mencoba lagi secara manual bila kirim tersedia; tidak ada retry otomatis.

Langkah di atas adalah petunjuk demo. Hasil yang sudah diamati di macOS dicatat di [Bukti dan verifikasi](#bukti-dan-verifikasi). Demo cloud belum dijalankan.

## Arsitektur dan konfigurasi

GoRouter menambahkan rute `/study-assistant` pada Offline Notes. Controller menggunakan Riverpod dan pengaturan **Force Offline** yang sudah ada. Dio mengirim satu system prompt dan satu pertanyaan preset melalui HTTPS ke Claude Messages API, lalu membaca streaming SSE. `flutter_secure_storage` menyimpan kunci demo dan `shared_preferences` menyimpan hitungan kuota. Kode fitur AI tidak membaca database catatan. Dependensi dan constraint aktual tercantum di [`pubspec.yaml`](pubspec.yaml).

Cloud nonaktif secara default. Build demo dapat mengatur `STUDY_CLAUDE_MODEL`, `STUDY_CLAUDE_VERSION`, dan `STUDY_CLAUDE_ADAPTIVE`; default serta bentuk request tercatat di [log AI](docs/ai-log.md#konfigurasi-dan-keputusan-yang-diterapkan). Akses model untuk akun demo dan kompatibilitas API belum diuji live.

## Privasi, risiko, dan biaya

| Risiko | Mitigasi dan batasnya |
| --- | --- |
| Data pengguna terkirim | Tidak ada pengiriman saat layar dibuka. Isi request hanya instruksi tutor dan pertanyaan bawaan yang dipilih setelah penjelasan pada layar. Isi catatan, histori, lampiran, dan pengenal perangkat tidak ditambahkan ke payload. Provider menerima header autentikasi dan metadata koneksi. |
| Kunci API bocor | Aplikasi menyediakan kolom tersamar dan memakai `flutter_secure_storage` untuk menyimpan dan menghapus kunci demo. Akses plugin ke Keychain saat aplikasi berjalan belum diuji. Penyimpanan aman tidak melindungi perangkat yang sudah dikuasai pihak lain. |
| Panggilan berulang menaikkan biaya | Maksimal satu request aktif dan lima percobaan cloud per instalasi per hari UTC. Percobaan dihitung sebelum request; cache jawaban valid di memori menghindari request ulang untuk topik yang sama selama satu sesi. Batas ini mitigasi untuk demo, **bukan** kuota per pengguna/akun seperti yang disebut Codelab, dan bukan batas tagihan provider. Biaya aktual belum diukur. |
| API gagal atau stream tidak lengkap | Pesan ramah dan panduan offline menggantikan teks parsial jika gagal. Jawaban final perlu teks nonkosong dan penutup SSE yang valid sebelum disimpan di cache. Pemeriksaan ini tidak menjamin jawaban model benar atau relevan. |

## Bukti dan verifikasi

### Tes otomatis

| Pemeriksaan | Hasil aktual |
| --- | --- |
| `dart format --set-exit-if-changed .` | Lulus: 46 berkas diperiksa, 0 berubah. |
| `flutter analyze --no-pub` | `No issues found!`. |
| `flutter test --no-pub` | 45 tes lulus, 0 gagal. |
| Tes terfokus di [`test/study_transport_test.dart`](test/study_transport_test.dart) | 8 tes lulus; ini bagian dari suite Week 10, bukan 8 tes tambahan. |

Tes widget mencakup loading, streaming, cache, Force Offline, dan fallback. Tes parser dan transport memakai fixture dan adapter palsu, bukan respons Claude live.

### Build, demo offline, dan penyimpanan

| Pemeriksaan | Hasil dan batasnya |
| --- | --- |
| Build debug macOS | Berhasil dengan `flutter build macos --debug --no-pub --dart-define=STUDY_ENABLE_CLOUD=false`. |
| Smoke test offline | Halaman Catatan terbuka. Setelah **Force Offline** dinyalakan, navigasi ke **Asisten Belajar** berhasil dan tombol **Kirim ke Claude** tidak aktif. Panduan lokal Hot reload, Riverpod, dan Widget test tampil. Saat kembali ke Catatan, **Force Offline** masih aktif. Tidak ada request Claude. |
| Database saat aplikasi berjalan | Terpisah. File yang dibuka proses Week 10 adalah `offline_notes_week10.db` di kontainer `edu.polinema.praktikum.offlineNotesWeek10`. Proses aplikasi sumber membuka `offline_notes.db` di kontainer `com.example.week5OfflineNotes`. Yang diperiksa adalah path file yang dibuka kedua proses, bukan isi database. |
| Konfigurasi Keychain | Service `edu.polinema.praktikum.offlineNotesWeek10` dan account/item `polinema.week10.study.claude_demo_key.v1` terverifikasi dari kode aplikasi dan plugin. Ini nama pengenal di Keychain, bukan nilai API key. |
| Uji Keychain dengan item sintetis | Skrip di luar aplikasi menambah satu item nonrahasia. Pasangan service/account yang tepat ditemukan, pasangan dengan service pembanding tidak ditemukan, dan item uji tidak ditemukan lagi setelah dihapus. Tidak ada nilai item yang dibaca. Ini menguji pembedaan pasangan nama, bukan akses plugin Flutter saat runtime atau isolasi akses antar-aplikasi. |

### Yang masih belum lengkap

- Belum ada uji cloud/live Claude atau output AI pertama. Materi lokal dan fixture tidak menggantikan respons live.
- Akses plugin Flutter ke Keychain saat runtime dan isolasi akses Keychain antar-aplikasi belum terbukti.
- Tangkapan layar asli smoke test ada di penyimpanan sementara, tetapi belum dimasukkan ke `screenshots/` untuk pengumpulan.
- Belum ada umpan balik dari uji coba pengguna.

## Empat refleksi

1. **Fitur AI mana yang Anda integrasikan dan mengapa?** Chat terpandu untuk tiga pertanyaan Flutter yang spesifik. Preset memberi titik awal untuk belajar tanpa memerlukan isi catatan pribadi.
2. **Bagaimana Anda melindungi privasi pengguna saat menggunakan AI API?** Batasi isi request pada prompt publik, jelaskan apa yang dikirim sebelum pengguna menekan tombol, dan simpan kunci demo di secure storage, bukan di source atau log.
3. **Fallback apa yang Anda sediakan jika layanan AI error?** Setiap topik punya panduan lokal yang tidak memerlukan jaringan atau kunci. Jika stream gagal, panduan menggantikan jawaban parsial.
4. **Satu hal yang Anda pelajari tentang UX fitur AI di mobile?** Teks yang sudah mulai tampil belum tentu jawaban yang selesai. Label loading, streaming, jawaban final, dan panduan offline membantu membedakan keadaan itu; pemahamannya belum diuji dengan pengguna.
