import 'dart:async';

const studySystemPrompt =
    'Kamu tutor Flutter pemula. Jawab dalam Bahasa Indonesia dengan maksimal '
    'tiga poin singkat dan satu contoh kecil. Jangan meminta data pribadi. '
    'Jika tidak yakin, katakan.';

enum StudyTopic {
  reload(
    'Apa perbedaan hot reload dan hot restart di Flutter?',
    'Hot reload memperbarui kode Dart sambil mempertahankan state jika '
        'perubahan didukung. Hot restart menjalankan ulang kode Dart dari main() '
        'dan mereset state. Coba ubah label setelah menaikkan counter: hot '
        'reload mempertahankan angka, hot restart mengembalikannya ke awal.',
  ),
  riverpod(
    'Kapan saya memakai ref.watch dan ref.read di Riverpod?',
    'Gunakan ref.watch di build ketika UI perlu ikut berubah. Gunakan '
        'ref.read di callback ketika hanya perlu mengambil nilai atau memanggil '
        'aksi. Contoh: watch untuk menampilkan counter, read untuk menambahnya '
        'saat tombol ditekan.',
  ),
  widgetTest(
    'Bagaimana cara mulai menulis widget test di Flutter?',
    'Gunakan testWidgets dan pumpWidget dengan widget yang akan diuji. '
        'Temukan elemen dengan find, lalu gunakan expect. Untuk menguji tombol, '
        'panggil tester.tap, lanjutkan dengan tester.pump, dan periksa hasilnya.',
  );

  const StudyTopic(this.question, this.offlineGuide);
  final String question;
  final String offlineGuide;
}

enum StudyFailure implements Exception {
  keyUnavailable('Kunci demo belum tersedia atau tidak dapat diakses.'),
  quotaReached(
    'Lima percobaan hari ini sudah habis. Coba lagi setelah hari UTC berganti.',
  ),
  quotaUnavailable(
    'Batas penggunaan tidak dapat diperiksa. Tidak ada permintaan yang dikirim.',
  ),
  authorization('Kunci ditolak atau akun tidak memiliki akses model.'),
  rateLimited('Layanan membatasi permintaan. Coba lagi nanti.'),
  configuration('Konfigurasi model atau versi API belum dapat digunakan.'),
  unavailable('Layanan tidak tersedia atau waktu tunggu habis.'),
  invalidReply(
    'Jawaban AI kosong, tidak lengkap, atau tidak dapat ditampilkan.',
  );

  const StudyFailure(this.message);
  final String message;
}

class StudyCancellation {
  final _signal = Completer<void>();
  bool get isCancelled => _signal.isCompleted;
  Future<void> get whenCancelled => _signal.future;

  void cancel() {
    if (!isCancelled) _signal.complete();
  }
}

abstract interface class StudyRepository {
  /// Emits visible deltas. Unless [cancellation] was signalled, normal
  /// completion means a validated final answer.
  Stream<String> streamReply(StudyTopic topic, StudyCancellation cancellation);
}

abstract interface class DemoKeyStore {
  Future<String?> read();
  Future<void> save(String value);
  Future<void> delete();
}

abstract interface class StudyQuota {
  Future<void> reserve();
}
