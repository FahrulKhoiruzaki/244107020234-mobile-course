import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/format.dart';
import '../features/notes/presentation/providers/notes_providers.dart';
import '../widgets/note_form_dialog.dart';

class NoteDetailPage extends ConsumerWidget {
  const NoteDetailPage({super.key, required this.noteId});
  final int noteId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final note = ref.watch(noteDetailProvider(noteId));
    return Scaffold(
      appBar: AppBar(title: const Text('Detail Catatan')),
      body: note.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) =>
            Center(child: Text('Gagal memuat catatan: $error')),
        data: (value) {
          if (value == null) {
            return const Center(child: Text('Catatan tidak ditemukan.'));
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Ubah catatan'),
                  onPressed: () {
                    final update = ref.read(updateNoteProvider);
                    showDialog<void>(
                      context: context,
                      barrierDismissible: false,
                      builder: (_) => AddNoteDialog.edit(
                        initialTitle: value.title,
                        initialBody: value.body,
                        onSave: (title, body) => update(noteId, title, body),
                      ),
                    );
                  },
                ),
              ),
              Text(
                value.title,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 12),
              Text(value.body.isEmpty ? 'Tidak ada isi catatan.' : value.body),
              const SizedBox(height: 16),
              Text('Diperbarui: ${formatDate(value.updatedAt)}'),
              const SizedBox(height: 8),
              Text(
                value.dirty
                    ? 'Status: Belum tersinkron'
                    : 'Status: Tersinkron (simulasi)',
              ),
            ],
          );
        },
      ),
    );
  }
}
