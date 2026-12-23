# Laporan pengukuran performa — Week 11

**Status:** [3/3 BEFORE dan 3/3 AFTER di Chrome DevTools Performance](#perbandingan-panel-before-dan-after) selesai dan seluruh rekaman berhasil dibuka ulang. Enam trace ini mengukur satu optimasi di Flutter Web; empat trace historis di bawah tidak ikut dalam perbandingan. iOS Performance PROFILE belum terukur. [iOS Memory DEBUG](#ios-memory-debug) selesai pada 23 Desember 2026: dua snapshot dalam satu isolate mengapit tepat lima siklus detail → daftar.

## Cakupan native menurut codelab

[Codelab resmi](https://jti-polinema.github.io/flutter-codelab/11-minggu-11-performance-optimization/index.html#0) meminta sesi Flutter DevTools Performance dalam mode profile: rekam daftar → scroll cepat → detail → kembali → pull-to-refresh, catat frame merah/kuning, rata-rata frame time, dan fungsi teratas di flame chart, lalu ulangi setelah optimasi. Tabel ini khusus metrik native, **bukan** hasil Chrome.

| Pengukuran | Sebelum | Sesudah |
| --- | --- | --- |
| Frame merah/kuning | Belum terukur | Belum terukur |
| Rata-rata frame time | Belum terukur | Belum terukur |
| Fungsi teratas pada frame lambat | Belum terekam | Belum terekam |

Pada **iPhone 11 fisik**, build profile berhasil, tetapi [log instalasi](performance-findings.md#log-instalasi--17-desember-2026-wib) menunjukkan kuota aplikasi dengan profil developer gratis sudah penuh. USB bisa membantu menjaga koneksi, tetapi tidak mengatasi kuota. Pada **iOS Simulator**, [preflight sebelumnya](performance-findings.md#ios-simulator--performance-profile-dan-memory-debug) menetapkan bahwa Flutter 3.47.2 hanya menerima mode debug. Peluncuran DEBUG pada uji memori di bawah tidak menghasilkan rekaman Performance PROFILE. Percobaan **Web** awal tertahan karena [error SQLite](../screenshots/chrome-storage-error.png). Setelah dukungan SQLite Web ditambahkan dan [CRUD historis terverifikasi di folder asli](../README.md#verifikasi-ui-chrome-dari-folder-asli), pengukuran dilanjutkan di Chrome. Hasil Chrome tidak mengisi tabel native di atas.

## Baseline historis Flutter Web di Chrome — 17 Desember 2026 (WIB)

Tiga rekaman CDP dan satu rekaman panel di bagian ini mendasari pemilihan optimasi. Keempat trace disimpan terpisah dari enam trace panel pengukuran akhir.

- **Lingkungan:** folder Week 11 asli pada macOS arm64; Flutter 3.47.2, Chrome 159.0.8154.60, mode `profile`, renderer CanvasKit. Device Toolbar **Responsive, 390 × 844 CSS px**, DPR 2, touch aktif, skala tampilan toolbar 75%, tanpa throttling yang disetel. Origin `http://127.0.0.1:54237/`, satu tab aplikasi pada profil uji, `STUDY_ENABLE_CLOUD=false`.
- **Data:** 24 catatan sintetis dibuat lewat UI, dari `BL-W11-001` sampai `BL-W11-024`, dengan isi `Dataset sintetis baseline Week 11, catatan NNN.`. Mulai dengan daftar tanpa filter, catatan `BL-W11-024` di atas, dan `Belum tersinkron: 24`. Dataset dipertahankan untuk pengukuran berikutnya. Tidak ada reload di antara rekaman.
- **Skenario:** setelah satu warm-up, mulai pada daftar stabil, tunggu 350 ms, swipe sentuh cepat `y=790 → 355`, tunggu 550 ms setelah dilepas, buka detail `BL-W11-021`, verifikasi judul dan isi, tunggu 350 ms, lalu kembali. Lakukan dua swipe `y=335 → 790` untuk kembali ke atas dan tunggu sampai posisi awal stabil. Tarik `y=325 → 745`, lepas, lalu tunggu 700 ms dan cek daftar kembali stabil. Semua swipe di `x=185` dalam koordinat CSS. Swipe cepat dan dua swipe balik memakai 9 langkah berjarak 15 ms dan ditahan 150 ms sebelum lepas; dua swipe balik dipisahkan jeda 350 ms dan diikuti tunggu 850 ms. Tarikan refresh memakai 16 langkah berjarak 19 ms dan ditahan 140 ms. Driver yang digunakan tersimpan lokal di `.dart_tool/week11-verification/chrome-baseline.mjs`; samakan input, pemeriksaan aksesibilitas, marker, dan pengaturan perekaman saat membandingkan hasil.
- **Refresh:** audit ulang menemukan **dua** pemanggilan refresh lokal di ketiga trace: satu setelah swipe balik kedua, sebelum marker `refresh`, dan satu lagi setelah tarikan yang disengaja. Untuk tarikan yang disengaja, SharedWorker `sqflite_sw.js` mulai bekerja sekitar **157,6–167,1 ms** setelah marker `refresh-released`. Stack memuat callback, `rawQuery`, dan pengiriman pesan ke worker; sampel worker memuat SQLite WASM. Ini bukan sinkronisasi atau pengujian Asisten Belajar. Lihat [urutan waktu kedua refresh](#audit-atribusi-tiga-trace-cdp).

### Tiga rekaman sebanding sebelum optimasi

| Rekaman CDP | Interval skenario | `RunTask` main thread: waktu sibuk | Tugas ≥ 50 ms | `RunTask` terlama | Span Flutter Web `Frame`: jumlah / rata-rata / maksimum |
| --- | ---: | ---: | ---: | ---: | ---: |
| [01](chrome-baseline-01.json.gz) | 5.136,63 ms | 1.243,44 ms (24,21%) | 0 | 11,98 ms | 375 / 1,76 ms / 10,36 ms |
| [02](chrome-baseline-02.json.gz) | 5.138,64 ms | 1.237,48 ms (24,08%) | 0 | 11,98 ms | 374 / 1,75 ms / 10,33 ms |
| [03](chrome-baseline-03.json.gz) | 5.135,91 ms | 1.247,73 ms (24,29%) | 0 | 11,24 ms | 376 / 1,71 ms / 9,52 ms |

**Cara membaca:** jendela analisis dibatasi marker `W11-baseline:list` sampai `W11-baseline:end` pada `CrRendererMain`. Waktu sibuk adalah gabungan interval event `RunTask` yang dimulai dalam jendela, dipotong pada batas jendela supaya tugas bertumpuk tidak dihitung dua kali. Span `Frame` dihitung dari pasangan lengkap mulai/selesai di `blink.user_timing` pada thread yang sama. Durasi ini mengukur pekerjaan framework Flutter **Web**, bukan waktu hingga frame tampil, bukan FPS, dan bukan waktu UI/Raster Thread Flutter native. Nol tugas ≥ 50 ms tidak berarti tidak ada frame tersendat. Event `DroppedFrame` Chrome tidak dikonversi menjadi frame merah/kuning Flutter.

**Sampel fungsi:** pada trace 02, daun stack V8 yang paling sering muncul selama skenario di luar entri internal seperti `(idle)` dan `(program)` adalah `mark` (15.203 sampel), `measure` (7.479), `wasm-function[1987]` di `canvaskit.wasm` (577), dan `get$_domScrollPosition` di `main.dart.js` (257). Pada tugas terlama saat buka detail (11,98 ms), `mark` dan `measure` juga berada di atas (`72` dan `35` sampel), disusul `call$1` (`13`) di antara fungsi bernama. Jumlah sampel bukan durasi atau bukti bottleneck. Stack menunjukkan biaya instrumentasi User Timing Flutter ikut terbaca; nama JavaScript terkompilasi dan indeks WASM tidak cukup untuk menunjuk satu widget sebagai penyebab.

**Memori (counter historis saja):** `jsHeapSizeUsed` pada main renderer trace 02 tercatat **44,27 MB** pada sampel pertama, **49,50 MB** pada sampel tertinggi, dan **42,51 MB** pada sampel terakhir dalam jendela. Ini counter heap JavaScript, bukan snapshot, bukan Dart VM heap, dan bukan seluruh memori WASM, GPU, atau proses Chrome. Lihat [pengukuran Dart VM terpisah di iOS](#ios-memory-debug).

### Bukti visual di panel Chrome Performance

Impor trace CDP 02 ke panel menghasilkan `No frames found in trace data`: event `TracingStartedInBrowser` ada, tetapi tidak berisi daftar frame halaman. Marker, User Timing, dan sampel V8 tetap dapat dianalisis dari trace mentah. Untuk bukti visual, skenario yang sama dijalankan sekali lagi lewat tombol rekam panel, tanpa reload atau perubahan aplikasi. [Trace panel](chrome-baseline-panel.json.gz) menyimpan metadata frame utama pada origin aplikasi, kedelapan marker skenario, dan screenshot filmstrip. Tangkapan asli [before-profile.png](../screenshots/before-profile.png) menampilkan track **Frames**, **Timings**, **Interactions**, dan flame chart **Main**.

Rentang panel **5,36 s** mencakup waktu persiapan rekaman, sedangkan marker `list`–`end` pada trace panel mencakup **5.143,22 ms**. `RunTask` **196,03 ms** yang terlihat di awal selesai sebelum marker `list`; penyebabnya belum ditetapkan dan angka itu tidak masuk jendela skenario. Di dalam jendela panel, `RunTask` terlama **30,16 ms**. Pengaturan rekaman panel berbeda (termasuk filmstrip), jadi hasilnya dilaporkan terpisah dan tidak digabung dengan tiga trace CDP pada tabel.

### Audit atribusi tiga trace CDP

Untuk tiap rekaman, pilih span Flutter maksimum pada interval marker yang relevan dan cocokkan dengan `RunTask` yang memuatnya. Pasangkan `Profile`/`ProfileChunk` V8 berdasarkan PID dan ID profil; rekonstruksi waktu dari `startTime` dan `timeDeltas`, lalu ikuti parent stack. Posisi JavaScript (baris/kolom berbasis nol) dipetakan ke Dart dengan `main.dart.js.map` dari build lokal. JavaScript dan map cocok byte-for-byte dengan aset yang disajikan server baseline saat audit, dan posisi simbol yang diperiksa cocok dengan trace. Hash aset saat perekaman tidak dicatat secara independen. Sampel stack mengonfirmasi jalur yang terlihat, bukan durasi eksklusif, jumlah rebuild, atau bukti bahwa suatu fungsi tidak berjalan jika tak tersampel. Span bersarang tidak dijumlahkan sebagai durasi eksklusif; `mark`/`measure` juga menambah kerja instrumentasi.

| Pemeriksaan (durasi, ms) | 01 | 02 | 03 |
| --- | ---: | ---: | ---: |
| Buka detail: `RunTask` / `Frame` | 11,98 / 10,36 | 11,98 / 10,33 | 10,86 / 9,43 |
| Buka detail: `SEMANTICS` dalam `Frame` tersebut | 2,23 | 2,47 | 1,76 |
| Swipe cepat: `RunTask` / `LAYOUT` Flutter | 11,74 / 4,17 | 10,85 / 4,11 | 11,24 / 4,95 |
| Swipe cepat: `Layout` Blink dalam tugas yang sama | 0,17 | 0,14 | 0,13 |
| Fase gulir balik (refresh pertama): `RunTask` / `BUILD` | 9,70 / 4,41 | 10,56 / 4,69 | 10,33 / 4,87 |
| Setelah tarikan yang disengaja: `RunTask` / `BUILD` | 9,52 / 4,21 | 9,87 / 4,32 | 9,60 / 3,68 |

**Detail dan swipe cepat.** `detail`–`back` memuat jalur tap, GoRouter/Navigator, build/layout Flutter, semantics/fokus Web, dan kerja Blink yang dicatat terpisah. Cabang data `NoteDetailPage.build` muncul di trace 02. Di `scroll`–`detail`, stack masuk ke layout viewport/sliver, build anak ketika layout, dan paragraf CanvasKit. Tidak terlihat event `FunctionCall` di SharedWorker SQLite pada kedua interval itu. Ini bukan pengukuran buka detail dingin. Pada contoh swipe 01, `LAYOUT` mulai **+583,52 ms** dan Blink `Layout` baru mulai **+591,42 ms**, keduanya relatif ke marker `list`.

**Gulir balik dan refresh.** Marker `top` ditulis *sebelum* dua swipe balik. Semua nilai tabel berikut adalah posisi waktu relatif terhadap marker `list`, bukan durasi. Waktu callback adalah sampel V8 pertama yang memuat jalurnya, bukan batas eksekusi persis.

| Event (posisi waktu, ms) | 01 | 02 | 03 |
| --- | ---: | ---: | ---: |
| `touchend` swipe balik kedua | 3.049,17 | 3.059,42 | 3.057,53 |
| Sampel pertama callback refresh lokal | 3.215,72 | 3.224,96 | 3.223,38 |
| Awal `FunctionCall` pertama di `sqflite_sw.js` | 3.216,45 | 3.225,51 | 3.223,97 |
| Awal span `BUILD` terbesar di jendela `top`–`refresh` | 3.238,10 | 3.231,12 | 3.229,66 |
| Marker `refresh` sebelum tarikan yang disengaja | 3.902,94 | 3.914,25 | 3.912,84 |
| Sampel pertama callback refresh setelah tarikan yang disengaja | 4.599,01 | 4.591,37 | 4.590,62 |

Kedua refresh historis menjalankan callback `_NotesContent` (`notes_page.dart:215` pada build historis) dan mengirim `rawQuery` sebelum worker bekerja. Puncak `BUILD` terjadi dalam jendela refresh pertama, sesudah callback, sehingga tidak boleh dipakai sebagai ukuran scroll balik murni. Pada trace 02–03 panggilan singkat kedua di worker bertumpang tindih dengan span itu; pada trace 01 keduanya terjadi pada waktu berbeda. Kerja thread worker tidak dapat ditambahkan ke durasi main renderer. Ini menunjukkan urutan/cakupan pekerjaan, bukan bahwa SQL atau satu notifikasi tertentu memakai seluruh span `BUILD`. Lihat [temuan per fase dan pilihan kandidat](performance-findings.md#audit-atribusi-dan-kandidat-optimasi).

Median `BUILD` refresh pertama pada tiga trace CDP historis adalah **4,69 ms**, dengan selisih min–maks **0,46 ms** (**4,41 / 4,69 / 4,87 ms**). Variasi ini mendasari kriteria awal: satu penurunan kecil di dalam variasi baseline tidak cukup. Pembanding numerik akhir memakai hanya enam trace panel dengan pengaturan yang sama. Skenario diagnostik scroll tanpa refresh, buka detail dingin, dan pencacahan rebuild per widget tidak dijalankan.

## Pengukuran berpasangan di Chrome

### Perubahan dan verifikasi lokal

Pada BEFORE, `NotesPage.build` mengawasi kueri dan hasil daftar/pencarian sambil membangun AppBar dan kontrol. Pada AFTER, [`_NotesContent`](../lib/features/notes/presentation/pages/notes_page.dart#L158-L172) menjalankan kedua `ref.watch`; `NotesPage` tetap mengawasi status offline dan jumlah catatan belum tersinkron. Cakupan rebuild akibat perubahan hasil dipersempit tanpa mengganti provider, query repository, caching, atau gestur. Retry dan refresh tetap memakai provider aktif.

| Skenario | Hasil dan bukti |
| --- | --- |
| Analyzer dari folder asli, `flutter analyze --no-pub` | Exit `0`, tidak ada masalah. Log lokal `.dart_tool/week11-verification/optimization-01-analyze.log`. |
| Tes dari folder asli, `flutter test --no-pub --reporter expanded` | Exit `0`, **47 tes lulus**. Tes widget mencakup retry dan refresh dengan dan tanpa kueri, serta edit berhasil dan gagal dengan isian dipertahankan. Log lokal `.dart_tool/week11-verification/optimization-01-test.log`; [skenario tes widget](../test/notes_search_empty_state_test.dart). Bukan bukti persistensi browser atau hitungan SQL. |
| Build Flutter Web profile untuk masing-masing varian | Exit `0` untuk keduanya. Bukti lokal: `.dart_tool/week11-paired-01/build-before.log` dan `build-after.log`. |

### Persiapan dan kendala sebelum perekaman

- **Profil pengganti.** Setelah runner baseline dihentikan, direktori `.dart_tool/week11-verification/chrome-original-profile` beserta `Default/IndexedDB` tidak ditemukan. Penyebabnya tidak dipastikan; tidak ada perintah pembersihan IndexedDB. Kedua varian akhir memakai satu profil terisolasi baru di `.dart_tool/week11-paired-01/chrome-paired-profile`, satu tab, dan origin historis `http://127.0.0.1:54237/`. Angka historis tetap terpisah karena profil, peluncuran server, dan build berbeda.
- **Build pembanding.** BEFORE direkonstruksi dengan membalik enam edit `notes_page.dart`, bukan dengan checkout Git atau menggunakan biner historis. Pemeriksaan SHA-256 atas **51 berkas input per varian** menemukan tepat satu file berbeda: `lib/features/notes/presentation/pages/notes_page.dart`. AFTER identik dengan file kerja. Diff lokal: `.dart_tool/week11-paired-01/source-diff.patch`. Kedua varian dibangun dengan `flutter build web --profile --no-pub --source-maps --no-web-resources-cdn --dart-define=STUDY_ENABLE_CLOUD=false`; CanvasKit, SQLite WASM, dan worker sama antar-build. Respons server `before` dikonfirmasi dengan `X-Week11-Variant` dan SHA-256 JavaScript `ff2ae25e6e753dbcb946b88b18dcdb1499b1a2f17b370502135e0e1837e0109a`.
- **Koneksi panel.** Alat Chrome DevTools sempat mencari profil default dan gagal dengan `Could not find DevToolsActivePort` / HTTP `404`. Panel akhirnya terhubung dari endpoint debug terisolasi `127.0.0.1:54238`, yang mengembalikan HTTP 200 untuk `/json/version` dan `/json/list`. `Target.getDevToolsTarget` memverifikasi frontend Performance milik tab uji. Deteksi worker saja tidak dipakai sebagai bukti query berhasil.
- **Izin dan seed.** Peluncuran ulang, usulan skrip reload, seed, dan percobaan perekaman awal sempat diblokir oleh kontrol izin karena SQLite WASM (`simolus3/sqlite3.dart`, rilis `sqlite3-3.9.3`) dijalankan pada cakupan yang belum diizinkan. Tindakan yang diblokir tidak dilanjutkan sampai izin khusus diberikan. Percobaan seed setelah izin sempat gagal sebelum membuka form (`p.evaluate is not a function`); setelah driver uji diperbaiki, 24 catatan berhasil disimpan lewat UI. Driver memeriksa judul, isi, dan kenaikan hitungan belum tersinkron tiap simpan. Bukti: [tangkapan UI BEFORE](../screenshots/chrome-panel-paired-dataset-before.png) dan log lokal `.dart_tool/week11-paired-01/panel-paired.log`. Izin perekaman BEFORE dan pergantian build/perekaman AFTER diberikan terpisah. Tidak ada akses langsung atau manipulasi IndexedDB.

### Metode pengukuran berpasangan

Chrome **159.0.8154.60** di macOS arm64, Flutter **3.47.2** / Dart **3.13.2**, Flutter Web **profile / CanvasKit** lokal. Device Toolbar: Responsive **390 × 844 CSS px**, DPR 2, satu titik sentuh, skala viewport 1, pratinjau 75%, tanpa throttling yang disetel. Panel Chrome Performance: **Screenshots aktif, Memory nonaktif**. Rekaman dimulai dari daftar, bukan **Record and reload**. Sinkronisasi, Asisten Belajar, dan permintaan berbayar tidak dijalankan.

Kedua build memakai 24 catatan `BL-W11-001`–`BL-W11-024`, isi `Dataset sintetis baseline Week 11, catatan NNN.`, tanpa filter. `BL-W11-024` mulai di **y=316 CSS px**, dengan **Belum tersinkron: 24**. Satu warm-up membuka `BL-W11-021` per build. Driver lokal `.dart_tool/week11-paired-01/panel-scenario.mjs` menjalankan urutan yang sama untuk keenam rekaman, dengan gestur pada `x=185` CSS px:

1. Tandai `list` setelah daftar siap; tunggu 350 ms. Tandai `scroll` dan swipe `y=790 → 355` (9 langkah, 15 ms per langkah, tahan 150 ms sebelum lepas), lalu tunggu 550 ms.
2. Tandai `detail`, buka `BL-W11-021` dan periksa judul/isi. Tunggu 350 ms, tandai `back`, kembali ke daftar dan tunggu 250 ms setelah daftar terverifikasi.
3. Tandai `top` **sebelum** dua swipe `y=335 → 790` (masing-masing 9 langkah, 15 ms, tahan 150 ms), dengan jeda 350 ms di antaranya dan tunggu 850 ms sesudahnya. Cek posisi baris teratas. Swipe kedua memicu refresh lokal pertama pada semua rekaman.
4. Tandai `refresh`, tarik `y=325 → 745` (16 langkah, 19 ms, tahan 140 ms), lepas dan tandai `refresh-released`. Tunggu 700 ms dan cek kondisi daftar, lalu tandai `end`. Tarikan ini memicu refresh lokal kedua.

Jendela utama `list`–`end` mengecualikan persiapan panel. Untuk dua fase refresh gunakan `top`–`refresh` dan `refresh-released`–`end`. Per run, ambil puncak `BUILD` pada tiap fase dan `RunTask` yang memuatnya; bandingkan median serta rentang, bukan sekadar satu run. Cek juga `LAYOUT` swipe, `Frame` detail, rata-rata span `Frame`, dan tugas renderer terpanjang. Setiap run harus memuat kedelapan marker `W11-panel-pair`, detail yang benar, posisi awal/akhir yang sebanding, dan aktivitas worker pada kedua refresh. Ekspor dan impor kembali keenam trace panel secara terpisah dari trace historis. Periksa metadata trace sebelum membagikan karena dapat memuat detail lingkungan mesin.

### Tiga rekaman panel BEFORE — 17 Desember 2026 (WIB)

**3/3 rekaman BEFORE selesai.** Origin, tab/profil, viewport, dan `performance.timeOrigin` tetap sama selama warm-up dan tiga run, tanpa reload, ganti build, atau seed ulang. Tiap run memakai [metode berpasangan](#metode-pengukuran-berpasangan), bukan trace CDP historis.

**Validasi UI dan impor:** detail `BL-W11-021` menampilkan isi yang benar di setiap run. Setelah dua swipe balik, baris `BL-W11-024` kembali ke **y=316 CSS px**; setelah refresh terakhir **y≈316,69 / 316,74 / 316,78**. Ketiga `.json.gz` yang sudah disimpan dimuat kembali melalui **Load trace** di panel Performance. Masing-masing memuat delapan marker `W11-panel-pair` berurutan dan metadata frame browser. Jumlah event setelah impor: **128.860 / 128.998 / 127.739**.

| Trace panel | Jendela `list`–`end` | `Frame` Flutter: jumlah / rata-rata / maksimum | `RunTask` terpanjang | `RunTask` ≥ 50 ms |
| --- | ---: | ---: | ---: | ---: |
| [BEFORE 01](chrome-panel-paired-before-01.json.gz) | 5.117,02 ms | 349 / 1,85 ms / 15,29 ms | 25,10 ms | 0 |
| [BEFORE 02](chrome-panel-paired-before-02.json.gz) | 5.108,99 ms | 349 / 1,98 ms / 15,39 ms | 25,44 ms | 0 |
| [BEFORE 03](chrome-panel-paired-before-03.json.gz) | 5.118,12 ms | 347 / 1,93 ms / 25,48 ms | 35,51 ms | 0 |

| Maksimum per fase (ms) | 01 | 02 | 03 |
| --- | ---: | ---: | ---: |
| `Frame` saat buka detail | 9,69 | 10,16 | 11,39 |
| `LAYOUT` Flutter saat swipe cepat | 6,95 | 6,59 | 16,67 |
| `BUILD` refresh setelah swipe balik kedua | 3,90 | 3,97 | 4,09 |
| `RunTask` yang memuat `BUILD` tersebut | 8,34 | 9,40 | 10,81 |
| `BUILD` refresh setelah tarikan yang disengaja | 4,42 | 4,61 | 3,98 |
| `RunTask` yang memuat `BUILD` tersebut | 9,64 | 9,36 | 8,46 |

**Kedua refresh lengkap.** Pada tiap trace, setelah `touchend` swipe balik kedua tetapi sebelum marker `refresh`, stack V8 memuat `onRefresh`, jalur refresh Riverpod, dan `rawQuery`. `FunctionCall` pertama di `sqflite_sw.js` muncul **164,7–173,8 ms** setelah `touchend` itu. Jalur yang sama muncul lagi setelah marker `refresh-released`, dengan aktivitas worker pertama sekitar **168,0–168,9 ms** kemudian. Setiap fase memuat **dua event `FunctionCall` worker per rekaman**, bukan dua query SQL. Jumlah eksekusi SQL belum dapat dihitung langsung dari bukti ini.

**Metode dan batasan:** ambil `RunTask` ber­durasi lengkap pada `CrRendererMain` yang mulai di antara `list` dan `end`. Trace 03 memuat satu awal tugas tidak lengkap setelah `end`, di luar jendela. Pasangkan `b/e` span Flutter `blink.user_timing` berdasarkan nama dan `id2.local`, dan hitung hanya span yang lengkap di dalam interval yang dilaporkan. Profil V8 dipasangkan berdasarkan PID dan ID profil; sampel mengonfirmasi jalur yang terlihat, bukan jumlah panggilan. Median puncak `BUILD` adalah **3,97 ms** (rentang min–maks **3,90–4,09 ms**) pada refresh pertama dan **4,42 ms** (**3,98–4,61 ms**) pada refresh terakhir. Acuan ini tidak digabung dengan CDP atau screenshot panel historis. Span `Frame` bukan durasi sampai tampil, FPS, atau waktu UI/Raster Thread Flutter native. Lihat [hasil gabungan enam trace](#perbandingan-panel-before-dan-after).

![Chrome DevTools Performance menampilkan Frames, Timings, Interactions, dan Main dari rekaman BEFORE 03](../screenshots/chrome-panel-paired-before-03.png)

*Tangkapan panel asli dari BEFORE 03. Ringkasan panel mencakup seluruh rekaman (5,32 s); tabel di atas hanya mencakup `list`–`end` (5,118 s).*

### Tiga rekaman panel AFTER — 17 Desember 2026 (WIB)

Server pada origin `http://127.0.0.1:54237/` beralih ke build `after`; hash JavaScript dari server cocok dengan build `after` (`71bcfc460f5116e732cb8cc5c6ccfbed3298e47bc4c5da868965506d546ab40d`), dan hash SQLite WASM tetap sama. **Satu reload** di tab dan profil terisolasi yang sama terkonfirmasi sebagai navigasi `reload`; `main.dart.js` ditransfer dengan HTTP 200. Daftar sesudah reload menampilkan `BL-W11-024` di atas dan **Belum tersinkron: 24**, tanpa seed ulang. Tidak ada reload di antara rekaman `after` atau saat membukanya ulang.

#### Regresi UI AFTER

Regresi dijalankan terpisah sebelum warm-up. Selain tangkapan UI yang ditautkan, hasil tiap langkah tercatat di log lokal `.dart_tool/week11-paired-01/after-ui-regression.log`.

| Skenario | Hasil dan bukti |
| --- | --- |
| Daftar setelah satu reload | **Lulus:** `BL-W11-024` di atas pada **y=316 CSS px** dan **Belum tersinkron: 24**. [Tangkapan daftar](../screenshots/chrome-ui-paired-after-01-list-after-reload.png); log `persisted-list`. Ini membaca data yang sudah ada, bukan menguji persistensi mutasi baru AFTER. |
| Buka dan batalkan form tambah | **Lulus:** dialog terbuka dan ditutup tanpa simpan. Log `create-form-cancel`. |
| Cari `bl-w11-024` | **Lulus:** catatan yang sesuai tampil dan fokus tetap di kolom. [Tangkapan hasil](../screenshots/chrome-ui-paired-after-02-search-match.png); log `positive-search-focus`. |
| Cari `TIDAK-COCOK-W11-AFTER` | **Lulus:** keadaan hasil kosong tampil dan fokus tetap di kolom. [Tangkapan hasil kosong](../screenshots/chrome-ui-paired-after-03-search-no-match.png); log `negative-search-focus`. |
| Kosongkan kueri | **Lulus:** daftar tanpa filter kembali dan kolom tetap fokus selama input. Log `clear-search-focus`. |
| Buka detail `BL-W11-024` | **Lulus:** judul dan isi awal benar. Log `detail-current-content`. |
| Buka dan batalkan form edit | **Lulus:** judul dan isi lama terisi; pembatalan menutup dialog, isi detail tetap benar. [Tangkapan form](../screenshots/chrome-ui-paired-after-04-edit-prefilled.png); log `edit-form-prefilled-cancel`. |
| Kembali ke daftar | **Lulus:** tanpa filter, **y=316 CSS px**, 24 catatan belum tersinkron, dan kolom pencarian tidak fokus. Log `list-restored`. |
| Simpan tambah/edit, hapus, persistensi mutasi baru, serta simulasi error/retry lewat Chrome | **Tidak dilakukan pada regresi tanpa mutasi ini.** [CRUD historis sebelum optimasi](../README.md#verifikasi-ui-chrome-dari-folder-asli), [tindak lanjut CRUD AFTER](#crud-after-pada-satu-catatan-sintetis), dan tes widget adalah bukti terpisah. |

#### Perekaman dan hasil AFTER

**Perekaman:** Chrome/Flutter/CanvasKit, viewport, input, dan pengaturan panel sama dengan `before`. Setelah satu warm-up dengan `BL-W11-021`, driver yang sama merekam tiga run tanpa filter, termasuk dua swipe balik dan tarikan yang disengaja. Detail `BL-W11-021` tampil dengan judul dan isi yang benar di tiap run. Baris teratas kembali ke **y=316 CSS px** setelah dua swipe, lalu **y≈316,74 / 316,69 / 316,69** setelah tarikan terakhir. Ketiga trace `after` dibuka ulang di panel Performance; masing-masing memuat kedelapan marker berurutan, metadata frame dengan origin yang benar, dan filmstrip. Jumlah event setelah impor: **134.210 / 134.082 / 132.550**. Ketiga trace `before` masih cocok dengan hash sebelumnya.

| Trace panel | Jendela `list`–`end` | `Frame` Flutter: jumlah / rata-rata / maksimum | `RunTask` terpanjang | `RunTask` ≥ 50 ms |
| --- | ---: | ---: | ---: | ---: |
| [AFTER 01](chrome-panel-paired-after-01.json.gz) | 5.109,17 ms | 371 / 1,74 ms / 15,50 ms | 26,42 ms | 0 |
| [AFTER 02](chrome-panel-paired-after-02.json.gz) | 5.113,77 ms | 372 / 1,69 ms / 17,29 ms | 27,41 ms | 0 |
| [AFTER 03](chrome-panel-paired-after-03.json.gz) | 5.134,54 ms | 373 / 1,82 ms / 15,17 ms | 24,53 ms | 0 |

| Maksimum per fase (ms) | 01 | 02 | 03 |
| --- | ---: | ---: | ---: |
| `Frame` saat buka detail | 11,20 | 9,95 | 9,72 |
| `LAYOUT` Flutter saat swipe cepat | 7,06 | 8,38 | 7,50 |
| `BUILD` refresh setelah swipe balik kedua | 2,71 | 3,37 | 2,95 |
| `RunTask` yang memuat `BUILD` tersebut | 6,73 | 7,50 | 7,57 |
| `BUILD` refresh setelah tarikan yang disengaja | 3,04 | 2,90 | 2,57 |
| `RunTask` yang memuat `BUILD` tersebut | 7,45 | 7,02 | 6,80 |

**Kedua refresh tetap terjadi.** Sampel V8 di kedua jendela kembali menunjukkan `onRefresh$0`, jalur Riverpod `refresh$1$1`, dan `rawQuery$2`. `FunctionCall` pertama worker muncul **164,9–177,0 ms** setelah `touchend` swipe balik kedua dan **158,5–168,4 ms** setelah marker `refresh-released`. Setiap fase tetap memuat dua event `FunctionCall` worker per run. Bukti ini mengonfirmasi jalur refresh lokal yang sama, bukan hitungan pasti pernyataan SQL.

![Chrome DevTools Performance menampilkan Frames, Timings, Interactions, dan Main dari rekaman AFTER 03](../screenshots/after-profile.png)

*Tangkapan panel asli AFTER 03 ([berkas ekspor gambar](../screenshots/chrome-panel-paired-after-03.png)). Ringkasan panel mencakup seluruh rekaman (5,32 s); tabel hanya mencakup `list`–`end` (5,135 s). Bukti daftar yang benar-benar tampil ada di tangkapan UI terpisah.*

### Perbandingan panel BEFORE dan AFTER

Gunakan hanya enam trace panel pembanding, dengan metode dan jendela marker yang sama di kedua build. Nilai tabel adalah median statistik per run, dengan rentang min–maks dalam kurung (ms). Persentase dihitung dari angka sebelum pembulatan.

| Metrik | BEFORE | AFTER | Perubahan median |
| --- | ---: | ---: | ---: |
| Puncak `BUILD` pada refresh pertama | 3,974 (3,898–4,089) | 2,948 (2,706–3,368) | −25,8% |
| Puncak `BUILD` pada refresh yang disengaja | 4,419 (3,976–4,608) | 2,899 (2,571–3,040) | −34,4% |
| `RunTask` yang memuat puncak `BUILD` refresh pertama | 9,403 (8,340–10,808) | 7,504 (6,733–7,569) | −20,2% |
| `RunTask` yang memuat puncak `BUILD` refresh yang disengaja | 9,359 (8,462–9,641) | 7,015 (6,795–7,448) | −25,0% |
| Rata-rata span `Frame` per run | 1,935 (1,847–1,983) | 1,740 (1,693–1,815) | −10,1% |
| `RunTask` terpanjang per run | 25,441 (25,099–35,507) | 26,417 (24,526–27,409) | +3,8% |
| Puncak `Frame` saat buka detail | 10,164 (9,694–11,389) | 9,946 (9,717–11,197) | −2,1% |
| Puncak `LAYOUT` saat swipe cepat | 6,950 (6,589–16,669) | 7,498 (7,062–8,377) | +7,9% |

**Kesimpulan:** di kedua fase refresh, seluruh puncak `BUILD` `after` lebih rendah daripada seluruh puncak `before`, dan tugas renderer yang memuatnya ikut lebih pendek. Ini mendukung manfaat terukur pada fase yang menjadi sasaran pemindahan `watch`, bukan peningkatan menyeluruh. Rentang puncak detail, `LAYOUT` swipe, dan tugas terpanjang saling bertumpang tindih; median tugas terpanjang dan `LAYOUT` swipe justru naik. Tidak ada tugas ≥50 ms di jendela skenario pada keenam run. Pengukuran memakai tiga run per build, urutan tetap `before` lalu `after`, serta regresi UI sebelum warm-up `after`. Tidak ada pencacah rebuild per widget, bukti bahwa seluruh pengurangan berasal dari `NotesPage`, atau kesimpulan tentang FPS, frame presentasi, UI/Raster Thread native, atau memori.

## CRUD AFTER pada satu catatan sintetis

Uji 17 Desember 2026 (WIB), setelah perekaman, memakai tab dan profil Chrome uji yang sama di `http://127.0.0.1:54237/`. Endpoint `/__which` mengembalikan `after`; build Flutter Web profile menggunakan CanvasKit lokal, `STUDY_ENABLE_CLOUD=false`, dan backend `sqflite_common_ffi_web` 1.3.2 dengan SQLite WASM `sqlite3-3.9.3`. Chrome 159.0.8154.60 di macOS arm64, Responsive **390 × 844 CSS px**, DPR 2, input sentuh, pratinjau 75%, tanpa throttling yang disetel. Ini bukan pengukuran ulang. [CRUD historis yang lulus sebelum optimasi](../README.md#verifikasi-ui-chrome-dari-folder-asli) dan [regresi AFTER tanpa mutasi](#regresi-ui-after) tetap dilaporkan terpisah.

| Langkah | Hasil aktual dan bukti |
| --- | --- |
| Daftar awal | Pencarian kosong, `BL-W11-024` teratas, **Belum tersinkron: 24**. [Tangkapan daftar awal](../screenshots/chrome-ui-paired-after-crud-00-daftar-awal-prapengujian.png). |
| Tambah dan simpan | **Tidak lulus untuk judul dan isi.** `CRUD-W11-AFTER-20261217-01` muncul dan penghitung naik ke 25, tetapi daftar menampilkan **Tidak ada isi catatan** alih-alih `Catatan sintetis CRUD AFTER: isi awal.`. [Tangkapan hasil simpan](../screenshots/chrome-ui-paired-after-crud-diagnostik-1797515659310.png). |
| Baca detail dan nilai awal form edit | Detail menampilkan judul yang benar dan isi kosong. Form edit menampilkan judul awal yang sama dan kolom isi kosong. [Detail](../screenshots/chrome-ui-paired-after-crud-diagnostik-1797515714603.png) · [Form awal](../screenshots/chrome-ui-paired-after-crud-01-form-edit-awal.png). |
| Verifikasi draf revisi sebelum simpan | **Lulus untuk isian form.** Judul `CRUD-W11-AFTER-20261217-01-REVISI` bertahan saat fokus pindah ke isi. Setelah mengisi `Catatan sintetis CRUD AFTER: isi hasil edit.` dan menekan Tab, fokus pindah ke **Batal**; pohon aksesibilitas mengonfirmasi kedua nilai lengkap, tanpa fokus pada kedua kolom. [Tangkapan setelah blur](../screenshots/chrome-ui-paired-after-crud-02-form-edit-setelah-blur.png) menampilkan isi dan bagian akhir judul karena kolom judul tergulir secara horizontal. |
| Simpan edit, cek detail dan daftar | **Lulus.** Setelah otorisasi SQLite WASM, **Simpan** ditekan tepat sekali. `CRUD-W11-AFTER-20261217-01-REVISI` dan `Catatan sintetis CRUD AFTER: isi hasil edit.` tampil pada [detail](../screenshots/chrome-ui-paired-after-crud-03-detail-hasil-edit.png) dan [daftar](../screenshots/chrome-ui-paired-after-crud-04-daftar-hasil-edit.png). Penghitung tetap 25. |
| Reload pertama setelah edit | **Lulus.** Di tab yang sama, judul dan isi revisi masih tampil pada [daftar](../screenshots/chrome-ui-paired-after-crud-05-daftar-setelah-reload-pertama.png) dan [detail](../screenshots/chrome-ui-paired-after-crud-06-detail-setelah-reload-pertama.png); penghitung tetap 25. |
| Hapus catatan sintetis | **Lulus.** Tombol **Hapus catatan** diverifikasi sebagai anak dari satu baris dengan judul dan isi revisi yang cocok persis, lalu ditekan sekali. Baris sintetis hilang, `BL-W11-024` kembali teratas, dan penghitung kembali ke 24. [Tangkapan setelah hapus](../screenshots/chrome-ui-paired-after-crud-07-daftar-setelah-hapus.png). |
| Reload kedua setelah hapus | **Lulus.** Catatan uji tidak muncul kembali dan penghitung tetap 24 ([daftar setelah reload](../screenshots/chrome-ui-paired-after-crud-08-daftar-setelah-reload-kedua.png)). Saat daftar digulir, pohon aksesibilitas mengonfirmasi seluruh 24 baris `BL-W11-001`–`BL-W11-024` dengan judul dan teks isi yang diharapkan. [Tangkapan saat pemeriksaan bagian bawah daftar](../screenshots/chrome-ui-paired-after-crud-09-akhir-daftar-profiling.png). |
| Error baca SQLite dan **Coba lagi** tanpa reload | **Belum diuji.** Tidak ada injeksi gangguan. Mekanisme gangguan sementara yang aman dan dapat dipulihkan belum terbukti; error historis dan tes widget bukan bukti pemulihan di build AFTER. |

**Diagnosis dan batas bukti:** timeout pemeriksaan tambah (`saved row and count 25`) terjadi karena nilai isi yang diharapkan tidak muncul, bukan karena penghitung gagal naik. Pemeriksaan awal detail sempat berhenti pada assertion format URL: tab tetap di `/` meski UI sudah menampilkan detail. Shortcut seleksi judul pada form edit juga sempat tidak menyeleksi teks; upaya tersebut tidak mengubah isian atau menekan **Simpan** ([tangkapan diagnostik](../screenshots/chrome-ui-paired-after-crud-edit-diagnostik-1797516076845.png)). Diagnosis berikutnya memeriksa UI, memindahkan kursor dengan tombol panah, dan menambahkan akhiran judul tanpa mengulang simpan. Tidak diketahui mengapa isi pada operasi tambah awal kosong: bukti nilai UI yang bertahan setelah kehilangan fokus hanya tersedia pada form edit, bukan pada form tambah saat simpan. Tidak ada dasar untuk menyimpulkan optimasi Riverpod atau SQLite sebagai penyebab.

**Kendala otomasi:** sebelum otorisasi langsung diberikan, kontrol izin memblokir perintah penyimpanan tanpa menekan **Simpan**. Setelah penyimpanan yang diotorisasi, pemeriksaan awal tombol **Back** berhenti sebelum mengetuknya; pemeriksaan ulang dari detail menemukan tombol dan membuka daftar tanpa mengulang simpan ([tangkapan diagnostik detail](../screenshots/chrome-ui-paired-after-crud-diagnostik-1797516335676.png)). Setelah reload pertama, [tangkapan diagnostik](../screenshots/chrome-ui-paired-after-crud-diagnostik-1797516402268.png) sudah memperlihatkan baris revisi, tetapi pemeriksaan aksesibilitas sempat *timeout* karena Flutter belum menyediakan pohon semantics. Mengaktifkan kontrol **Enable accessibility** memulihkan pemeriksaan, tanpa reload tambahan. Kontrol ini juga diaktifkan setelah reload kedua.

**Dua reload terverifikasi:** navigasi tercatat sebagai `reload` di tab dan origin yang sama dengan `performance.timeOrigin` berubah dari `1797462367688.6` → `1797516387472.7` → `1797516510630.4`. Pemeriksaan UI dilakukan pada viewport 390 × 844 CSS px. Reload historis atau prapengujian tidak dihitung.

**Keadaan terakhir:** 24 catatan profiling dengan judul dan teks isi yang diharapkan terverifikasi melalui daftar, semuanya tercermin pada penghitung **Belum tersinkron: 24**. Catatan uji tidak kembali setelah reload kedua. Tidak ada catatan uji kedua, perubahan pada catatan profiling, atau akses langsung ke IndexedDB. Keberhasilan edit dan hapus tidak mengubah status tambah awal yang tidak lulus. Log lokal: `.dart_tool/week11-verification/chrome-ui-paired-after-crud-preflight.log` dan `.dart_tool/week11-verification/chrome-ui-paired-after-crud.log`.

## iOS Memory DEBUG

### Pengukuran 23 Desember 2026 (WIB)

**Lingkungan:** Offline Notes Week 11, iPhone 17 Pro Simulator, iOS 26.5, Flutter 3.47.2, mode **DEBUG**. Setelah Simulator dinyalakan kembali, aplikasi memakai build DEBUG yang sudah terpasang. [Flutter DevTools Memory](../screenshots/ios-memory-debug-20261223/connected.png) terhubung ke sesi baru. Kedua pengambilan mencatat PID `4101` dan isolate `main #1` yang sama (`isolates/4317162196514591`). `main-1` dan `main-2` adalah nama snapshot, bukan dua isolate.

1. Dari [daftar kosong](../screenshots/ios-memory-debug-20261223/initial.png), isi [form Tambah Catatan](../screenshots/ios-memory-debug-20261223/typed.png) lewat keyboard dengan judul `W11-MEMORY-TEST-001` dan isi `Catatan sintetis untuk pengujian Memory profiling Week 11.`. Tekan **Simpan** satu kali. Cocokkan [daftar setelah simpan](../screenshots/ios-memory-debug-20261223/saved.png) dan [detail](../screenshots/ios-memory-debug-20261223/verified-detail.png). Kunjungan verifikasi ini tidak termasuk lima siklus.
2. Kembali ke [daftar dengan satu catatan](../screenshots/ios-memory-debug-20261223/baseline-list.png), tunggu stabil, lalu ambil **main-1** di **Memory → Diff Snapshots**.
3. Buka detail catatan yang sama dan kembali ke daftar **tepat lima kali**. Setelah daftar stabil lagi, ambil **main-2** dan pilih `main-1` pada **Diff with**.

| Siklus | Detail | Kembali ke daftar |
| ---: | --- | --- |
| 1 | [Detail 1](../screenshots/ios-memory-debug-20261223/cycle-1-detail.png) | [Daftar 1](../screenshots/ios-memory-debug-20261223/cycle-1-list.png) |
| 2 | [Detail 2](../screenshots/ios-memory-debug-20261223/cycle-2-detail.png) | [Daftar 2](../screenshots/ios-memory-debug-20261223/cycle-2-list.png) |
| 3 | [Detail 3](../screenshots/ios-memory-debug-20261223/cycle-3-detail.png) | [Daftar 3](../screenshots/ios-memory-debug-20261223/cycle-3-list.png) |
| 4 | [Detail 4](../screenshots/ios-memory-debug-20261223/cycle-4-detail.png) | [Daftar 4](../screenshots/ios-memory-debug-20261223/cycle-4-list.png) |
| 5 | [Detail 5](../screenshots/ios-memory-debug-20261223/cycle-5-detail.png) | [Daftar 5](../screenshots/ios-memory-debug-20261223/cycle-5-list.png) |

### Heap dan objek yang tertahan

Dart Heap dan Reachable dibaca dari panel masing-masing snapshot. Jumlah instance dan ukuran retained per kelas berasal dari [ringkasan ekspor CSV](../screenshots/ios-memory-debug-20261223/instances.csv). Angka Reachable bukan jumlah ukuran retained dari kelas-kelas di bawah.

| Metrik | [main-1](../screenshots/ios-memory-debug-20261223/snapshot-1.png) | [main-2](../screenshots/ios-memory-debug-20261223/snapshot-2.png) | Perubahan |
| --- | ---: | ---: | ---: |
| Dart Heap | 150,1 MB | 158,3 MB | +8,2 MB |
| Reachable | 147,8 MB | 148,4 MB | +0,6 MB |
| Instance, jumlah seluruh baris CSV snapshot | 783.062 | 790.399 | +7.337 |
| Instance, `package:week5_offline_notes/` | 20 | 21 | +1 |
| `NoteDetailPage` (instance / retained) | 1 / 32 B | 2 / 64 B | +1 / +32 B |
| `NotesPage` (instance / retained) | 1 / 32 B | 1 / 32 B | 0 / 0 B |
| `Note` domain (instance / retained) | 1 / 176 B | 1 / 176 B | 0 / 0 B |
| `Note` local (instance / retained) | 1 / 304 B | 1 / 304 B | 0 / 0 B |
| `Matrix4` dari `vector_math` (instance / retained) | 99 / 17.424 B | 159 / 27.984 B | +60 / +10.560 B |

[Diff Snapshots](../screenshots/ios-memory-debug-20261223/diff.png) menunjukkan perubahan antar-snapshot, bukan seluruh alokasi selama lima siklus. Pada [detail retensi `NoteDetailPage`](../screenshots/ios-memory-debug-20261223/diff-detail.png), DevTools mencatat **New 2, Released 1, Persisted 0, Delta +1**, dan **retained size delta +32 B**. Instance awal dilepas; kedua instance akhir terhitung baru. Jalur retensi yang ditampilkan melewati `Closure Context`. Jalur ini tidak menunjukkan berapa lama objek akan bertahan setelah snapshot kedua.

### Rekonsiliasi instance

Dua perhitungan pada baris `Sum of CSV rows` di [instances.csv](../screenshots/ios-memory-debug-20261223/instances.csv) memiliki cakupan berbeda:

- **Selisih dua snapshot:** jumlah kolom `Instances` pada 14.343 baris `main-2` dikurangi jumlah pada 14.336 baris `main-1` = **790.399 − 783.062 = +7.337**.
- **Jumlah delta ekspor Diff:** penjumlahan kolom `Instances` pada 1.652 baris ekspor `main-2 minus main-1` menghasilkan **+4.569**. Ini bukan pengurangan dua total di atas.

Untuk menelusuri selisih **2.768**, jumlahkan `Instances` per pasangan (`Library`, `Class`) pada masing-masing dari tiga CSV asli, lalu bandingkan delta snapshot dengan delta ekspor Diff. Tepat 13 pasangan berubah di snapshot tetapi tidak memiliki baris di Diff. Berikut seluruh kontribusinya:

| `Library` | Kelas dan kenaikan instance dari dua snapshot | Subtotal |
| --- | --- | ---: |
| `dart:core` | `_Smi` +928, `_List` +641, `_GrowableList` +527, `_OneByteString` +31, `_Double` +18, `_TwoByteString` +2 | +2.147 |
| `dart:_compact_hash` | `_Map` +429, `_Set` +16 | +445 |
| Kolom `Library` kosong | `Instructions` +47, `CodeSourceMap` +47, `ObjectPool` +28, `CompressedStackMaps` +27, `PcDescriptors` +27 | +176 |

**4.569 + 2.147 + 445 + 176 = 7.337.** Untuk package aplikasi, kedua cara menghasilkan **+1**, seluruhnya dari `NoteDetailPage`. Ekspor asli lokal digunakan untuk pemeriksaan per kelas; CSV di folder bukti hanya berisi ringkasan, bukan seluruh baris ketiga ekspor. Data menunjukkan kelas mana yang tidak tercantum, tetapi tidak menjelaskan aturan internal DevTools yang menyebabkannya.

**Batas interpretasi:** satu rangkaian lima siklus dalam mode DEBUG pada Simulator hanya memberi dua titik pengamatan, bukan tren jangka panjang atau perbandingan dua build. Dart Heap naik 8,2 MB, tetapi bagian yang dilaporkan sebagai Reachable hanya naik 0,6 MB. Kenaikan heap tidak membuktikan kebocoran memori, dan `Persisted 0` pada satu kelas tidak menyingkirkan kemungkinan kebocoran. Angka ini tidak mewakili iPhone fisik dalam mode PROFILE dan bukan bukti optimasi tambahan.

### Percobaan awal 17 Desember 2026 (WIB) — historis

- **Lingkungan:** iPhone 17 Pro Simulator, iOS 26.5, Xcode 26.6, Flutter 3.47.2, Dart 3.13.2, dan Flutter DevTools 2.60.0 pada macOS arm64. Aplikasi dijalankan dari folder Week 11 dengan `flutter run -d <id-simulator> --debug --no-pub --dart-define=STUDY_ENABLE_CLOUD=false`; log peluncuran mengonfirmasi Impeller (Metal). Build Xcode selesai dalam **30,1 detik**; ini waktu build, bukan metrik runtime.
- **Hasil peluncuran:** Simulator berstatus `Booted`, aplikasi tampil dengan **Belum tersinkron: 0** dan **Belum ada catatan**, dan Flutter melaporkan Dart VM Service lokal. Endpoint Flutter DevTools di loopback merespons **HTTP 200** dan menyajikan halaman DevTools; itu belum membuktikan UI DevTools terhubung ke VM atau bahwa snapshot tersedia.
- **Penghambat:** pembukaan tab Memory otomatis tidak dijalankan karena kontrol izin memblokir penggunaan URL sesi yang memuat token VM Service di Chrome lokal. Selain itu, daftar kosong sehingga tidak ada detail catatan yang dapat dibuka. Tidak ada catatan yang dibuat atau diimpor karena perubahan data tidak diizinkan. Kedua penghambat ini terpisah dari masalah dukungan mode profile.
- **Hasil percobaan 17 Desember:** 0 siklus dan 0 snapshot. Sesi ini tidak menyumbang data untuk [pengukuran 23 Desember](#pengukuran-23-desember-2026-wib). Log peluncuran lokal: `.dart_tool/week11-verification/ios-simulator-memory-debug.log`; URL sesi tidak disalin ke laporan.

![Offline Notes di iPhone 17 Pro Simulator dalam mode debug menampilkan daftar kosong](../screenshots/ios-simulator-debug-daftar-kosong.png)

*Tangkapan Simulator setelah peluncuran debug. Ini bukti keadaan daftar awal, bukan tangkapan Flutter DevTools Memory.*

**Terpisah dari Web:** opsi **Memory** nonaktif pada keenam rekaman pembanding Chrome. Counter `jsHeapSizeUsed` dari trace historis bukan heap snapshot Dart VM dan tidak menggantikan pengukuran iOS.

## Evaluasi persyaratan codelab

| Persyaratan | Status berdasarkan bukti | Yang belum terpenuhi |
| --- | --- | --- |
| Baseline profiling | **Web terukur:** [3 rekaman BEFORE](#tiga-rekaman-panel-before--17-desember-2026-wib) sebanding; trace historis dilaporkan terpisah. | **iOS Performance PROFILE:** Simulator tidak mendukung mode tersebut; iPhone fisik tertahan di instalasi. Tidak ada baseline native. |
| Minimal tiga temuan masalah | **Belum terpenuhi:** [tiga pola berulang](performance-findings.md#temuan-awal--flutter-web-di-chrome-historis) teramati pada pembukaan detail hangat, layout saat swipe dan build saat refresh. | Tiga pola ini bukan tiga bottleneck atau masalah yang terkonfirmasi. Bukti paling kuat mendukung pengukuran cakupan build pada refresh. |
| Minimal tiga teknik optimasi yang relevan | **Belum terpenuhi:** pemisahan langganan Riverpod pada konten daftar adalah satu teknik yang didukung hasil pengukuran. | [Isolasi rebuild detail dan penyederhanaan struktur baris](performance-findings.md#audit-atribusi-dan-kandidat-optimasi) masih hipotesis; perlu mengukur buka dingin/hangat dan mengatribusikan biaya layout per widget terlebih dahulu. |
| Implementasi optimasi | **Satu diterapkan:** `ref.watch` kueri dan hasil provider aktif dipindah ke `_NotesContent`. | Tidak ada optimasi kedua atau ketiga yang disetujui atau diterapkan. |
| Profiling AFTER | **Web terukur:** [3 rekaman AFTER](#tiga-rekaman-panel-after--17-desember-2026-wib) direkam dan dapat dibuka kembali. | **iOS Performance PROFILE:** tidak ada rekaman AFTER native. |
| Perbandingan BEFORE–AFTER | **Web terukur:** median puncak `BUILD` turun **25,8%** dan **34,4%** pada dua fase refresh; median `RunTask` terpanjang naik **3,8%**. [Hasil lengkap](#perbandingan-panel-before-dan-after). | Tidak ada perbandingan iOS Performance PROFILE atau bukti FPS dan kelancaran scroll membaik. |
| Memory profiling | **[iOS Memory DEBUG selesai](#ios-memory-debug):** dua snapshot, lima siklus dalam satu isolate. | Satu rangkaian DEBUG tidak cukup untuk menilai tren retensi atau memastikan ada atau tidaknya kebocoran. |
| `flutter analyze` | **Lulus** pada kode optimasi: tidak ada masalah. | Tidak dijalankan ulang pada tindak lanjut Simulator ini. |
| `flutter test` | **47 tes lulus** pada kode optimasi; 45 adalah checkpoint historis. | Tidak dijalankan ulang pada tindak lanjut Simulator ini. Tes widget bukan bukti retry SQLite di browser AFTER. |
| Dokumentasi dan refleksi | **Terdokumentasi:** metode, trace, hasil Web, diagnosis native, dua snapshot Memory DEBUG dan batas interpretasinya. | Metrik iOS Performance PROFILE belum tersedia. Hasil [tambah AFTER dengan isi kosong](#crud-after-pada-satu-catatan-sintetis) tetap tidak lulus; keberhasilan edit dan hapus tidak mengubahnya. |

**Refleksi:** membandingkan dua build dengan satu perubahan menunjukkan manfaat pada fase refresh tanpa mencampur beberapa optimasi. Pengurangan `BUILD` tidak serta-merta memperbaiki tugas renderer terpanjang. Dua snapshot iOS menjawab pertanyaan berbeda: objek apa yang masih terlihat setelah navigasi. **Praktikum resmi belum lengkap:** iOS Performance PROFILE belum terukur, baru satu optimasi Web yang terukur, dan target tiga masalah serta tiga optimasi belum terpenuhi.
