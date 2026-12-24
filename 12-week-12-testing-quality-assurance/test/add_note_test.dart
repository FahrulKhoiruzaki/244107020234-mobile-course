import 'package:flutter_test/flutter_test.dart';

import 'package:week5_offline_notes/core/failures.dart';
import 'package:week5_offline_notes/features/notes/domain/usecases/add_note.dart';

import 'fakes/fake_note_repository.dart';

void main() {
  group('AddNote', () {
    test('menolak judul kosong dengan ValidationFailure', () async {
      final repo = FakeNoteRepository();

      final result = await AddNote(repo).call(title: '');

      expect(result.failure, isA<ValidationFailure>());
      expect(result.note, isNull);
      expect(repo.addCallCount, 0);
    });

    test('menolak judul yang hanya berisi spasi', () async {
      final repo = FakeNoteRepository();

      final result = await AddNote(repo).call(title: '   ');

      expect(result.failure, isA<ValidationFailure>());
      expect(result.note, isNull);
      expect(repo.addCallCount, 0);
    });

    test('meneruskan judul valid (ter-trim) ke repository', () async {
      final repo = FakeNoteRepository();

      final result = await AddNote(repo)
          .call(title: '  Belanja  ', body: 'Susu');

      expect(result.failure, isNull);
      expect(result.note, isNotNull);
      expect(repo.addCallCount, 1);
      expect(repo.lastTitle, 'Belanja');
    });

    test('men-trim isi catatan sebelum disimpan', () async {
      final repo = FakeNoteRepository();

      final result = await AddNote(repo)
          .call(title: 'Belanja', body: '  Susu  ');

      expect(result.failure, isNull);
      expect(result.note?.body, 'Susu');
      expect(repo.lastBody, 'Susu');
    });

    test('isi boleh kosong, tetapi judul tetap disimpan', () async {
      final repo = FakeNoteRepository();

      final result = await AddNote(repo).call(title: '  Tugas  ', body: '   ');

      expect(result.failure, isNull);
      expect(result.note?.title, 'Tugas');
      expect(repo.items.single.body, isEmpty);
    });

    test('spasi di tengah dan baris baru pada isi tidak ikut hilang', () async {
      final repo = FakeNoteRepository();
      const isi = 'Bab 1  dan 2\nLatihan soal';

      final result = await AddNote(repo)
          .call(title: 'Materi', body: '  $isi  ');

      expect(result.failure, isNull);
      expect(result.note?.body, isi);
      expect(repo.items.single.body, isi);
    });

    test(
      'gagal simpan mengembalikan LocalFailure tanpa catatan baru',
      () async {
        final repo = FakeNoteRepository(failAdd: true);

        final result = await AddNote(repo)
            .call(title: 'Praktikum', body: 'Tes');

        expect(result.failure, isA<LocalFailure>());
        expect(result.note, isNull);
        expect(repo.items, isEmpty);
      },
    );
  });
}
