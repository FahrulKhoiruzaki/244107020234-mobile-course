import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:week5_offline_notes/features/notes/presentation/pages/notes_page.dart';
import 'package:week5_offline_notes/features/notes/presentation/providers/notes_providers.dart';
import 'package:week5_offline_notes/widgets/note_tile.dart';

import 'fakes/fake_note_repository.dart';

Widget _app(FakeNoteRepository repo) {
  return ProviderScope(
    overrides: [
      noteRepositoryProvider.overrideWithValue(repo),
      dirtyCountProvider.overrideWith(
        (ref) async => repo.items.where((note) => note.dirty).length,
      ),
    ],
    child: const MaterialApp(home: NotesPage()),
  );
}

Future<void> _isiForm(WidgetTester tester, String judul, String isi) async {
  await tester.tap(find.text('Tambah Catatan'));
  await tester.pumpAndSettle();

  // Batasi ke dialog supaya kolom pencarian tidak ikut terpilih.
  final fields = find.descendant(
    of: find.byType(AddNoteDialog),
    matching: find.byType(TextField),
  );
  expect(fields, findsNWidgets(2));
  await tester.enterText(fields.first, judul);
  await tester.enterText(fields.last, isi);
  await tester.tap(find.text('Simpan'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('daftar kosong baru muncul setelah loading selesai', (
    tester,
  ) async {
    final ready = Completer<void>();
    final repo = FakeNoteRepository(waitForFetch: ready.future);
    await tester.pumpWidget(_app(repo));
    expect(find.text('Offline Notes'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Belum ada catatan'), findsNothing);

    ready.complete();
    await tester.pumpAndSettle();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Belum ada catatan'), findsOneWidget);
    expect(find.text('Belum tersinkron: 0'), findsOneWidget);
  });

  testWidgets('judul spasi ditolak dan isi draf tidak hilang', (tester) async {
    final repo = FakeNoteRepository();
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();

    await _isiForm(tester, '   ', 'Draf tugas');

    expect(find.text('Judul catatan wajib diisi'), findsOneWidget);
    expect(find.byType(AddNoteDialog), findsOneWidget);
    expect(find.text('Draf tugas'), findsOneWidget);
    expect(repo.addCallCount, 0);
    expect(repo.items, isEmpty);
  });

  testWidgets('judul dan isi tampil dalam satu catatan setelah disimpan', (
    tester,
  ) async {
    final repo = FakeNoteRepository();
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();

    await _isiForm(tester, '  Jadwal  ', '  Demo hari Jumat  ');

    expect(find.byType(AddNoteDialog), findsNothing);
    expect(find.text('Belum ada catatan'), findsNothing);
    expect(find.byType(NoteTile), findsOneWidget);
    expect(find.text('Jadwal'), findsOneWidget);
    expect(find.text('Demo hari Jumat'), findsOneWidget);
    expect(find.text('Belum tersinkron: 1'), findsOneWidget);
    expect(repo.items.single.body, 'Demo hari Jumat');
  });

  testWidgets('gagal simpan menampilkan pesan dan daftar tetap kosong', (
    tester,
  ) async {
    final repo = FakeNoteRepository(failAdd: true);
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();

    await _isiForm(tester, 'Jadwal', 'Demo hari Jumat');

    expect(find.text('Gagal menyimpan catatan.'), findsOneWidget);
    expect(find.byType(NoteTile), findsNothing);
    expect(find.text('Belum ada catatan'), findsOneWidget);
    expect(find.text('Belum tersinkron: 0'), findsOneWidget);
  });
}
