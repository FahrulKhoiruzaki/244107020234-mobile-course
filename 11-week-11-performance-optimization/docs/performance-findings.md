# Temuan performa — Week 11

**Chrome Web:** [enam trace panel](performance-report.md#perbandingan-panel-before-dan-after) menunjukkan durasi `BUILD` turun pada kedua fase refresh setelah satu perubahan cakupan `ref.watch`. Dampak pada kelancaran scroll dan FPS belum terbukti. **iOS:** [dua snapshot Memory DEBUG](performance-report.md#ios-memory-debug) mengukur perubahan memori selama navigasi, bukan dampak optimasi Web atau performa dalam mode PROFILE.

## Percobaan baseline native (historis)

- Target: iPhone 11, iOS 26.2. Saat dicek ulang, macOS tidak melihatnya di daftar USB. Xcode CoreDevice dan Flutter mendeteksinya lewat jaringan lokal; `pairingState: paired`, `developerModeStatus: enabled`, dan `tunnelState: connected`. `xctrace` masih mencantumkannya di `Devices Offline`.
- Alat: Flutter 3.47.2, Dart 3.13.2, dan DevTools 2.60.0.
- `flutter run --profile` berhasil membangun aplikasi lewat Xcode (34,1 detik). Itu waktu build, bukan frame time. `codesign` menyatakan bundle `valid on disk`. Provisioning belum kedaluwarsa, mencakup iPhone 11, dan cocok dengan entitlement aplikasi.

### Log instalasi — 17 Desember 2026 (WIB)

| Waktu | Sumber dan hasil |
| --- | --- |
| 01:10:14 | Log sistem macOS, CoreDevice: `3002 — Failed to install the app on the device`; penyebab di bawahnya `MIInstallerErrorDomain Code=13`: `This device has reached the maximum number of installed apps using a free developer profile`. |
| 01:10:35 | Xcode Run mencatat `Tidak Dapat Menginstal “Week5 Offline Notes”`. Log Xcode menunjuk `IDEInstallCoreDeviceWorker` dengan error kuota yang sama. |
| 01:11:48 | Saat percobaan instalasi langsung, log juga mencatat CoreDevice `4011` (layanan developer disk image tidak lagi aktif) dan `4000` (perangkat terputus). Perintah `devicectl` kemudian timeout setelah 25 detik. |

**Diagnosis:** Percobaan awal tertahan di instalasi karena kuota Xcode Personal Team, bukan karena pairing atau profil kedaluwarsa. Saat dicek ulang, Week 11 tidak tercantum di daftar aplikasi terpasang dan prosesnya tidak terlihat. Pesan Flutter `The Dart VM Service was not discovered after 60 seconds` muncul ketika aplikasi belum berhasil dipasang; belum ada dasar untuk menyimpulkan koneksi DevTools rusak. Putusnya sesi CoreDevice pada percobaan berikutnya tidak menjelaskan penolakan kuota sebelumnya.

Tidak ada pengaturan perangkat yang diubah, data yang dihapus, atau instalasi ke iPad. Opsi tanpa menghapus aplikasi adalah memakai signing dari tim Apple Developer Program yang sudah tersedia dan berwenang, setelah disetujui. [Batas Xcode Personal Team menurut Apple](https://developer.apple.com/help/account/basics/about-your-developer-account).

## iOS Simulator — Performance PROFILE dan Memory DEBUG

- **Performance PROFILE belum terukur.** Preflight sebelumnya menemukan bahwa SDK Flutter 3.47.2 hanya mengizinkan `BuildMode.debug` pada iOS Simulator (`packages/flutter_tools/lib/src/ios/simulators.dart:395–396`); `commands/run.dart:896–903` memeriksa dukungan mode sebelum menjalankan target. Scheme `Runner` memiliki konfigurasi `Profile`, tetapi itu tidak mengubah batas SDK. Tidak ada rekaman Performance PROFILE baru.
- **17 Desember 2026:** peluncuran DEBUG hanya memverifikasi [daftar kosong](../screenshots/ios-simulator-debug-daftar-kosong.png). Pengukuran berikut memakai sesi baru.

### Memory DEBUG pada 23 Desember 2026

Di iPhone 17 Pro Simulator (iOS 26.5, Flutter 3.47.2, DEBUG), [DevTools Memory](../screenshots/ios-memory-debug-20261223/connected.png) terhubung ke isolate `main #1`. Setelah verifikasi awal satu catatan sintetis, [snapshot pertama](../screenshots/ios-memory-debug-20261223/snapshot-1.png) dan [snapshot kedua](../screenshots/ios-memory-debug-20261223/snapshot-2.png) diambil dari daftar stabil dalam isolate yang sama, dengan tepat lima siklus detail → daftar di antaranya.

- **Heap dan instance.** Dart Heap naik **150,1 → 158,3 MB**, sedangkan Reachable naik **147,8 → 148,4 MB**. [Ringkasan CSV](../screenshots/ios-memory-debug-20261223/instances.csv) mencatat **783.062 → 790.399** instance secara agregat dan **20 → 21** untuk package aplikasi. Selisih snapshot **+7.337** lebih besar daripada jumlah delta CSV Diff **+4.569** karena 13 pasangan library/kelas dengan kenaikan total **2.768** tidak muncul di ekspor Diff. [Rincian perhitungan](performance-report.md#rekonsiliasi-instance).
- **Retensi halaman detail.** `NoteDetailPage` naik dari **1 ke 2 instance** dan **32 ke 64 B** retained. [Diff Snapshots](../screenshots/ios-memory-debug-20261223/diff.png) pada [baris `NoteDetailPage`](../screenshots/ios-memory-debug-20261223/diff-detail.png) menunjukkan New 2, Released 1, Persisted 0, Delta +1 dan retained delta +32 B. Jadi, instance awal dilepas. Kedua instance pada snapshot akhir terhitung baru. Jumlah `NotesPage` dan kedua kelas `Note` tetap satu per kelas.
- **Batas interpretasi.** Satu rangkaian lima siklus dalam mode DEBUG hanya membandingkan dua titik waktu. Kenaikan heap dan retensi ini tidak membuktikan ataupun menyingkirkan kebocoran memori. Hasil Simulator tidak mengukur performa PROFILE atau dampak optimasi Web.

## Uji kompatibilitas Web — 17 Desember 2026 (WIB)

- **Lingkungan:** Flutter 3.47.2, Chrome 159.0.8154.60, macOS. Runner Web standar hanya dibuat di salinan sementara. `lib/`, `pubspec.yaml`, dan `pubspec.lock` diverifikasi identik dengan Week 11; tidak ada package baru.
- **Peluncuran:** `flutter run -d chrome --profile --no-pub` dijalankan pada loopback dengan `STUDY_ENABLE_CLOUD=false`. Flutter mencatat `Launching lib/main.dart on Chrome in profile mode...`. Chrome memuat `main.dart.js` dengan HTTP 200 dan menampilkan halaman Offline Notes. Waktu kompilasi bukan metrik performa aplikasi.
- **Kegagalan yang terlihat:** `Gagal memuat catatan: Gagal memuat catatan dari penyimpanan lokal.` Saat **Coba lagi** ditekan, debugger berhenti pada `StateError` dengan pesan `databaseFactory not initialized`, pada jalur `openNotesDb()` → `getDatabasesPath()` → `databaseFactory`. Lihat [screenshot halaman Chrome](../screenshots/chrome-storage-error.png).
- **Lokasi di kode:** [`openNotesDb()`](../lib/data/local/db.dart#L4-L8) memanggil API SQLite global. [`NoteRepositoryImpl`](../lib/features/notes/data/repositories/note_repository_impl.dart#L25-L29) mengubah kegagalan ini menjadi pesan penyimpanan lokal. `sqflite` 2.4.6 mendaftarkan platform Android, iOS, dan macOS, bukan Web, dan tidak ada database factory Web yang dikonfigurasi di proyek. `shared_preferences` dan `flutter_secure_storage` punya implementasi Web dalam lockfile, tetapi keduanya bukan backend SQLite untuk daftar catatan.
- **Dampak saat itu:** daftar, scroll, detail, dan pull-to-refresh tidak bisa diukur. Ini kendala kompatibilitas, bukan temuan performa.

SQLite Web kemudian ditambahkan tanpa mengganti backend native. Setelah [verifikasi CRUD dan persistensi di folder asli](../README.md#verifikasi-ui-chrome-dari-folder-asli), daftar bisa direkam. Verifikasi CRUD tersebut bersifat historis, bukan hasil AFTER.

## Temuan awal — Flutter Web di Chrome (historis)

Ketiga rekaman CDP historis memakai viewport **390 × 844 CSS px**, mode profile CanvasKit, dan 24 catatan sintetis. Waktu di bawah relatif terhadap marker `W11-baseline:list`. Lihat [metode, angka per rekaman, dan batasannya](performance-report.md#baseline-historis-flutter-web-di-chrome--17-desember-2026-wib). Angka ini mendasari pemilihan optimasi, bukan pembanding numerik untuk AFTER.

| Observasi yang berulang | Bukti dari trace 01–03 | Apa yang belum terbukti |
| --- | --- | --- |
| Membuka detail termasuk dua tugas main thread terlama di setiap rekaman. | Di sekitar **1,25 s**, `RunTask` memerlukan **10,86–11,98 ms**; span `Frame` di dalamnya **9,43–10,36 ms**. | Belum diketahui apakah biaya transisi ini menyebabkan frame terlambat ditampilkan atau apakah ada pekerjaan yang bisa dihilangkan. |
| Layout lebih menonjol pada satu frame selama swipe cepat. | Di sekitar **0,58 s**, tiga `RunTask` yang sebanding memerlukan **10,85–11,74 ms**; `LAYOUT` masing-masing **4,17 / 4,11 / 4,95 ms**. | Span ini tidak mengidentifikasi widget penyebab atau layout yang tidak perlu. Daftar sudah memakai `ListView.builder` sejak sebelum baseline. |
| Setelah kembali ke daftar, ada lonjakan `BUILD` saat fase gulir balik ke atas. | Di sekitar **3,22–3,24 s**, satu `RunTask` per rekaman mencakup span `BUILD` **4,41 / 4,69 / 4,87 ms**. | `BUILD` adalah durasi, bukan jumlah widget yang terbangun ulang. Belum ada bukti rebuild berlebih. |

## Audit atribusi dan kandidat optimasi

Audit rekaman historis memasangkan marker, span Flutter, event Blink/SharedWorker, serta stack V8 yang dipetakan ke sumber Dart. Lihat [angka dan metode per rekaman](performance-report.md#audit-atribusi-tiga-trace-cdp). Ketiga puncak di atas berulang, tetapi tidak otomatis berarti ada tiga bottleneck aplikasi. Tautan baris kode di bawah menunjuk implementasi saat ini; penjelasan stack merujuk build historis.

### Buka detail — navigasi hangat, bukan bukti SQLite lambat

- **Terbukti:** sampel pada ketiga trace memetakan tap ke [`context.push('/note/${note.id}')`](../lib/features/notes/presentation/pages/notes_page.dart#L214-L220). Route [`/note/:id`](../lib/main.dart#L47-L57) membentuk `NoteDetailPage`; pada trace 02, sampel dalam span terbesar masuk ke [`NoteDetailPage.build` dan cabang `data`](../lib/pages/note_detail_page.dart#L13-L25). Stack juga memuat navigasi Flutter, pencarian `Hero`, layout sliver, dan pengiriman semantics/fokus ke Web. Kerja itu bukan semuanya milik widget detail. Tidak terlihat `FunctionCall` SharedWorker SQLite di interval `detail`–`back` pada ketiga trace.
- **Indikasi:** pengukuran membuka ulang ID yang sama setelah warm-up. [`FutureProvider.family` detail](../lib/data/providers.dart#L73-L75) tidak memakai `autoDispose`; cabang `data` yang tersampel dan tidak adanya kerja worker yang teramati konsisten dengan hasil provider yang masih tersedia. Ini tidak mengukur pembukaan pertama atau membuktikan bahwa detail tidak pernah menjalankan SQL. Jalur kode pembacaan detail adalah [pencarian satu ID](../lib/data/repositories/note_repository.dart#L18-L29), bukan baca ulang seluruh daftar.
- **Hipotesis yang ditahan:** memindahkan `watch` detail ke body berpotensi menghindari rebuild AppBar pada transisi provider, tetapi belum ada biaya transisi provider yang terisolasi di baseline hangat. Uji jumlah build scaffold/body dan query pada buka dingin serta buka ulang hangat sebelum menjadikannya kandidat. Pertahankan kondisi `loading`, error, data kosong, dan alur edit. Jangan mengubah cache atau lifecycle provider sebagai jalan pintas: itu bisa menambah query dan mengubah pengalaman buka ulang.

### Swipe cepat — layout Flutter, bukan layout DOM

- **Terbukti:** di dalam `LAYOUT`, stack memuat `RenderViewport.performLayout` → `RenderSliverList.performLayout`, `BuildOwner.buildScope`, dan pemasangan elemen. Ada pula jalur `RenderParagraph` ke pembentukan paragraf CanvasKit. `Layout` Blink muncul sebagai event terpisah pada `RunTask` yang sama, bukan sumber angka `LAYOUT` Flutter. Tidak terlihat `FunctionCall` worker SQLite selama fase tersebut.
- **Indikasi:** hasil ini konsisten dengan kerja [`ListView.builder`](../lib/features/notes/presentation/pages/notes_page.dart#L208-L224) ketika anak baru masuk rentang viewport/cache. Sampel yang dipetakan juga memuat `_RenderListTile.performLayout`, tetapi tidak mengidentifikasi baris atau widget aplikasi yang paling mahal. [`NoteTile`](../lib/widgets/note_tile.dart#L17-L42) memuat dua teks dan chip kondisional; tinggi baris dapat berubah berdasarkan isi dan skala teks.
- **Hipotesis yang ditahan:** sederhanakan struktur baris hanya jika diagnosis per widget menunjukkan kerja yang tidak perlu dan bentuk serta semantics tetap sama. Menghapus pembungkus untuk baris bersih tidak diuji oleh baseline ini (semua 24 catatan berstatus dirty). Jangan memaksa tinggi tetap, membatasi teks, atau menambah `RepaintBoundary`: tidak ada bukti bahwa pemotongan konten aman atau bahwa repaint, bukan layout, adalah sasaran. Default delegate `ListView.builder` juga sudah menambahkan batas repaint per anak.

### Gulir balik — refresh pertama terjadi sebelum tarikan yang disengaja

- **Terbukti:** [`top` menandai awal dua swipe balik](performance-report.md#audit-atribusi-tiga-trace-cdp), bukan posisi daftar sudah stabil. Setelah `touchend` swipe kedua dan sebelum marker `refresh`, ketiga trace memuat `RefreshIndicator` → [`onRefresh` / `ref.refresh`](../lib/features/notes/presentation/pages/notes_page.dart#L208-L210) → `rawQuery`/pengiriman pesan → SharedWorker. Trace 02 juga langsung menyampel [closure `notesProvider`](../lib/features/notes/presentation/providers/notes_providers.dart#L24-L33). Tarikan yang disengaja kemudian menjalankan jalur itu sekali lagi. Jadi rekaman ini memuat dua refresh lokal, bukan scroll balik murni yang diikuti satu refresh.
- **Indikasi:** puncak `BUILD` **4,41–4,87 ms** terjadi setelah callback refresh pertama; stack menunjukkan `BuildOwner.buildScope` dan pembaruan elemen, termasuk widget di luar baris pada sejumlah sampel. Pada build historis sebelum optimasi, `NotesPage.build` berlangganan hasil aktif sekaligus membangun bagian halaman lain. `NotesPage.build` juga tersampel pada refresh yang disengaja di trace 01. Ini membuat cakupan rebuild layak diuji. Sampel tidak menetapkan provider sebagai penyebab tunggal puncak atau memisahkan kontribusi animasi indikator, sliver, dan pembaruan state. Kerja SQLite berlangsung di thread berbeda; durasinya bukan durasi `BUILD`.

### Prioritas

**Satu optimasi diterapkan:** [`_NotesContent`](../lib/features/notes/presentation/pages/notes_page.dart#L158-L172) sekarang memanggil `ref.watch(searchQueryProvider)` dan `ref.watch(activeProvider)`, dengan `activeProvider` dipilih dari `notesProvider` dan `searchResultsProvider`. [`NotesPage`](../lib/features/notes/presentation/pages/notes_page.dart#L68-L75) tetap mengawasi status offline dan jumlah catatan dirty, tetapi tidak lagi berlangganan hasil daftar/pencarian. Ini mempersempit langganan Riverpod, bukan mengubah kebijakan refresh atau caching. Retry dan refresh memakai provider aktif yang sama. Analyzer dan 47 tes lulus. Kedua build pembanding hanya berbeda pada `notes_page.dart`.

**Terukur pada refresh:** [3 BEFORE dan 3 AFTER](performance-report.md#perbandingan-panel-before-dan-after) berhasil dibuka ulang. Median puncak `BUILD` turun dari **3,974 ke 2,948 ms** pada refresh setelah swipe balik kedua dan dari **4,419 ke 2,899 ms** pada refresh yang disengaja. Di masing-masing fase, seluruh nilai `after` lebih rendah daripada seluruh nilai `before`. Kedua jalur refresh, `rawQuery`, dan aktivitas SharedWorker tetap teramati. Ini mendukung manfaat pada fase refresh, bukan membuktikan durasi eksklusif atau jumlah rebuild per widget, maupun jumlah query SQL.

**Tidak terbukti pada scroll atau kelancaran keseluruhan:** median puncak `LAYOUT` saat swipe naik dari **6,950 ke 7,498 ms**, dengan rentang yang tumpang tindih. Median `RunTask` terpanjang pada skenario naik dari **25,441 ke 26,417 ms**; tidak ada tugas ≥50 ms di jendela skenario. Tiga run per build tidak cukup untuk menyimpulkan perubahan FPS atau menetapkan regresi layout. [Uji UI AFTER](performance-report.md#regresi-ui-after) memverifikasi pemuatan 24 catatan setelah reload, pencarian, fokus, detail/form, dan posisi daftar, tanpa menyimpan mutasi CRUD.

**Belum direkomendasikan:** menambah pagination/lazy list, cache gambar/jaringan, atau cache query untuk mengurangi dua refresh. List sudah lazy, skenario tidak menggunakan gambar jaringan atau API, dan menghapus refresh pertama akan mengubah perilaku yang direkam. Ekstraksi widget/`const` tanpa target rebuild tertentu tidak dihitung sebagai optimasi tambahan. Codelab menargetkan minimal tiga masalah dan tiga optimasi relevan; tiga observasi ini belum mendukung tiga perubahan. Baru satu optimasi yang terukur. Pengukuran heap iOS terpisah tidak menambah jumlah optimasi atau membuktikan masalah memori.

## Tindak lanjut fungsional CRUD AFTER

[CRUD historis sebelum optimasi](../README.md#verifikasi-ui-chrome-dari-folder-asli) dan [regresi AFTER tanpa mutasi](performance-report.md#regresi-ui-after) bukan bukti persistensi perubahan baru. [Uji CRUD AFTER terpisah](performance-report.md#crud-after-pada-satu-catatan-sintetis) memakai build profile / CanvasKit lokal, origin `http://127.0.0.1:54237/`, dan tab serta profil Chrome uji yang sama.

- **Tambah tidak lulus untuk judul dan isi.** Judul sintetis tampil dan penghitung naik 24 → 25, tetapi isi kosong pada [daftar](../screenshots/chrome-ui-paired-after-crud-diagnostik-1797515659310.png), [detail](../screenshots/chrome-ui-paired-after-crud-diagnostik-1797515714603.png), dan [nilai awal form edit](../screenshots/chrome-ui-paired-after-crud-01-form-edit-awal.png). Ini bukan kegagalan insert total atau sekadar pemotongan teks daftar. [Dialog](../lib/widgets/note_form_dialog.dart#L44-L58) mengambil nilai dari dua controller dan membolehkan isi kosong. Bukti tambah tidak menunjukkan nilai controller saat simpan, sehingga belum bisa menetapkan sumber kehilangan isi: input pengujian, alur aplikasi, atau penyimpanan.
- **Edit dan persistensi lulus pada catatan yang sama.** Judul dan isi revisi bertahan setelah kedua kolom kehilangan fokus ([form](../screenshots/chrome-ui-paired-after-crud-02-form-edit-setelah-blur.png)). Setelah otorisasi SQLite WASM diberikan, **Simpan** ditekan sekali. Judul dan isi revisi terverifikasi pada [detail](../screenshots/chrome-ui-paired-after-crud-03-detail-hasil-edit.png) dan [daftar](../screenshots/chrome-ui-paired-after-crud-04-daftar-hasil-edit.png), lalu tetap tampil [setelah reload pertama](../screenshots/chrome-ui-paired-after-crud-06-detail-setelah-reload-pertama.png). Keberhasilan edit tidak menjelaskan isi kosong pada operasi tambah awal.
- **Hapus dan persistensi penghapusan lulus.** Tombol **Hapus catatan** dipilih dari baris revisi yang cocok persis. Catatan uji hilang dan penghitung kembali ke 24, lalu tetap 24 [setelah reload kedua](../screenshots/chrome-ui-paired-after-crud-08-daftar-setelah-reload-kedua.png). Pemeriksaan dengan menggulir daftar mengonfirmasi 24 judul dan teks isi `BL-W11-001`–`BL-W11-024` melalui UI, tanpa akses langsung ke IndexedDB.
- **Error/retry AFTER belum diuji.** Isi kosong bukan bukti kegagalan baca SQLite. Tidak ada injeksi gangguan; belum ditemukan metode yang terbukti aman dan dapat dipulihkan. Tidak ada perubahan pada kesimpulan performa.
