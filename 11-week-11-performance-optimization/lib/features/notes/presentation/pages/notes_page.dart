import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../widgets/note_form_dialog.dart';
import '../../../../widgets/note_tile.dart';
import '../providers/notes_providers.dart';

export '../../../../widgets/note_form_dialog.dart' show AddNoteDialog;

class NotesPage extends ConsumerWidget {
  const NotesPage({super.key});

  Future<void> _addNote(BuildContext context, WidgetRef ref) async {
    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (_) => const AddNoteDialog(),
    );
    if (result == null) return;

    final addResult = await ref
        .read(addNoteProvider)
        .call(title: result['title']!, body: result['body']!);

    final failure = addResult.failure;
    if (failure != null) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(failure.message)));
      }
      return;
    }

    ref.invalidate(notesProvider);
    ref.invalidate(searchResultsProvider);
    ref.invalidate(dirtyCountProvider);
  }

  Future<void> _deleteNote(WidgetRef ref, int id) async {
    await ref.read(notesControllerProvider.notifier).deleteNote(id);
    ref.invalidate(notesProvider);
    ref.invalidate(searchResultsProvider);
  }

  Future<void> _syncNotes(BuildContext context, WidgetRef ref) async {
    final offline = ref.read(forceOfflineProvider);
    final processed = await ref
        .read(notesControllerProvider.notifier)
        .syncNotesNow(forceOffline: offline);
    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          offline
              ? 'Force Offline aktif. Sinkronisasi tidak dijalankan.'
              : processed == 0
              ? 'Tidak ada catatan yang perlu disinkronkan.'
              : '$processed catatan berhasil disinkronkan (simulasi).',
        ),
      ),
    );
    ref.invalidate(notesProvider);
    ref.invalidate(searchResultsProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dirty = ref.watch(dirtyCountProvider);
    final offline = ref.watch(forceOfflineProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Offline Notes'),
        actions: [
          TextButton.icon(
            onPressed: () => context.push('/study-assistant'),
            icon: const Icon(Icons.school_outlined),
            label: const Text('Asisten Belajar'),
          ),
          IconButton(
            onPressed: () => context.push('/announcements'),
            icon: const Icon(Icons.cloud_download_outlined),
            tooltip: 'Cached posts',
          ),
          IconButton(
            onPressed: () => context.push('/settings'),
            icon: const Icon(Icons.settings),
            tooltip: 'Pengaturan',
          ),
        ],
      ),
      body: Column(
        children: [
          SwitchListTile(
            title: const Text(
              'Force Offline',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              offline
                  ? 'Aktif — sinkronisasi dinonaktifkan'
                  : 'Nonaktif — sinkronisasi diizinkan',
            ),
            value: offline,
            onChanged: (value) =>
                ref.read(forceOfflineProvider.notifier).state = value,
          ),
          dirty.when(
            loading: () => const LinearProgressIndicator(minHeight: 2),
            error: (_, _) => const SizedBox(height: 2),
            data: (count) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text('Belum tersinkron: $count'),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => _syncNotes(context, ref),
                icon: const Icon(Icons.sync),
                label: const Text('Sinkronkan Catatan'),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Cari judul catatan...',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
                isDense: true,
              ),
              onChanged: (value) =>
                  ref.read(searchQueryProvider.notifier).setQuery(value),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _NotesContent(onDelete: _deleteNote),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _addNote(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('Tambah Catatan'),
      ),
    );
  }
}

class _NotesContent extends ConsumerWidget {
  const _NotesContent({required this.onDelete});

  final Future<void> Function(WidgetRef ref, int id) onDelete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final query = ref.watch(searchQueryProvider);
    final searching = query.isNotEmpty;
    final activeProvider = searching ? searchResultsProvider : notesProvider;
    final notes = ref.watch(activeProvider);

    return notes.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Gagal memuat catatan: $error'),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: () => ref.invalidate(activeProvider),
              child: const Text('Coba lagi'),
            ),
          ],
        ),
      ),
      data: (items) {
        if (items.isEmpty) {
          if (!searching) {
            return const Center(child: Text('Belum ada catatan'));
          }
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.search_off, size: 48),
                const SizedBox(height: 8),
                const Text(
                  'Tidak ada catatan yang cocok',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text('Tidak ditemukan judul yang mengandung "$query"'),
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: () => ref.refresh(activeProvider.future),
          child: ListView.builder(
            itemCount: items.length,
            itemBuilder: (context, index) {
              final note = items[index];
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                child: NoteTile(
                  note: note,
                  onTap: note.id == null
                      ? () {}
                      : () => context.push('/note/${note.id}'),
                  onDelete: note.id == null
                      ? () {}
                      : () => onDelete(ref, note.id!),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
