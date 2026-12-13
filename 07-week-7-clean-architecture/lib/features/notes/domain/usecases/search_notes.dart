import '../../../../core/failures.dart';
import '../entities/note.dart';
import '../repositories/note_repository.dart';

class SearchNotes {
  const SearchNotes(this._repository);

  final NoteRepository _repository;

  Future<({List<Note> notes, Failure? failure})> call(String query) async {
    final result = await _repository.fetchNotes();
    if (result.failure != null) {
      return result;
    }

    final q = query.trim().toLowerCase();
    if (q.isEmpty) {
      return result;
    }

    final filtered = result.notes
        .where((note) => note.title.toLowerCase().contains(q))
        .toList();
    return (notes: filtered, failure: null);
  }
}
