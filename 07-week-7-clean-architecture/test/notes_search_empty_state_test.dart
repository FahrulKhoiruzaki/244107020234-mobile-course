import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:week5_offline_notes/core/failures.dart';
import 'package:week5_offline_notes/features/notes/domain/entities/note.dart';
import 'package:week5_offline_notes/features/notes/domain/repositories/note_repository.dart';
import 'package:week5_offline_notes/features/notes/presentation/pages/notes_page.dart';
import 'package:week5_offline_notes/features/notes/presentation/providers/notes_providers.dart';

class FakeNoteRepository implements NoteRepository {
  FakeNoteRepository(this.items);

  final List<Note> items;

  @override
  Future<({List<Note> notes, Failure? failure})> fetchNotes() async {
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
  final notes = [
    Note(title: 'Belanja Harian', updatedAt: DateTime(2026, 12, 12)),
  ];

  Widget buildApp() {
    return ProviderScope(
      overrides: [
        noteRepositoryProvider.overrideWithValue(FakeNoteRepository(notes)),
        dirtyCountProvider.overrideWith((ref) async => 0),
      ],
      child: const MaterialApp(home: NotesPage()),
    );
  }

  testWidgets('kata kunci tanpa hasil menampilkan empty state yang jelas', (
    tester,
  ) async {
    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'xyz');
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.search_off), findsOneWidget);
    expect(find.text('Tidak ada catatan yang cocok'), findsOneWidget);
    expect(
      find.text('Tidak ditemukan judul yang mengandung "xyz"'),
      findsOneWidget,
    );
    expect(find.text('Belanja Harian'), findsNothing);
  });

  testWidgets('kata kunci yang cocok menampilkan catatan, bukan empty state', (
    tester,
  ) async {
    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'BELANJA');
    await tester.pumpAndSettle();

    expect(find.text('Belanja Harian'), findsOneWidget);
    expect(find.text('Tidak ada catatan yang cocok'), findsNothing);
  });
}
