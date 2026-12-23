# Week 11 — Optimasi Performa Offline Notes

## 1. Selamat datang

Pada [Codelab Week 11](https://jti-polinema.github.io/flutter-codelab/11-minggu-11-performance-optimization/index.html#0), saya melanjutkan **Offline Notes dari Week 10** (`7c55aeb`). Saya ingin tahu bagian mana yang paling banyak memakan waktu saat daftar digulir, detail dibuka, dan data dimuat ulang. Ketiga aktivitas ini bisa dilakukan tanpa memanggil API Asisten Belajar.

Saya mulai dari kode, tes, dan lockfile Week 10, lalu menambahkan dukungan untuk menjalankan aplikasi di iOS dan menyesuaikan pengaturan analisis folder platform. Karena pengujian di iPhone terkendala instalasi, saya membandingkan performa di **Flutter Web**. Untuk melihat objek yang masih tersimpan setelah membuka detail berulang kali, saya memakai **iOS Simulator**.

## 2. Konsep Optimasi Performa Flutter

Saat daftar berubah, Flutter membangun ulang widget yang perlu diperbarui (*rebuild*), mengatur posisi dan ukurannya (*layout*), lalu menggambarnya. Jika pekerjaan untuk satu frame selesai terlalu lambat, tampilan bisa tersendat. Waktu membangun widget hanya salah satu bagian dari proses itu.

Contohnya, saat saya menyegarkan daftar, isi catatan bisa berubah sementara tombol di bagian atas tetap sama. Pertanyaan saya: **apakah bagian atas halaman juga perlu ikut dibangun ulang ketika hasil daftar berubah?**

## 3. Flutter DevTools: Profiling CPU dan Memori

Codelab meminta pengukuran lewat tab **Performance** di Flutter DevTools dalam mode `--profile`. Dari sana kita bisa memeriksa frame merah/kuning, rata-rata waktu per frame, dan fungsi yang memakan waktu di *flame chart* (diagram urutan pemanggilan fungsi).

### Kendala di iOS

- **iPhone 11:** `flutter run --profile -d <id-iphone>` berhasil membuat build, tetapi instalasi ditolak karena kuota aplikasi pada *free developer profile* sudah penuh. [Log instalasi 17 Desember 2026](docs/performance-findings.md#log-instalasi--17-desember-2026-wib) mencatat `MIInstallerErrorDomain Code=13`.
- **iOS Simulator:** Flutter 3.47.2 hanya mendukung mode DEBUG pada Simulator, meskipun Xcode menyediakan konfigurasi `Profile`. Percobaan membuat build DEBUG berhasil, tetapi saat itu baru sampai tahap build. [Rincian dukungan mode](docs/performance-findings.md#ios-simulator--performance-profile-dan-memory-debug).

Jadi, **iOS Performance PROFILE belum terukur**. Saya memakai panel Performance di Chrome DevTools untuk merekam Flutter Web mode profile. Ukuran layar di Chrome dibuat menyerupai ponsel, tetapi warna dan waktu frame di Chrome tidak bisa dipakai untuk mengisi hasil iOS. Tab **Memory** di Flutter DevTools saya gunakan terpisah untuk [dua snapshot DEBUG di Simulator](#ios-memory-debug).

### Menyiapkan Offline Notes di Chrome

Pada percobaan awal di salinan sementara, halaman terbuka tetapi daftar gagal dimuat. Saat saya menekan **Coba lagi**, debugger menunjukkan `Bad state: databaseFactory not initialized` dari `getDatabasesPath()`. Saat itu aplikasi belum memilih pengelola SQLite untuk Web. [Diagnosis penyimpanan](docs/performance-findings.md#uji-kompatibilitas-web--17-desember-2026-wib).

![Pesan gagal memuat catatan dari penyimpanan lokal di Chrome](screenshots/chrome-storage-error.png)

*Pesan saat daftar gagal dibaca. Penyebabnya saya telusuri lewat debugger.*

Setelah memakai `sqflite_common_ffi_web` versi `1.3.2` di salinan sementara, saya bisa menambah, membaca, mengedit, mencari, dan menghapus catatan. Hasil edit dan penghapusan tetap sesuai setelah halaman dimuat ulang (*reload*). Saya kemudian memeriksa lagi aplikasi di folder asli Week 11. Dukungan Web dan tombol **Ubah catatan** diperlukan untuk pengujian, jadi keduanya tidak saya hitung sebagai optimasi.

<details>
<summary>Catatan build Simulator dan penyimpanan Web</summary>

- `flutter --verbose build ios --simulator --debug --no-pub` menghasilkan `build/ios/iphonesimulator/Runner.app` dengan exit code `0`. Log lokal: `.dart_tool/week11-verification/ios-build-verbose.log`.
- Folder asli memakai runner Web, `sqflite_common_ffi_web` `1.3.2`, `sqlite3.wasm`, dan `sqflite_sw.js` ([lisensi](web/SQLITE-WEB-NOTICES.txt)). Aplikasi memilih pengelola SQLite Web setelah inisialisasi Flutter dan hanya saat `kIsWeb` bernilai benar.
- Di Web, `offline_notes_week11.db` tersimpan di IndexedDB pada profil browser dan alamat yang sama, termasuk port. Data yang bertahan setelah reload belum menjamin aplikasi bisa dibuka tanpa internet. Di iOS, SQLite tetap memakai `offline_notes_week10.db` dengan struktur tabel dan versi skema yang sama.

</details>

### Verifikasi UI Chrome dari folder asli

**Sebelum optimasi**, saya menguji Flutter Web mode profile di profil Chrome terpisah pada `http://127.0.0.1:54237/`. Ukuran tampilan 390 × 844 CSS px, DPR 2, input sentuh, tanpa pembatasan kecepatan. Semua langkah berikut lulus pada versi awal ini.

| Langkah | Hasil dan tangkapan layar |
| --- | --- |
| Buka aplikasi dan form | [Daftar awal](screenshots/chrome-ui-original-01-daftar-awal.png) menampilkan **Belum ada catatan**. [Form tambah](screenshots/chrome-ui-original-02-form-tambah.png) menampilkan kolom judul, isi, dan tombol Simpan. |
| Tambah dan baca | `UJI-W11-ASLI-001` beserta isi awal muncul di [daftar setelah simpan](screenshots/chrome-ui-original-03-catatan-ditambahkan.png) dan [halaman detail](screenshots/chrome-ui-original-04-detail-catatan.png). |
| Edit dan cari | [Detail hasil edit](screenshots/chrome-ui-original-05-hasil-edit.png) menampilkan judul berakhiran `-REVISI` dan isi baru. [Pencarian judul revisi](screenshots/chrome-ui-original-06a-pencarian-cocok.png) menemukan catatan, sedangkan [`TIDAK-COCOK-W11-ASLI`](screenshots/chrome-ui-original-06b-pencarian-tidak-cocok.png) tidak menemukan hasil. |
| Reload pertama | [Detail setelah reload](screenshots/chrome-ui-original-07-detail-setelah-reload.png) tetap menampilkan `UJI-W11-ASLI-001-REVISI` dan `Catatan sintetis Week 11: isi setelah diubah.` |
| Hapus dan reload kedua | Setelah saya menghapus catatan uji lewat UI, [daftar tanpa filter kembali kosong](screenshots/chrome-ui-original-08-setelah-hapus.png). [Setelah reload kedua](screenshots/chrome-ui-original-09-setelah-reload-kedua.png), catatan tidak muncul lagi. |

<details>
<summary>Catatan teknis pengujian UI awal</summary>

Otomasi mouse lewat Chrome DevTools Protocol (CDP) sempat kehabisan waktu. Percobaan dengan keyboard memunculkan [peringatan judul kosong](screenshots/chrome-ui-original-diagnostic-1797455703558.png). Saya menyelesaikan skenario dengan input sentuh tanpa mengubah kode. Lapisan inspeksi pada gambar 03–06b dibiarkan apa adanya.

Kedua reload membuat dokumen baru pada alamat dan profil yang sama. Lebar tampilan sempat terbaca 980 CSS px saat halaman dimuat. Saya memeriksa dan mengambil gambar 07–09 setelah ukurannya kembali ke 390 × 844 CSS px. Data browser tidak dibersihkan. Setelah reload kedua, Chrome masih mendeteksi IndexedDB `sqflite_databases` versi 1 dan SharedWorker. Log lokal di `.dart_tool/week11-verification/`: `chrome-ui-original.log` dan `chrome-profile-original.log`.

</details>

## 4. Mengurangi Widget Rebuild yang Tidak Perlu

Offline Notes memakai Riverpod. Lewat `ref.watch`, sebuah widget mengikuti perubahan data dari *provider*, yaitu sumber data yang dipantau widget tersebut. Saat nilainya berubah, Riverpod bisa meminta widget itu dibangun ulang.

Awalnya, `NotesPage` memantau kata kunci pencarian dan hasil daftar sekaligus membangun judul halaman, tombol, dan isi daftar. Saya memilih untuk memeriksa batas ini karena hanya bagian daftar yang perlu menampilkan hasil pencarian.

## 5. Lazy Loading, Pagination, dan Optimasi Gambar

Daftar sudah memakai [`ListView.builder`](lib/features/notes/presentation/pages/notes_page.dart#L208-L224). Flutter membuat baris sesuai kebutuhan saat daftar digulir. Ini berbeda dengan *pagination*, yaitu mengambil data sedikit demi sedikit per halaman.

Pada skenario dengan 24 catatan, saya belum menemukan bukti bahwa pengambilan data perlu dibagi per halaman. Baris catatan berisi teks dan penanda status, tanpa gambar dari jaringan. Jadi, saya tidak menambahkan pagination atau cache gambar.

## 6. Optimasi Jaringan dan Caching

Saat daftar disegarkan, aplikasi membaca ulang catatan dari SQLite lokal. Selama pengukuran, `STUDY_ENABLE_CLOUD=false`. Tidak ada sinkronisasi, penggunaan Asisten Belajar, atau permintaan berbayar.

Karena itu, saya memeriksa apa yang terjadi pada tampilan setelah data dibaca. Menyimpan hasil kueri di cache atau melewatkan salah satu refresh justru akan mengubah alur yang sedang dibandingkan.

## 7. Praktikum: Optimasi Performa Aplikasi Nyata

### Langkah 1: Baseline Profiling

Pada 17 Desember 2026, saya merekam kondisi awal Flutter Web dengan **CanvasKit**, mesin yang menggambar tampilan Flutter di browser. Saya memakai 24 catatan sintetis dengan urutan: buka daftar → gulir cepat → buka detail → kembali → gulir ke atas → tarik untuk menyegarkan daftar.

Dalam [tiga rekaman awal lewat CDP](docs/performance-report.md#tiga-rekaman-sebanding-sebelum-optimasi), rata-rata durasi `Frame` per rekaman berkisar **1,71–1,76 ms**. `Frame` di sini mengukur lamanya Flutter Web bekerja untuk satu frame, bukan waktu sampai gambar tampil di layar. `RunTask`, yaitu satu tugas di thread utama Chrome, paling lama **11,98 ms**. Tidak ada tugas yang mencapai 50 ms selama skenario.

![Flame chart pada jalur Main di Chrome DevTools Performance](screenshots/before-profile.png)

*Rekaman tambahan kondisi awal, sepanjang 5,36 detik di panel. Tiga rekaman CDP tidak memiliki metadata frame halaman yang lengkap untuk diimpor ke panel. Keempat rekaman awal ini tidak masuk hitungan BEFORE dan AFTER di langkah 4.*

### Langkah 2: Identifikasi Masalah

Hal yang paling membantu saat membaca rekaman adalah melihat **kapan refresh dimulai**. Ternyata gerakan kedua saat menggulir kembali ke atas sudah memicu refresh lokal, sebelum saya sengaja menarik daftar.

| Aktivitas | Yang terlihat di tiga rekaman awal |
| --- | --- |
| Membuka detail setelah pemanasan | `Frame` terpanjang **9,43–10,36 ms** mencakup navigasi, pembuatan dan penataan widget, serta pembaruan aksesibilitas dan fokus. Tidak terlihat panggilan fungsi pada worker SQLite di fase ini. Waktu tersebut bukan waktu kueri atau waktu membuka detail pertama kali. |
| Menggulir cepat | Flutter membutuhkan **4,11–4,95 ms** untuk `LAYOUT`, termasuk menata area daftar, baris, dan paragraf. `Layout` milik mesin browser Blink tercatat terpisah, **0,13–0,17 ms**. Belum terlihat baris mana yang perlu diubah. |
| Menggulir kembali ke atas | Setelah refresh pertama dimulai, puncak `BUILD` mencapai **4,41–4,87 ms**. `BUILD` adalah waktu Flutter membangun widget, bukan jumlah widget yang dibangun ulang. Rekaman juga menunjukkan `ref.refresh`, kueri `rawQuery`, dan aktivitas worker SQLite. |

Ketiga pola ini belum membuktikan tiga masalah. Saya memilih [menelusuri cakupan rebuild saat refresh](docs/performance-findings.md#audit-atribusi-dan-kandidat-optimasi) karena hasil daftar dipantau oleh seluruh halaman. Rekaman belum memisahkan biaya masing-masing widget, termasuk indikator refresh.

### Langkah 3: Terapkan Optimasi

Saya menerapkan **satu optimasi** di `notes_page.dart`: memindahkan dua pemanggilan `ref.watch` dari `NotesPage.build` ke [`_NotesContent`](lib/features/notes/presentation/pages/notes_page.dart#L158-L172).

- `ref.watch(searchQueryProvider)` mengikuti kata kunci pencarian.
- `ref.watch(activeProvider)` mengikuti `notesProvider` untuk daftar biasa atau `searchResultsProvider` saat mencari.

Dengan begitu, perubahan hasil daftar atau pencarian tidak lagi meminta seluruh `NotesPage` dibangun ulang lewat dua langganan tadi. Halaman tetap bisa dibangun ulang ketika status offline atau jumlah catatan yang belum tersinkron berubah. Tombol **Coba lagi** dan refresh tetap memakai provider aktif. Kueri, cache, tata letak baris, dan alur edit tidak berubah.

### Langkah 4: Verifikasi Profiling

Saya membandingkan **tiga rekaman BEFORE dan tiga AFTER** di Chrome DevTools Performance. Untuk membuat BEFORE, saya membalik enam perubahan terkait optimasi di `notes_page.dart`. Jadi, BEFORE adalah versi pembanding yang dibuat ulang, bukan build dari rekaman awal. Kedua versi hanya berbeda pada file tersebut.

Profil Chrome awal sudah tidak ditemukan. Saya memakai satu profil pengganti, tab, dan alamat yang sama untuk kedua versi. Saya membuat [24 catatan lewat UI](screenshots/chrome-panel-paired-dataset-before.png) (`BL-W11-001`–`BL-W11-024`) sekali saja. Tangkapan daftar memperlihatkan `BL-W11-024` di atas dan penghitung **Belum tersinkron: 24**.

Setelah satu kali pemanasan per versi, saya mulai dari daftar tanpa filter, menggulir cepat, membuka `BL-W11-021`, kembali, menggulir balik dua kali, lalu menarik daftar dan menunggu sampai stabil. Pada keenam rekaman, judul dan isi detail sesuai, posisi daftar kembali, dan kedua refresh lokal terjadi. Saya tidak mengukur scroll tanpa refresh secara terpisah.

<details>
<summary>Pengaturan Chrome dan enam file rekaman</summary>

Flutter Web mode profile, CanvasKit lokal, Chrome 159.0.8154.60 di macOS, `http://127.0.0.1:54237/`. Tampilan Responsive 390 × 844 CSS px, DPR 2, satu titik sentuh, pratinjau 75%, tanpa pembatasan kecepatan. Di panel Performance, **Screenshots aktif** dan **Memory nonaktif**. [Urutan dan pengaturan lengkap](docs/performance-report.md#metode-pengukuran-berpasangan).

Keenam file rekaman (*trace*) berhasil dibuka ulang di Chrome DevTools Performance:

- BEFORE: [01](docs/chrome-panel-paired-before-01.json.gz) · [02](docs/chrome-panel-paired-before-02.json.gz) · [03](docs/chrome-panel-paired-before-03.json.gz)
- AFTER: [01](docs/chrome-panel-paired-after-01.json.gz) · [02](docs/chrome-panel-paired-after-02.json.gz) · [03](docs/chrome-panel-paired-after-03.json.gz)

</details>

Untuk setiap metrik, saya mengambil nilai tengah (median) dari tiga rekaman per versi. Misalnya, untuk `BUILD` saya mencatat durasi tertinggi pada tiap fase refresh di masing-masing rekaman, lalu mengambil mediannya.

| Metrik di Chrome | BEFORE | AFTER | Perubahan |
| --- | ---: | ---: | ---: |
| Puncak `BUILD` saat refresh pertama | 3,974 ms | 2,948 ms | −25,8% |
| Puncak `BUILD` saat refresh yang disengaja | 4,419 ms | 2,899 ms | −34,4% |
| Rata-rata durasi `Frame` per rekaman | 1,935 ms | 1,740 ms | −10,1% |
| `RunTask` terpanjang selama skenario | 25,441 ms | 26,417 ms | +3,8% |

Pada kedua fase refresh, ketiga puncak `BUILD` AFTER lebih rendah daripada semua puncak BEFORE. Namun, median tugas terpanjang di Chrome justru naik. Tidak ada tugas yang mencapai 50 ms selama keenam skenario. Hasil ini **belum membuktikan FPS naik atau scroll lebih mulus**. [Angka per rekaman dan rentang hasil](docs/performance-report.md#perbandingan-panel-before-dan-after).

![Panel Performance Chrome untuk rekaman AFTER 03](screenshots/after-profile.png)

*Panel AFTER 03 menampilkan aktivitas dan cuplikan layar selama 5,32 detik. Bagian skenario yang dihitung berlangsung 5,135 detik. Pasangannya adalah [panel BEFORE 03](screenshots/chrome-panel-paired-before-03.png), bukan gambar kondisi awal di langkah 1.*

#### Regresi UI AFTER

Sebelum merekam AFTER, saya memeriksa kembali fungsi aplikasi tanpa menyimpan perubahan. Setelah satu reload, 24 catatan masih tersedia. Pencarian dengan dan tanpa hasil, fokus kolom, pengosongan kata kunci, pembukaan detail, pembatalan form tambah dan edit yang sudah terisi, serta posisi daftar saat kembali semuanya lulus. [Hasil dan bukti tiap langkah](docs/performance-report.md#regresi-ui-after).

#### CRUD AFTER pada satu catatan sintetis

Setelah perekaman, saya menguji tambah, baca, edit, dan hapus di tab serta profil Chrome yang sama. Berbeda dengan [uji sebelum optimasi](#verifikasi-ui-chrome-dari-folder-asli), **penambahan judul dan isi tidak lulus**. Judul tersimpan, tetapi isinya kosong. Penyebabnya belum diketahui.

| Langkah | Hasil dan bukti |
| --- | --- |
| Tambah dan baca | Dari [24 catatan belum tersinkron](screenshots/chrome-ui-paired-after-crud-00-daftar-awal-prapengujian.png), penghitung naik ke 25. Judul `CRUD-W11-AFTER-20261217-01` muncul, tetapi [daftar](screenshots/chrome-ui-paired-after-crud-diagnostik-1797515659310.png) dan [detail](screenshots/chrome-ui-paired-after-crud-diagnostik-1797515714603.png) menampilkan **Tidak ada isi catatan**. |
| Edit catatan yang sama | [Form awal](screenshots/chrome-ui-paired-after-crud-01-form-edit-awal.png) menunjukkan judul lama dan isi kosong. [Isian revisi](screenshots/chrome-ui-paired-after-crud-02-form-edit-setelah-blur.png) bertahan setelah fokus berpindah. Setelah satu kali simpan, `CRUD-W11-AFTER-20261217-01-REVISI` dan `Catatan sintetis CRUD AFTER: isi hasil edit.` tampil di [detail](screenshots/chrome-ui-paired-after-crud-03-detail-hasil-edit.png) dan [daftar](screenshots/chrome-ui-paired-after-crud-04-daftar-hasil-edit.png). |
| Reload pertama | Judul dan isi revisi tetap tampil di [daftar](screenshots/chrome-ui-paired-after-crud-05-daftar-setelah-reload-pertama.png) dan [detail](screenshots/chrome-ui-paired-after-crud-06-detail-setelah-reload-pertama.png). Penghitung tetap 25. |
| Hapus dan reload kedua | Saya hanya menghapus catatan revisi lewat tombol pada barisnya. Penghitung kembali ke 24 [setelah dihapus](screenshots/chrome-ui-paired-after-crud-07-daftar-setelah-hapus.png) dan tetap 24 [setelah reload kedua](screenshots/chrome-ui-paired-after-crud-08-daftar-setelah-reload-kedua.png). Catatan uji tidak muncul lagi. |

Saya menggulir daftar untuk memastikan 24 catatan profiling masih ada. Kedua reload dilakukan di tab yang sama, terpisah dari reload saat regresi. Saya tidak membuat catatan uji kedua atau mengakses IndexedDB secara langsung. [Rincian pengujian CRUD AFTER](docs/performance-report.md#crud-after-pada-satu-catatan-sintetis).

Pemulihan lewat **Coba lagi** saat SQLite gagal dibaca di browser AFTER belum diuji. Saya belum menemukan cara yang aman untuk memicu gangguan lalu memulihkannya.

### Langkah 5: Memory Profiling

#### iOS Memory DEBUG

Pada 17 Desember 2026, saya baru sampai pada [daftar kosong di Simulator](screenshots/ios-simulator-debug-daftar-kosong.png). Pada **23 Desember 2026**, saya menjalankan Offline Notes di **iPhone 17 Pro Simulator, iOS 26.5, Flutter 3.47.2, mode DEBUG**. [DevTools Memory](screenshots/ios-memory-debug-20261223/connected.png) terhubung ke `main #1`, yaitu lingkungan eksekusi Dart (*isolate*) aplikasi.

Saya memeriksa [judul dan isi di form](screenshots/ios-memory-debug-20261223/typed.png), lalu menyimpan `W11-MEMORY-TEST-001` satu kali. Judul dan isinya sama di [daftar](screenshots/ios-memory-debug-20261223/saved.png) dan [halaman detail](screenshots/ios-memory-debug-20261223/verified-detail.png). Kunjungan awal ini tidak dihitung sebagai siklus pengukuran.

Setelah daftar stabil, saya mengambil snapshot pertama, membuka detail dan kembali ke daftar **tepat lima kali**, lalu menunggu daftar stabil lagi sebelum mengambil snapshot kedua. Keduanya diambil dalam sesi dan isolate yang sama. [Bukti tiap siklus](docs/performance-report.md#ios-memory-debug).

`Dart Heap` adalah ruang memori untuk objek Dart. `Reachable` menunjukkan berapa banyak memori yang ditempati objek yang masih bisa dijangkau aplikasi. Untuk halaman detail, saya membandingkan jumlah objek (*instance*) dan ukuran memori yang ikut tertahan oleh objek tersebut (*retained size*).

| Metrik | [Snapshot awal: main-1](screenshots/ios-memory-debug-20261223/snapshot-1.png) | [Snapshot akhir: main-2](screenshots/ios-memory-debug-20261223/snapshot-2.png) |
| --- | ---: | ---: |
| Dart Heap | 150,1 MB | 158,3 MB |
| Reachable | 147,8 MB | 148,4 MB |
| Total instance dari CSV snapshot | 783.062 | 790.399 |
| Instance package aplikasi | 20 | 21 |
| Instance `NoteDetailPage` | 1 | 2 |
| Retained size `NoteDetailPage` | 32 B | 64 B |

Di [Diff Snapshots](screenshots/ios-memory-debug-20261223/diff.png), [baris `NoteDetailPage`](screenshots/ios-memory-debug-20261223/diff-detail.png) menunjukkan 2 instance baru, 1 dilepas, dan 0 bertahan dari snapshot awal. Selisihnya **+1 instance dan +32 B**. Artinya, dua objek di akhir bukan objek lama yang terus bertahan.

Pada [ringkasan CSV](screenshots/ios-memory-debug-20261223/instances.csv), selisih total kedua snapshot adalah **+7.337** instance, sedangkan penjumlahan perubahan di CSV Diff adalah **+4.569**. Ada 13 pasangan library dan kelas dengan kenaikan total **2.768** yang tidak tercantum di ekspor Diff. [Perhitungan per kelas](docs/performance-report.md#rekonsiliasi-instance).

Dart Heap naik **8,2 MB** dan Reachable naik **0,6 MB**. Dua titik pengamatan dari satu rangkaian lima siklus DEBUG belum menunjukkan tren jangka panjang. Dari hasil ini saya belum bisa memastikan ada atau tidaknya kebocoran memori.

## 8. Tugas dan Refleksi

### Pemeriksaan kode

Hasil berikut berasal dari pemeriksaan pada kode optimasi. Log lokal tersimpan di `.dart_tool/week11-verification/`.

| Perintah | Hasil |
| --- | --- |
| `flutter pub get --enforce-lockfile` | Lulus. Lockfile sudah disesuaikan saat integrasi Web. |
| `flutter analyze --no-pub` | Tidak ada masalah (`optimization-01-analyze.log`). |
| `flutter test --no-pub --reporter expanded` | **47 tes lulus** (`optimization-01-test.log`). Angka 45 tes berasal dari pemeriksaan sebelumnya. |

[Tes widget daftar](test/notes_search_empty_state_test.dart) mencakup percobaan ulang dan refresh dengan maupun tanpa pencarian, serta penyimpanan hasil edit saat berhasil dan saat gagal dengan isian tetap tersedia. Tes ini tidak menggantikan pemeriksaan data setelah reload di Chrome.

### Refleksi

Saya awalnya mengira gerakan kembali ke atas hanya menggulir daftar. Setelah melihat urutan kejadian di rekaman, saya baru tahu bahwa gerakan itu juga memicu refresh. Tanpa memisahkan kedua aktivitas tersebut, saya bisa salah mengira waktu membangun ulang widget sebagai biaya scroll.

Memindahkan `ref.watch` ke `_NotesContent` membuat saya perlu memperhatikan pembagian data antara halaman dan isi daftar. Keuntungannya, saya bisa menguji satu perubahan tanpa mengubah cara mengambil data. Penurunan paling besar terlihat pada puncak `BUILD` saat refresh yang disengaja (**34,4%**). Karena baru satu teknik yang diuji, saya belum bisa membandingkan dampaknya dengan teknik lain.

[Target minimal tiga masalah dan tiga optimasi belum terpenuhi](docs/performance-report.md#evaluasi-persyaratan-codelab). Jika praktikum dilanjutkan, saya akan menyiapkan iPhone yang bisa dipasangi build PROFILE, lalu mengukur waktu frame dan memeriksa flame chart. Saya juga ingin membandingkan pembukaan detail pertama dengan pembukaan berikutnya dan mengukur scroll tanpa refresh sebelum memutuskan apakah perlu optimasi lain.

Untuk kasus isi kosong di Chrome, langkah berikutnya adalah memeriksa nilai kedua kolom tepat sebelum disimpan. Untuk memori, saya perlu mengamati beberapa rangkaian navigasi agar bisa melihat apakah jumlah objek terus bertambah.
