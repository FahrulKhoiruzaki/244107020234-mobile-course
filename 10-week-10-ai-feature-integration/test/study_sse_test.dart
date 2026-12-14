import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:week5_offline_notes/features/study_assistant/data/claude_sse.dart';
import 'package:week5_offline_notes/features/study_assistant/domain/study_assistant.dart';

import 'study_test_data.dart';

Stream<List<int>> _fragmented(String input) =>
    Stream.fromIterable(utf8.encode(input).map((byte) => [byte]));

void main() {
  test(
    'joins fragmented UTF-8 frames and ignores non-visible thinking',
    () async {
      final values = await readClaudeSse(_fragmented(studyFixture())).toList();
      expect(values, ['Contoh ', 'é 👍']);
    },
  );

  test('requires message_stop and its frame delimiter', () async {
    final complete = studyFixture();
    for (final input in [
      studyFixture(includeStop: false),
      complete.trimRight(),
    ]) {
      await expectLater(
        readClaudeSse(_fragmented(input)).toList(),
        throwsA(StudyFailure.invalidReply),
      );
    }
  });

  test('rejects empty, truncated, refused, and malformed replies', () async {
    for (final input in [
      studyFixture(text: ' '),
      studyFixture(reason: 'max_tokens'),
      studyFixture(reason: 'refusal'),
      'data: {not JSON}\n\n',
    ]) {
      await expectLater(
        readClaudeSse(_fragmented(input)).toList(),
        throwsA(StudyFailure.invalidReply),
      );
    }
  });

  test('maps SSE rate limit error even after HTTP success', () async {
    final input = sse({
      'type': 'error',
      'error': {'type': 'rate_limit_error'},
    });
    await expectLater(
      readClaudeSse(_fragmented(input)).toList(),
      throwsA(StudyFailure.rateLimited),
    );
  });
}
