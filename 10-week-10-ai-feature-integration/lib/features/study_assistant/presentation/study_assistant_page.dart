import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../notes/presentation/providers/notes_providers.dart';
import '../domain/study_assistant.dart';
import 'study_assistant_controller.dart';

class StudyAssistantPage extends ConsumerWidget {
  const StudyAssistantPage({super.key});

  Future<void> _manageKey(BuildContext context, DemoKeyStore keys) async {
    final updated = await showDialog<String>(
      context: context,
      builder: (_) => _DemoKeyDialog(keys: keys),
    );
    if (updated != null && context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(updated)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(studyAssistantProvider);
    final actions = ref.read(studyAssistantProvider.notifier);
    final cloud = ref.watch(studyCloudEnabledProvider);
    final offline = ref.watch(forceOfflineProvider);
    final theme = Theme.of(context);
    final label = switch (view.phase) {
      StudyPhase.idle => null,
      StudyPhase.loading => 'Menunggu jawaban Claude…',
      StudyPhase.streaming => 'Jawaban AI sedang diterima',
      StudyPhase.answer =>
        view.cached ? 'Jawaban AI (cache sesi)' : 'Jawaban AI',
      StudyPhase.offline => 'Panduan offline',
    };
    return Scaffold(
      appBar: AppBar(
        title: const Text('Asisten Belajar'),
        actions: [
          if (cloud)
            IconButton(
              tooltip: 'Kelola kunci demo',
              onPressed: view.busy
                  ? null
                  : () => _manageKey(context, ref.read(studyKeyStoreProvider)),
              icon: const Icon(Icons.key_outlined),
            ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                'Pilih pertanyaan Flutter',
                style: theme.textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final topic in StudyTopic.values)
                    ChoiceChip(
                      label: Text(switch (topic) {
                        StudyTopic.reload => 'Hot reload',
                        StudyTopic.riverpod => 'Riverpod',
                        StudyTopic.widgetTest => 'Widget test',
                      }),
                      selected: topic == view.topic,
                      onSelected: view.busy
                          ? null
                          : (_) => actions.select(topic),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Text(view.topic.question, style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              const Text(
                'Jika memilih Kirim ke Claude, Anthropic menerima pertanyaan '
                'bawaan di atas dan instruksi tutor Flutter. Catatan, riwayat, '
                'lampiran, dan pengenal perangkat tidak dikirim.',
              ),
              if (offline)
                const Text('Force Offline aktif. Tidak ada pertanyaan dikirim.')
              else if (!cloud)
                const Text(
                  'Cloud nonaktif pada build ini; panduan tetap tersedia.',
                ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton(
                    onPressed: !cloud || offline || view.busy
                        ? null
                        : actions.send,
                    child: const Text('Kirim ke Claude'),
                  ),
                  OutlinedButton(
                    onPressed: () => actions.showOffline(),
                    child: const Text('Lihat panduan offline'),
                  ),
                ],
              ),
              if (label != null) ...[
                const SizedBox(height: 20),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            label,
                            style: theme.textTheme.titleMedium,
                          ),
                        ),
                        if (view.phase == StudyPhase.loading) ...[
                          const SizedBox(height: 12),
                          const LinearProgressIndicator(),
                        ],
                        if (view.notice != null) ...[
                          const SizedBox(height: 8),
                          Text(view.notice!),
                        ],
                        if (view.text.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          SelectableText(view.text),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _DemoKeyDialog extends StatefulWidget {
  const _DemoKeyDialog({required this.keys});
  final DemoKeyStore keys;

  @override
  State<_DemoKeyDialog> createState() => _DemoKeyDialogState();
}

class _DemoKeyDialogState extends State<_DemoKeyDialog> {
  final _input = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _update({required bool remove}) async {
    if (_busy) return;
    final key = _input.text.trim();
    if (!remove && (key.isEmpty || RegExp(r'\s').hasMatch(key))) {
      setState(() => _error = 'Masukkan kunci tanpa spasi.');
      return;
    }
    _input.clear();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (remove) {
        await widget.keys.delete();
      } else {
        await widget.keys.save(key);
      }
      if (mounted) {
        Navigator.pop(
          context,
          remove ? 'Kunci demo dihapus.' : 'Kunci demo disimpan.',
        );
      }
    } on Exception {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'Penyimpanan kunci tidak dapat diakses.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Kunci Claude untuk demo'),
    content: TextField(
      controller: _input,
      enabled: !_busy,
      obscureText: true,
      autocorrect: false,
      enableSuggestions: false,
      decoration: InputDecoration(labelText: 'Kunci baru', errorText: _error),
    ),
    actions: [
      TextButton(
        onPressed: _busy ? null : () => Navigator.pop(context),
        child: const Text('Batal'),
      ),
      TextButton(
        onPressed: _busy ? null : () => _update(remove: true),
        child: const Text('Hapus kunci'),
      ),
      FilledButton(
        onPressed: _busy ? null : () => _update(remove: false),
        child: const Text('Simpan'),
      ),
    ],
  );
}
