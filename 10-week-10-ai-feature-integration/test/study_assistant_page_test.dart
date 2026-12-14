import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:week5_offline_notes/features/notes/presentation/providers/notes_providers.dart';
import 'package:week5_offline_notes/features/study_assistant/domain/study_assistant.dart';
import 'package:week5_offline_notes/features/study_assistant/presentation/study_assistant_controller.dart';
import 'package:week5_offline_notes/features/study_assistant/presentation/study_assistant_page.dart';

class _StudyMock implements StudyRepository {
  final events = StreamController<String>();
  StudyCancellation? cancellation;
  final sent = <StudyTopic>[];
  @override
  Stream<String> streamReply(StudyTopic topic, StudyCancellation cancellation) {
    sent.add(topic);
    this.cancellation = cancellation;
    return events.stream;
  }
}

Future<ProviderContainer> _open(WidgetTester tester, _StudyMock mock) async {
  final container = ProviderContainer(
    overrides: [
      studyCloudEnabledProvider.overrideWithValue(true),
      studyRepositoryProvider.overrideWithValue(mock),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const MaterialApp(home: StudyAssistantPage()),
    ),
  );
  return container;
}

void main() {
  testWidgets('loading, duplicate taps, streaming, and session cache', (
    tester,
  ) async {
    final mock = _StudyMock();
    final container = await _open(tester, mock);
    await tester.tap(find.text('Riverpod'));
    await tester.pump();
    await tester.tap(find.text('Kirim ke Claude'));
    unawaited(container.read(studyAssistantProvider.notifier).send());
    await tester.pump();
    expect(mock.sent, [StudyTopic.riverpod]);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    mock.events.add('Jawaban fixture');
    await tester.pump();
    expect(find.text('Jawaban AI sedang diterima'), findsOneWidget);
    unawaited(mock.events.close());
    await tester.pumpAndSettle();
    expect(find.text('Jawaban AI'), findsOneWidget);
    await tester.tap(find.text('Kirim ke Claude'));
    await tester.pumpAndSettle();
    expect(find.text('Jawaban AI (cache sesi)'), findsOneWidget);
    expect(mock.sent, [StudyTopic.riverpod]);
  });

  testWidgets('Force Offline blocks dispatch and discards ongoing cloud text', (
    tester,
  ) async {
    final mock = _StudyMock();
    final container = await _open(tester, mock);
    final offline = container.read(forceOfflineProvider.notifier);
    final controller = container.read(studyAssistantProvider.notifier);
    offline.state = true;
    await tester.pump();
    await controller.send();
    expect(mock.sent, isEmpty);
    expect(find.text('Panduan offline'), findsOneWidget);
    offline.state = false;
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kirim ke Claude'));
    await tester.pump();
    mock.events.add('Teks sementara fixture');
    await tester.pump();
    expect(find.text('Teks sementara fixture'), findsOneWidget);
    offline.state = true;
    await tester.pump();
    expect(mock.cancellation!.isCancelled, isTrue);
    expect(find.text('Teks sementara fixture'), findsNothing);
    mock.events.add('Teks terlambat fixture');
    unawaited(mock.events.close());
    await tester.pumpAndSettle();
    expect(find.text('Teks terlambat fixture'), findsNothing);
    expect(find.text('Panduan offline'), findsOneWidget);
    expect(mock.sent, [StudyTopic.reload]);
  });

  testWidgets(
    'failed stream replaces partial text with labeled offline guide',
    (tester) async {
      final mock = _StudyMock();
      await _open(tester, mock);
      await tester.tap(find.text('Kirim ke Claude'));
      await tester.pump();
      mock.events.add('Teks parsial fixture');
      mock.events.addError(StudyFailure.invalidReply);
      unawaited(mock.events.close());
      await tester.pumpAndSettle();
      expect(find.text('Panduan offline'), findsOneWidget);
      expect(find.text(StudyFailure.invalidReply.message), findsOneWidget);
      expect(find.text('Teks parsial fixture'), findsNothing);
    },
  );
}
