import 'package:flutter_test/flutter_test.dart';

import 'package:week5_offline_notes/core/failures.dart';
import 'package:week5_offline_notes/features/notes/domain/entities/note.dart';
import 'package:week5_offline_notes/features/notes/domain/usecases/search_notes.dart';

import 'fakes/fake_note_repository.dart';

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
    final result = await SearchNotes(FakeNoteRepository(failFetch: true))
        .call('a');

    expect(result.failure, isA<LocalFailure>());
    expect(result.notes, isEmpty);
  });
}
