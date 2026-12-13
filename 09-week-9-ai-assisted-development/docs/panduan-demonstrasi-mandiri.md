# Panduan Demonstrasi Mandiri — Pencarian Offline Notes

Ini **bahan latihan Week 9**, bukan bukti bahwa demonstrasi mandiri sudah dilakukan. Gunakan panduan untuk berlatih, lalu coba jelaskan dengan kata-kata sendiri tanpa membaca jawaban atau meminta bantuan AI. Lihat [README Week 9](../README.md) untuk bukti implementasi dan [AI log](ai-log.md) untuk asal-usul bukti serta review.

## 1. Apa yang dicari?

Offline Notes mencari **potongan teks dalam judul catatan lokal**, bukan isi catatan. Huruf besar dan kecil diperlakukan sama. Sebagai contoh, `tes` dan `TES` menemukan judul yang sama. Pencarian tidak membutuhkan koneksi jaringan.

## 2. Ikuti alur dari ketikan sampai layar

1. Di [`NotesPage`](../../07-week-7-clean-architecture/lib/features/notes/presentation/pages/notes_page.dart), `TextField.onChanged` mengirim teks yang baru diketik ke `searchQueryProvider`.
2. Halaman mengamati teks itu. Jika string asli kosong (`''`), halaman membaca `notesProvider`; jika tidak, halaman membaca `searchResultsProvider`.
3. `searchResultsProvider` mengambil instance `SearchNotes` dari `searchNotesProvider` dan menjalankannya dengan kueri saat ini. `SearchNotes` meminta daftar catatan melalui `NoteRepository.fetchNotes()`.
4. Use case meneruskan `Failure` jika pengambilan daftar gagal. Jika berhasil, use case menormalisasi kueri dan menyaring judul. Provider meneruskan hasil ke UI atau mengubah `Failure` menjadi state error.
5. `_NotesContent` merender indikator pemuatan, pesan gagal, daftar catatan, atau pesan kosong sesuai hasilnya.

### Bedakan empat provider

Lihat [`notes_providers.dart`](../../07-week-7-clean-architecture/lib/features/notes/presentation/providers/notes_providers.dart).

| Provider | Tanggung jawab |
|---|---|
| `searchQueryProvider` | Menyimpan teks **asli** dari kolom pencarian, termasuk kapitalisasi dan spasi. Nilai awal `''`. |
| `searchNotesProvider` | Menyediakan instance `SearchNotes` yang menerima repository. Provider ini bukan daftar hasil. |
| `searchResultsProvider` | Menjalankan `SearchNotes` saat kueri berubah atau ketika provider aktif diinvalidasi. Menyediakan hasil asinkron beserta status pemuatan atau gagal. |
| `notesProvider` | Menjalankan `GetNotes` untuk daftar biasa, tanpa filter. Ini bukan sumber masukan `searchResultsProvider`. |

### Mengapa filter di domain?

[`SearchNotes`](../../07-week-7-clean-architecture/lib/features/notes/domain/usecases/search_notes.dart) memiliki aturan pencarian. [`NoteRepository`](../../07-week-7-clean-architecture/lib/features/notes/domain/repositories/note_repository.dart) adalah kontrak: `fetchNotes()` mengembalikan daftar dan `Failure?`, tanpa mengharuskan domain tahu cara membuka database. Implementasi data mengambil catatan dari SQLite, sementara widget hanya mengelola interaksi dan tampilan, bukan pencocokan judul. Aturan domain dapat diuji dengan repository palsu tanpa Flutter UI atau SQLite. Memindahkan filter ke SQL akan memperluas perubahan ke kontrak dan implementasi repository untuk pendekatan yang diusulkan. Tidak ada pengukuran yang menunjukkan bahwa optimasi tersebut diperlukan.

## 3. Normalisasi dan keadaan layar

`trim()` membuang spasi di awal dan akhir kueri, bukan spasi di tengah. `toLowerCase()` menyamakan bentuk huruf untuk perbandingan. Jadi `' Belanja '` menjadi `'belanja'`; judul `'Belanja Harian'` menjadi `'belanja harian'` saat diperiksa dengan `contains()`. Judul yang tersimpan tidak berubah. Jika kueri hasil `trim()` kosong, use case mengembalikan seluruh daftar tanpa filter.

| Kondisi | Perilaku implementasi final |
|---|---|
| Kolom kosong (`''`), ada catatan | Halaman memakai `notesProvider`; daftar biasa muncul. |
| Kolom berisi spasi saja, ada catatan | Halaman tetap memakai `searchResultsProvider` karena input asli tidak kosong; domain mengembalikan semua catatan. |
| Ada judul yang cocok | Daftar hanya berisi catatan yang judulnya mengandung kueri yang dinormalisasi, dalam urutan dari repository. |
| Kueri bermakna tanpa kecocokan | UI menampilkan ikon pencarian dan “Tidak ada catatan yang cocok”, dengan subteks yang menyebut teks asli. Ini tidak berarti database kosong. |
| Daftar catatan benar-benar kosong | Tanpa input, UI menampilkan “Belum ada catatan”. Dengan input spasi saja, domain tetap tidak memfilter, tetapi UI menampilkan pesan “Tidak ada catatan yang cocok”. Perbedaan ini ditelusuri dari source, bukan dari screenshot atau tes baru. |

### Retry dan refresh

Saat gagal memuat, tombol **Coba lagi** menandai provider aktif untuk dimuat ulang (`ref.invalidate`). Saat hasil berisi item, `RefreshIndicator` memuat ulang provider aktif (`ref.refresh` pada `.future`). Keduanya memakai provider daftar jika input asli kosong dan provider hasil pencarian jika tidak. Cabang data kosong tidak memasang `RefreshIndicator`, sehingga tidak menyediakan gestur tarik untuk memuat ulang.

## 4. Cara menjelaskan bukti merah–hijau

- **Merah:** [Screenshot `05`](../screenshots/05-bug-test-merah.png) mencatat `+4 -2`. Tes kueri dengan spasi di kedua ujung mengharapkan satu hasil, tetapi menerima `[]`. Tes “query kosong atau hanya spasi mengembalikan semua catatan” juga tercantum sebagai gagal. Detail keluaran pertama tidak terlihat utuh pada tangkapan tersebut.
- **Perbaikan yang dicatat:** Catatan praktikum mengaitkan kegagalan dengan `query.toLowerCase()` tanpa `trim()`. Source final menunjukkan `query.trim().toLowerCase()`. Screenshot merah tidak memperlihatkan source yang sedang diuji atau identitas draft AI.
- **Hijau:** [Screenshot `06`](../screenshots/06-format-analyze-test.png) mencatat `dart format` tanpa perubahan, `flutter analyze` tanpa temuan, dan `00:03 +23: All tests passed!`. Angka 23 adalah total suite pada rekaman historis, bukan jumlah tes pencarian dan bukan hasil yang dijalankan ulang saat dokumentasi ini dibuat.

## 5. Temuan review dan perbaikan lokal

[AI Challenge retrospektif](ai-log.md#ai-challenge-retrospektif--dilakukan-setelah-implementasi-week-9) meninjau tujuh file pada commit awal `903a9fe` secara statis, bukan draft AI. Parent `3b3c5aa` adalah baseline pra-fitur. Temuan utama kemudian **diperbaiki dan diverifikasi secara lokal pada Tahap 4**, tetapi patch belum masuk `main`.

| Temuan | Cara menjelaskan |
|---|---|
| Hasil pencarian sempat tidak ikut diperbarui setelah mutasi | Dulu handler hanya menginvalidasi `notesProvider`, padahal `searchResultsProvider` tidak bergantung padanya. Kini handler tambah, hapus, dan sinkronisasi menginvalidasi keduanya. Provider yang sedang diamati membaca ulang data tanpa mengubah kueri. |
| Spasi saja dianggap pencarian aktif oleh UI | Belum diubah. UI mengecek teks asli, sedangkan domain memakai hasil `trim()`. Database kosong masih dapat memunculkan pesan yang berbeda untuk `''` dan input spasi. |
| Hasil kosong tidak punya pull-to-refresh | Belum diubah. Cabang kosong tidak memasang `RefreshIndicator`, tetapi tetap dapat diperbarui otomatis setelah invalidasi dari handler mutasi. |
| Kesenjangan tes | Tes mutasi, retry, dan callback refresh sudah ditambahkan. Belum ada tes khusus substring di tengah judul, kata yang hanya ada di isi, atau input spasi saat database kosong. |
| Seluruh daftar diambil sebelum filter | Masih berlaku. Belum ada pengukuran yang membuktikan perlunya optimasi. |

Pada [verifikasi Tahap 4](ai-log.md#tindak-lanjut-tahap-4--perbaikan-reaktivitas-pencarian), sebelum patch file widget test mencatat 6 lulus dan 3 gagal. Sesudah patch, seluruh suite mencatat **30 tes lulus**. Itu hasil tes otomatis yang terpisah dari **23 tes historis** pada screenshot `06`. Review statis bukan pengujian runtime; tidak ada uji GUI atau screenshot baru untuk perbaikan ini.

## 6. Latihan tambah, hapus, dan sinkronisasi dengan kueri tetap aktif

Gunakan build lokal yang memuat perbaikan Tahap 4 dan data latihan, bukan catatan nyata. Jika basis data berisi catatan nyata yang belum tersinkron, gunakan lingkungan latihan terpisah: **Sinkronkan Catatan** tidak dibatasi oleh kueri aktif.

1. Ketik kueri yang belum cocok dengan judul mana pun, misalnya `rapat latihan`. Pastikan pesan “Tidak ada catatan yang cocok” tampil.
2. Tanpa mengubah kueri, pilih **Tambah Catatan**, masukkan judul “Rapat Latihan A”, lalu pilih **Simpan**. Judul baru seharusnya muncul tanpa mengetik ulang.
3. Hapus “Rapat Latihan A” dari hasil pencarian. Catatan seharusnya hilang, dan pesan tanpa hasil kembali jika tidak ada judul lain yang cocok.
4. Dengan kueri yang sama, tambahkan “Rapat Latihan B” dan pastikan label “Belum tersinkron” terlihat pada catatan baru. Nonaktifkan **Force Offline**, pilih **Sinkronkan Catatan**, lalu tunggu simulasi selesai. Judul seharusnya tetap tampil, tetapi label “Belum tersinkron” pada catatan itu hilang.
5. Jelaskan alurnya: data berubah → handler menginvalidasi `notesProvider` dan `searchResultsProvider` → provider aktif mengambil ulang data. Kedua provider tidak saling bergantung, sehingga menginvalidasi daftar biasa saja tidak cukup.

## 7. Latihan tanya jawab dengan dosen

| Pertanyaan | Contoh jawaban singkat |
|---|---|
| Mengapa `tes` dan `TES` memberi hasil yang sama? | Kueri dan judul sama-sama dibandingkan dalam bentuk huruf kecil. |
| Apa bedanya `searchNotesProvider` dan `searchResultsProvider`? | Yang pertama menyediakan use case; yang kedua menjalankannya dan menyediakan hasil asinkron. |
| Bagaimana mencari potongan judul, bukan hanya awalan? | Use case memakai `contains()` pada judul yang sudah diubah ke huruf kecil. |
| Mengapa tidak langsung meminta SQLite mencari judul? | Untuk fitur ini, kontrak daftar yang ada cukup. Aturan pencarian tetap bisa diuji tanpa database, dan manfaat optimasi SQL belum terukur. |
| Apa bedanya “Belum ada catatan” dan “Tidak ada catatan yang cocok”? | Yang pertama adalah daftar kosong tanpa kueri; yang kedua adalah cabang hasil pencarian kosong. Spasi saja adalah kasus batas karena UI masih menganggap pencarian aktif. |
| Apa yang terjadi jika repository gagal? | Use case meneruskan `Failure`; provider menjadikannya state error. Tombol retry memuat ulang provider yang sedang dipakai. |
| Mengapa catatan baru sekarang muncul tanpa mengubah kueri? | Handler tambah menginvalidasi kedua provider. Jika pencarian aktif, `searchResultsProvider` mengambil ulang data dan memakai kueri yang sama. |
| Apa yang berubah setelah sinkronisasi? | Sinkronisasi simulasi memperbarui status catatan. Judul tetap cocok; yang hilang adalah label “Belum tersinkron” pada catatan tersebut. |
| Apa bedanya 23 tes, 30 tes, dan review statis? | Angka 23 berasal dari screenshot historis; angka 30 berasal dari suite sesudah perbaikan lokal Tahap 4. Review statis hanya menelusuri kode pada snapshot awal. |

## 8. Checklist latihan

Gunakan data latihan. Jika aplikasi belum tersedia, lihat [cara menjalankan](../README.md#cara-menjalankan). Jangan menghapus catatan nyata hanya untuk menunjukkan keadaan kosong.

- [ ] Siapkan dua judul contoh: “Tes Offline 1” dan “Tes Offline 2”.
- [ ] Coba `tes`, `TES`, `xyz`, lalu kosongkan kolom. Bandingkan dengan [bukti tampilan di README](../README.md#uji-manual-tiga-kondisi).
- [ ] Coba kueri dengan spasi di tepi dan kueri spasi saja; jelaskan bedanya dengan kolom kosong. Jelaskan keadaan daftar kosong, atau tunjukkan hanya bila punya data latihan yang aman.
- [ ] Tunjuk `TextField.onChanged`, keempat provider, use case, dan kontrak repository. Jelaskan alurnya tanpa membaca panduan.
- [ ] Jelaskan provider mana yang dituju retry dan refresh, serta mengapa daftar kosong tidak bisa ditarik untuk refresh.
- [ ] Ulangi latihan tambah, hapus, dan sinkronisasi pada data latihan tanpa mengubah kueri. Jelaskan mengapa kedua provider diinvalidasi.
- [ ] Bedakan review statis pada commit awal, 23 tes historis pada screenshot `06`, dan 30 tes verifikasi lokal Tahap 4. Sebutkan temuan yang masih terbuka.
- [ ] Jawab pertanyaan latihan dengan kata-kata sendiri, tanpa bantuan AI.
