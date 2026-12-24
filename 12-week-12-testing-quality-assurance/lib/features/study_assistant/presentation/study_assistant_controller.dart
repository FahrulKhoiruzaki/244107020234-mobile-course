import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../notes/presentation/providers/notes_providers.dart';
import '../data/claude_messages_client.dart';
import '../data/study_storage.dart';
import '../domain/study_assistant.dart';

final studyCloudEnabledProvider = Provider<bool>(
  (ref) => const bool.fromEnvironment('STUDY_ENABLE_CLOUD'),
);

final studyKeyStoreProvider = Provider<DemoKeyStore>(
  (ref) => const SecureDemoKeyStore(
    FlutterSecureStorage(
      mOptions: MacOsOptions(
        accountName: 'edu.polinema.praktikum.offlineNotesWeek10',
        usesDataProtectionKeychain: false,
      ),
    ),
  ),
);

final studyQuotaProvider = Provider<StudyQuota>(
  (ref) => DailyStudyQuota.preferences(SharedPreferencesAsync()),
);

final studyRepositoryProvider = Provider<StudyRepository>((ref) {
  final dio = Dio(BaseOptions(connectTimeout: const Duration(seconds: 10)));
  ref.onDispose(() => dio.close(force: true));
  return ClaudeMessagesClient(
    dio,
    ref.watch(studyKeyStoreProvider),
    ref.watch(studyQuotaProvider),
  );
});

// Scoped to the app session, not persisted. Only verified answers are cached.
final _studySessionProvider = Provider((ref) => _StudySession());

class _StudySession {
  final answers = <StudyTopic, String>{};
  StudyCancellation? active;
}

final studyAssistantProvider =
    NotifierProvider.autoDispose<StudyAssistantController, StudyView>(
      StudyAssistantController.new,
    );

enum StudyPhase { idle, loading, streaming, answer, offline }

class StudyView {
  const StudyView({
    this.topic = StudyTopic.reload,
    this.phase = StudyPhase.idle,
    this.text = '',
    this.notice,
    this.cached = false,
    this.busy = false,
  });

  final StudyTopic topic;
  final StudyPhase phase;
  final String text;
  final String? notice;
  final bool cached;
  final bool busy;

  StudyView get unlocked => StudyView(
    topic: topic,
    phase: phase,
    text: text,
    notice: notice,
    cached: cached,
  );
}

class StudyAssistantController extends Notifier<StudyView> {
  StudyCancellation? _active;

  @override
  StudyView build() {
    ref.onDispose(() => _active?.cancel());
    ref.listen(forceOfflineProvider, (_, offline) {
      if (offline) showOffline('Force Offline aktif.');
    });
    return const StudyView();
  }

  void select(StudyTopic topic) {
    if (_active != null || state.topic == topic) return;
    state = StudyView(topic: topic);
  }

  void showOffline([String? notice]) {
    _active?.cancel();
    state = _guide(state.topic, notice, busy: _active != null);
  }

  StudyView _guide(StudyTopic topic, String? notice, {bool busy = false}) =>
      StudyView(
        topic: topic,
        phase: StudyPhase.offline,
        text: topic.offlineGuide,
        notice: notice,
        busy: busy,
      );

  Future<void> send() async {
    if (_active != null) return;
    if (ref.read(forceOfflineProvider)) {
      showOffline('Force Offline aktif.');
      return;
    }
    if (!ref.read(studyCloudEnabledProvider)) {
      showOffline('Mode cloud demo belum diaktifkan.');
      return;
    }
    final topic = state.topic;
    final session = ref.read(_studySessionProvider);
    if (session.active != null) {
      showOffline('Permintaan sebelumnya masih ditutup. Coba lagi sesaat.');
      return;
    }
    final cached = session.answers[topic];
    if (cached != null) {
      state = StudyView(
        topic: topic,
        phase: StudyPhase.answer,
        text: cached,
        cached: true,
      );
      return;
    }
    final cancellation = StudyCancellation();
    _active = cancellation;
    session.active = cancellation;
    state = StudyView(topic: topic, phase: StudyPhase.loading, busy: true);
    final text = StringBuffer();
    try {
      await for (final delta
          in ref
              .read(studyRepositoryProvider)
              .streamReply(topic, cancellation)) {
        if (cancellation.isCancelled || !ref.mounted) return;
        text.write(delta);
        final partial = text.toString();
        if (partial.trim().isNotEmpty) {
          state = StudyView(
            topic: topic,
            phase: StudyPhase.streaming,
            text: partial,
            busy: true,
          );
        }
      }
      if (cancellation.isCancelled || !ref.mounted) return;
      final answer = text.toString().trim();
      if (answer.isEmpty) throw StudyFailure.invalidReply;
      session.answers[topic] = answer;
      state = StudyView(
        topic: topic,
        phase: StudyPhase.answer,
        text: answer,
        busy: true,
      );
    } on StudyFailure catch (failure) {
      if (!cancellation.isCancelled && ref.mounted) {
        state = _guide(topic, failure.message, busy: true);
      }
    } on Exception {
      if (!cancellation.isCancelled && ref.mounted) {
        state = _guide(topic, StudyFailure.unavailable.message, busy: true);
      }
    } finally {
      _active = null;
      if (identical(session.active, cancellation)) session.active = null;
      // Also releases the client's cancellation listener after a normal reply.
      cancellation.cancel();
      if (ref.mounted) state = state.unlocked;
    }
  }
}
