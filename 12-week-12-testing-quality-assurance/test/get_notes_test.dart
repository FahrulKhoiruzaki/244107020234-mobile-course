import 'package:flutter_test/flutter_test.dart';

import 'package:week5_offline_notes/core/failures.dart';
import 'package:week5_offline_notes/features/notes/domain/entities/note.dart';
import 'package:week5_offline_notes/features/notes/domain/usecases/get_notes.dart';

import 'fakes/fake_note_repository.dart';

void main() {
  group('GetNotes', () {
    final updatedAt = DateTime(2026, 11, 22);

    test('mengembalikan catatan dari repository fake', () async {
      final repo = FakeNoteRepository(
        items: [Note(title: 'Belanja', updatedAt: updatedAt)],
      );

      final result = await GetNotes(repo).call();

      expect(result.failure, isNull);
      expect(result.notes, hasLength(1));
      expect(result.notes.single.title, 'Belanja');
    });

    test('mengembalikan LocalFailure tanpa melempar exception', () async {
      final result = await GetNotes(FakeNoteRepository(failFetch: true)).call();

      expect(result.failure, isA<LocalFailure>());
      expect(result.failure!.message, 'db locked (simulasi)');
      expect(result.notes, isEmpty);
    });

    test('daftar kosong bukan kegagalan penyimpanan', () async {
      final repo = FakeNoteRepository();

      final result = await GetNotes(repo).call();

      expect(result.failure, isNull);
      expect(result.notes, isEmpty);
    });
  });
}
