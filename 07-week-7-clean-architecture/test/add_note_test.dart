import 'package:flutter_test/flutter_test.dart';

import 'package:week5_offline_notes/core/failures.dart';
import 'package:week5_offline_notes/features/notes/domain/entities/note.dart';
import 'package:week5_offline_notes/features/notes/domain/repositories/note_repository.dart';
import 'package:week5_offline_notes/features/notes/domain/usecases/add_note.dart';

class FakeNoteRepository implements NoteRepository {
  int addCallCount = 0;
  String? lastTitle;
  String? lastBody;

  @override
  Future<({List<Note> notes, Failure? failure})> fetchNotes() {
    throw UnimplementedError();
  }

  @override
  Future<({Note? note, Failure? failure})> addNote({
    required String title,
    String body = '',
  }) async {
    addCallCount++;
    lastTitle = title;
    lastBody = body;
    return (
      note: Note(
        id: 1,
        title: title,
        body: body,
        updatedAt: DateTime(2026, 12, 12),
      ),
      failure: null,
    );
  }
}

void main() {
  test('AddNote menolak judul kosong dengan ValidationFailure', () async {
    final repo = FakeNoteRepository();

    final result = await AddNote(repo).call(title: '');

    expect(result.failure, isA<ValidationFailure>());
    expect(result.note, isNull);
    expect(repo.addCallCount, 0);
  });

  test('AddNote menolak judul yang hanya berisi spasi', () async {
    final repo = FakeNoteRepository();

    final result = await AddNote(repo).call(title: '   ');

    expect(result.failure, isA<ValidationFailure>());
    expect(result.note, isNull);
    expect(repo.addCallCount, 0);
  });

  test('AddNote meneruskan judul valid (ter-trim) ke repository', () async {
    final repo = FakeNoteRepository();

    final result = await AddNote(repo).call(title: '  Belanja  ', body: 'Susu');

    expect(result.failure, isNull);
    expect(result.note, isNotNull);
    expect(repo.addCallCount, 1);
    expect(repo.lastTitle, 'Belanja');
  });

  test('AddNote men-trim isi catatan sebelum disimpan', () async {
    final repo = FakeNoteRepository();

    final result = await AddNote(repo).call(title: 'Belanja', body: '  Susu  ');

    expect(result.failure, isNull);
    expect(result.note?.body, 'Susu');
    expect(repo.lastBody, 'Susu');
  });
}
