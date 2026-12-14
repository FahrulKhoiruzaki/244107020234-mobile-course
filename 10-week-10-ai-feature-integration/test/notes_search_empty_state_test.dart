import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:week5_offline_notes/core/failures.dart';
import 'package:week5_offline_notes/data/providers.dart' as legacy_providers;
import 'package:week5_offline_notes/data/repositories/note_repository.dart'
    as legacy_data;
import 'package:week5_offline_notes/features/notes/domain/entities/note.dart';
import 'package:week5_offline_notes/features/notes/domain/repositories/note_repository.dart';
import 'package:week5_offline_notes/features/notes/presentation/pages/notes_page.dart';
import 'package:week5_offline_notes/features/notes/presentation/providers/notes_providers.dart';

final _updatedAt = DateTime(2026, 12, 12);

class _FakeNoteRepository implements NoteRepository {
  final items = [
    Note(id: 1, title: 'Belanja Harian', updatedAt: _updatedAt, dirty: true),
    Note(id: 2, title: 'Jadwal Kuliah', updatedAt: _updatedAt),
  ];
  var _nextId = 3;
  var failFetch = false;

  @override
  Future<({List<Note> notes, Failure? failure})> fetchNotes() async {
    if (failFetch) {
      return (
        notes: <Note>[],
        failure: const LocalFailure('Gagal membaca data'),
      );
    }
    return (notes: List<Note>.of(items), failure: null);
  }

  @override
  Future<({Note? note, Failure? failure})> addNote({
    required String title,
    String body = '',
  }) async {
    final note = Note(
      id: _nextId++,
      title: title,
      body: body,
      updatedAt: _updatedAt,
      dirty: true,
    );
    items.insert(0, note);
    return (note: note, failure: null);
  }
}

// The domain repository and the legacy mutation controller normally share
// SQLite. Back both providers with the same in-memory data in these tests.
class _FakeLegacyNoteRepository extends legacy_data.NoteRepository {
  _FakeLegacyNoteRepository(this.items);

  final List<Note> items;

  @override
  Future<void> deleteNote(int id) async =>
      items.removeWhere((note) => note.id == id);

  @override
  Future<int> countDirty() async => items.where((note) => note.dirty).length;

  @override
  Future<void> markAllSynced() async {
    for (var index = 0; index < items.length; index++) {
      final note = items[index];
      if (!note.dirty) continue;
      items[index] = Note(
        id: note.id,
        title: note.title,
        body: note.body,
        updatedAt: note.updatedAt,
      );
    }
  }
}

Widget _buildApp(_FakeNoteRepository repo) {
  return ProviderScope(
    retry: (_, _) => null,
    overrides: [
      noteRepositoryProvider.overrideWithValue(repo),
      legacy_providers.noteRepositoryProvider.overrideWithValue(
        _FakeLegacyNoteRepository(repo.items),
      ),
    ],
    child: const MaterialApp(home: NotesPage()),
  );
}

Future<void> _search(WidgetTester tester, String query) async {
  await tester.enterText(find.byType(TextField).first, query);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('kata kunci tanpa hasil menampilkan empty state yang jelas', (
    tester,
  ) async {
    await tester.pumpWidget(_buildApp(_FakeNoteRepository()));
    await tester.pumpAndSettle();

    await _search(tester, 'xyz');

    expect(find.byIcon(Icons.search_off), findsOneWidget);
    expect(find.text('Tidak ada catatan yang cocok'), findsOneWidget);
    expect(
      find.text('Tidak ditemukan judul yang mengandung "xyz"'),
      findsOneWidget,
    );
    expect(find.text('Belanja Harian'), findsNothing);
  });

  testWidgets(
    'pencarian normal menyaring judul dan kolom kosong memulihkan daftar',
    (tester) async {
      await tester.pumpWidget(_buildApp(_FakeNoteRepository()));
      await tester.pumpAndSettle();
      expect(find.text('Belanja Harian'), findsOneWidget);
      expect(find.text('Jadwal Kuliah'), findsOneWidget);

      await _search(tester, 'BELANJA');
      expect(find.text('Belanja Harian'), findsOneWidget);
      expect(find.text('Jadwal Kuliah'), findsNothing);
      expect(find.text('Tidak ada catatan yang cocok'), findsNothing);

      await _search(tester, '');
      expect(find.text('Belanja Harian'), findsOneWidget);
      expect(find.text('Jadwal Kuliah'), findsOneWidget);
    },
  );

  testWidgets('catatan baru yang cocok muncul tanpa mengubah kueri aktif', (
    tester,
  ) async {
    await tester.pumpWidget(_buildApp(_FakeNoteRepository()));
    await tester.pumpAndSettle();
    await _search(tester, 'rapat');
    expect(find.text('Tidak ada catatan yang cocok'), findsOneWidget);

    await tester.tap(find.text('Tambah Catatan'));
    await tester.pumpAndSettle();
    final titleField = find
        .descendant(
          of: find.byType(AddNoteDialog),
          matching: find.byType(TextField),
        )
        .first;
    await tester.enterText(titleField, 'Rapat Tim');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(find.text('rapat'), findsOneWidget);
    expect(find.text('Rapat Tim'), findsOneWidget);
    expect(find.text('Tidak ada catatan yang cocok'), findsNothing);
    expect(find.text('Jadwal Kuliah'), findsNothing);
    await _search(tester, '');
    expect(find.text('Rapat Tim'), findsOneWidget);
    expect(find.text('Jadwal Kuliah'), findsOneWidget);
  });

  testWidgets('catatan yang dihapus hilang tanpa mengubah kueri aktif', (
    tester,
  ) async {
    await tester.pumpWidget(_buildApp(_FakeNoteRepository()));
    await tester.pumpAndSettle();
    await _search(tester, 'belanja');
    expect(find.text('Belanja Harian'), findsOneWidget);

    await tester.tap(find.byTooltip('Hapus catatan'));
    await tester.pumpAndSettle();

    expect(find.text('belanja'), findsOneWidget);
    expect(find.text('Belanja Harian'), findsNothing);
    expect(find.text('Tidak ada catatan yang cocok'), findsOneWidget);
    await _search(tester, '');
    expect(find.text('Belanja Harian'), findsNothing);
    expect(find.text('Jadwal Kuliah'), findsOneWidget);
  });

  testWidgets('sinkronisasi memperbarui status catatan pada hasil pencarian', (
    tester,
  ) async {
    await tester.pumpWidget(_buildApp(_FakeNoteRepository()));
    await tester.pumpAndSettle();
    await _search(tester, 'belanja');
    expect(find.text('Belum tersinkron'), findsOneWidget);

    await tester.tap(find.text('Sinkronkan Catatan'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(
      find.text('1 catatan berhasil disinkronkan (simulasi).'),
      findsOneWidget,
    );
    expect(find.text('Belanja Harian'), findsOneWidget);
    expect(find.text('Belum tersinkron'), findsNothing);
    expect(find.text('Jadwal Kuliah'), findsNothing);
  });

  for (final query in ['', 'belanja']) {
    final searching = query.isNotEmpty;
    final mode = searching ? 'pencarian aktif' : 'daftar tanpa kueri';

    testWidgets('retry memuat ulang $mode', (tester) async {
      final repo = _FakeNoteRepository()..failFetch = true;
      await tester.pumpWidget(_buildApp(repo));
      await tester.pumpAndSettle();
      if (searching) await _search(tester, query);
      expect(find.text('Coba lagi'), findsOneWidget);

      repo.failFetch = false;
      await tester.tap(find.text('Coba lagi'));
      await tester.pumpAndSettle();

      expect(find.text('Coba lagi'), findsNothing);
      expect(find.text('Belanja Harian'), findsOneWidget);
      expect(
        find.text('Jadwal Kuliah'),
        searching ? findsNothing : findsOneWidget,
      );
    });

    testWidgets('refresh memuat ulang $mode', (tester) async {
      final repo = _FakeNoteRepository();
      await tester.pumpWidget(_buildApp(repo));
      await tester.pumpAndSettle();
      if (searching) await _search(tester, query);
      expect(find.text('Belanja Harian'), findsOneWidget);
      expect(find.text('Belanja Mingguan'), findsNothing);

      await repo.addNote(title: 'Belanja Mingguan');
      final indicator = tester.widget<RefreshIndicator>(
        find.byType(RefreshIndicator),
      );
      final refresh = indicator.onRefresh();
      await tester.pumpAndSettle();
      await refresh;

      expect(find.text('Belanja Mingguan'), findsOneWidget);
      expect(find.text('Belanja Harian'), findsOneWidget);
      expect(
        find.text('Jadwal Kuliah'),
        searching ? findsNothing : findsOneWidget,
      );
    });
  }
}
