import 'package:flutter_test/flutter_test.dart';

import 'package:week5_offline_notes/core/failures.dart';
import 'package:week5_offline_notes/features/notes/domain/entities/note.dart';
import 'package:week5_offline_notes/features/notes/domain/repositories/note_repository.dart';
import 'package:week5_offline_notes/features/notes/domain/usecases/search_notes.dart';

class FakeNoteRepository implements NoteRepository {
  FakeNoteRepository({this.items = const [], this.fail = false});

  final List<Note> items;
  final bool fail;

  @override
  Future<({List<Note> notes, Failure? failure})> fetchNotes() async {
    if (fail) {
      return (
        notes: const <Note>[],
        failure: const LocalFailure('db locked (simulasi)'),
      );
    }
    return (notes: items, failure: null);
  }

  @override
  Future<({Note? note, Failure? failure})> addNote({
    required String title,
    String body = '',
  }) {
    throw UnimplementedError();
  }
}

void main() {
  final updatedAt = DateTime(2026, 12, 12);
  final items = [
    Note(title: 'Belanja Harian', updatedAt: updatedAt),
    Note(title: 'Tes Offline', updatedAt: updatedAt),
    Note(title: 'Catatan Rapat', updatedAt: updatedAt),
  ];

  test('pencarian berhasil menemukan catatan yang judulnya cocok', () async {
    final result = await SearchNotes(FakeNoteRepository(items: items))
        .call('belanja');

    expect(result.failure, isNull);
    expect(result.notes, hasLength(1));
    expect(result.notes.single.title, 'Belanja Harian');
  });

  test('pencarian tidak membedakan huruf besar dan kecil', () async {
    final result = await SearchNotes(FakeNoteRepository(items: items))
        .call('TES');

    expect(result.notes, hasLength(1));
    expect(result.notes.single.title, 'Tes Offline');
  });

  test('pencarian tanpa hasil mengembalikan list kosong', () async {
    final result = await SearchNotes(FakeNoteRepository(items: items))
        .call('xyz');

    expect(result.failure, isNull);
    expect(result.notes, isEmpty);
  });

  test('query kosong atau hanya spasi mengembalikan semua catatan', () async {
    final repo = FakeNoteRepository(items: items);

    expect((await SearchNotes(repo).call('')).notes, hasLength(3));
    expect((await SearchNotes(repo).call('   ')).notes, hasLength(3));
  });

  test('query dengan spasi di kedua ujung tetap cocok', () async {
    final result = await SearchNotes(FakeNoteRepository(items: items))
        .call(' Belanja ');

    expect(result.notes, hasLength(1));
    expect(result.notes.single.title, 'Belanja Harian');
  });

  test('kegagalan repository diteruskan sebagai failure', () async {
    final result = await SearchNotes(FakeNoteRepository(fail: true)).call('a');

    expect(result.failure, isA<LocalFailure>());
    expect(result.notes, isEmpty);
  });
}
