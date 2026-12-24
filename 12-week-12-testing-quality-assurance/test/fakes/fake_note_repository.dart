import 'package:week5_offline_notes/core/failures.dart';
import 'package:week5_offline_notes/features/notes/domain/entities/note.dart';
import 'package:week5_offline_notes/features/notes/domain/repositories/note_repository.dart';

class FakeNoteRepository implements NoteRepository {
  FakeNoteRepository({
    List<Note> items = const [],
    this.failFetch = false,
    this.failAdd = false,
    this.waitForFetch,
  }) : items = List.of(items);

  final Future<void>? waitForFetch;
  final List<Note> items;
  bool failFetch;
  final bool failAdd;
  int addCallCount = 0;
  String? lastTitle;
  String? lastBody;

  @override
  Future<({List<Note> notes, Failure? failure})> fetchNotes() async {
    if (waitForFetch != null) await waitForFetch;
    if (failFetch) {
      return (
        notes: const <Note>[],
        failure: const LocalFailure('db locked (simulasi)'),
      );
    }
    return (notes: List.of(items), failure: null);
  }

  @override
  Future<({Note? note, Failure? failure})> addNote({
    required String title,
    String body = '',
  }) async {
    addCallCount++;
    lastTitle = title;
    lastBody = body;
    if (failAdd) {
      return (
        note: null,
        failure: const LocalFailure('Gagal menyimpan catatan.'),
      );
    }

    final id = items.fold<int>(0, (max, n) => (n.id ?? 0) > max ? n.id! : max);
    final note = Note(
      id: id + 1,
      title: title,
      body: body,
      updatedAt: DateTime(2026, 12, 12),
      dirty: true,
    );
    items.insert(0, note);
    return (note: note, failure: null);
  }
}
