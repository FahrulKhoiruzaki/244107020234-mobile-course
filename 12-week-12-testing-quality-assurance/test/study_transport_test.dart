import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:week5_offline_notes/features/study_assistant/data/claude_messages_client.dart';
import 'package:week5_offline_notes/features/study_assistant/data/study_storage.dart';
import 'package:week5_offline_notes/features/study_assistant/domain/study_assistant.dart';

import 'study_test_data.dart';

class _Key implements DemoKeyStore {
  @override
  Future<String?> read() async => 'synthetic-test-key';
  @override
  Future<void> save(String value) async {}
  @override
  Future<void> delete() async {}
}

const _sseHeaders = {
  'content-type': ['text/event-stream; charset=utf-8'],
};

class _Wire implements HttpClientAdapter {
  _Wire({this.respond});

  final FutureOr<ResponseBody> Function(RequestOptions, Future<void>?)? respond;
  var calls = 0;
  int status = 200;
  String? sent;
  RequestOptions? options;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    calls++;
    this.options = options;
    sent = await utf8.decoder.bind(requestStream!).join();
    final fakeResponse = respond;
    if (fakeResponse != null) return fakeResponse(options, cancelFuture);
    return ResponseBody.fromString(
      studyFixture(),
      status,
      headers: _sseHeaders,
    );
  }

  @override
  void close({bool force = false}) {}
}

ClaudeMessagesClient _client(
  _Wire wire, {
  Duration idleTimeout = const Duration(seconds: 20),
  Duration totalTimeout = const Duration(seconds: 60),
}) {
  final dio = Dio()..httpClientAdapter = wire;
  addTearDown(dio.close);
  final quota = DailyStudyQuota(
    read: () async => null,
    write: (_) async {},
    now: DateTime.now,
  );
  return ClaudeMessagesClient(
    dio,
    _Key(),
    quota,
    idleTimeout: idleTimeout,
    totalTimeout: totalTimeout,
  );
}

class _ObservedReply {
  _ObservedReply(ClaudeMessagesClient client, StudyCancellation cancellation) {
    final subscription = client
        .streamReply(StudyTopic.reload, cancellation)
        .listen(deltas.add, onError: errors.add, onDone: () => done = true);
    addTearDown(subscription.cancel);
  }

  final deltas = <String>[];
  final errors = <Object>[];
  var done = false;
}

Future<void> _flushStreamCancellation(WidgetTester tester) async {
  // After an SSE error, async stream cleanup can schedule work outside the
  // fake clock. Drain that turn, then process its callbacks in the test zone.
  await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  await tester.pump();
}

void main() {
  testWidgets('total deadline before response headers fails with no retry', (
    tester,
  ) async {
    var transportCancelled = false;
    final wire = _Wire(
      respond: (options, cancelled) async {
        await cancelled!;
        transportCancelled = true;
        throw DioException.requestCancelled(
          requestOptions: options,
          reason: 'fixture',
        );
      },
    );
    final reply = _ObservedReply(_client(wire), StudyCancellation());
    await tester.pump(Duration.zero);
    await tester.pump(const Duration(seconds: 59));
    expect(wire.calls, 1);
    expect(reply.done, isFalse);
    expect(reply.errors, isEmpty);

    await tester.pump(const Duration(seconds: 1));
    expect(transportCancelled, isTrue);
    expect(reply.deltas, isEmpty);
    expect(reply.errors, [StudyFailure.unavailable]);
    expect(reply.done, isTrue);
    await tester.pump(const Duration(minutes: 2));
    expect(wire.calls, 1);
  });

  for (final idleFirst in [true, false]) {
    testWidgets(
      '${idleFirst ? 'idle' : 'total'} timeout after a text delta is not invalid SSE',
      (tester) async {
        var transportCancelled = false;
        final body = StreamController<Uint8List>(
          onCancel: () {
            transportCancelled = true;
          },
        );
        addTearDown(() {
          unawaited(body.close());
        });
        final wire = _Wire(
          respond: (_, _) =>
              ResponseBody(body.stream, 200, headers: _sseHeaders),
        );
        const deadline = Duration(seconds: 4);
        const later = Duration(seconds: 15);
        final client = _client(
          wire,
          idleTimeout: idleFirst ? deadline : later,
          totalTimeout: idleFirst ? later : deadline,
        );
        final reply = _ObservedReply(client, StudyCancellation());
        body.add(
          Uint8List.fromList(utf8.encode(studyFixture(includeStop: false))),
        );
        await tester.pump(Duration.zero);
        expect(reply.deltas.join(), 'Contoh é 👍');
        expect(reply.done, isFalse);

        await tester.pump(deadline);
        await _flushStreamCancellation(tester);
        expect(reply.errors, [StudyFailure.unavailable]);
        expect(reply.done, isTrue);
        expect(transportCancelled, isTrue);
        await tester.pump(const Duration(minutes: 2));
        expect(wire.calls, 1);
      },
    );
  }

  testWidgets(
    'explicit cancellation after a delta ends silently and does not retry',
    (tester) async {
      var transportCancelled = false;
      final body = StreamController<Uint8List>(
        onCancel: () {
          transportCancelled = true;
        },
      );
      addTearDown(() {
        unawaited(body.close());
      });
      final wire = _Wire(
        respond: (_, _) => ResponseBody(body.stream, 200, headers: _sseHeaders),
      );
      final cancellation = StudyCancellation();
      final reply = _ObservedReply(_client(wire), cancellation);
      body.add(
        Uint8List.fromList(utf8.encode(studyFixture(includeStop: false))),
      );
      await tester.pump(Duration.zero);
      expect(reply.deltas.join(), 'Contoh é 👍');
      expect(reply.done, isFalse);

      cancellation.cancel();
      await tester.pump(Duration.zero);
      await _flushStreamCancellation(tester);
      expect(transportCancelled, isTrue);
      expect(reply.errors, isEmpty);
      expect(reply.done, isTrue);
      await tester.pump(const Duration(minutes: 2));
      expect(reply.errors, isEmpty);
      expect(wire.calls, 1);
    },
  );

  test(
    'incomplete stream without timeout is still invalid and not retried',
    () async {
      final wire = _Wire(
        respond: (_, _) => ResponseBody.fromString(
          studyFixture(includeStop: false),
          200,
          headers: _sseHeaders,
        ),
      );
      final stream = _client(wire)
          .streamReply(StudyTopic.reload, StudyCancellation());
      await expectLater(
        stream,
        emitsInOrder([
          'Contoh ',
          'é 👍',
          emitsError(StudyFailure.invalidReply),
          emitsDone,
        ]),
      );
      expect(wire.calls, 1);
    },
  );
  test(
    'Dio transport sends one preset and maps HTTP failure with no retry',
    () async {
      final dio = Dio();
      addTearDown(dio.close);
      final wire = _Wire();
      dio.httpClientAdapter = wire;
      String? stored;
      final quota = DailyStudyQuota(
        read: () async => stored,
        write: (value) async {
          stored = value;
        },
        now: DateTime.now,
      );
      const config = ClaudeConfig(
        model: 'fixture-model',
        version: '2026-10-21',
        adaptiveThinking: true,
      );
      final client = ClaudeMessagesClient(dio, _Key(), quota, config: config);
      expect(
        await client
            .streamReply(StudyTopic.riverpod, StudyCancellation())
            .join(),
        'Contoh é 👍',
      );
      expect(wire.calls, 1);
      expect(wire.options!.uri.toString(), ClaudeMessagesClient.endpoint);
      expect(wire.options!.method, 'POST');
      expect(wire.options!.headers['x-api-key'], 'synthetic-test-key');
      expect(wire.options!.followRedirects, isFalse);
      expect(jsonDecode(wire.sent!), {
        'model': 'fixture-model',
        'system': studySystemPrompt,
        'messages': [
          {'role': 'user', 'content': StudyTopic.riverpod.question},
        ],
        'stream': true,
        'max_tokens': 512,
        'thinking': {'type': 'adaptive'},
        'output_config': {'effort': 'low'},
      });
      wire.status = 429;
      await expectLater(
        client.streamReply(StudyTopic.reload, StudyCancellation()).toList(),
        throwsA(StudyFailure.rateLimited),
      );
      expect(wire.calls, 2);
      expect(stored, endsWith('|2'));
    },
  );

  test(
    'quota serializes concurrent reservations and rolls over at midnight UTC',
    () async {
      String? stored;
      var time = DateTime.utc(2026, 12, 14, 23, 59);
      final quota = DailyStudyQuota(
        read: () async => stored,
        write: (value) async {
          stored = value;
        },
        now: () => time,
      );
      await Future.wait(List.generate(5, (_) => quota.reserve()));
      expect(stored, '2026-12-14|5');
      await expectLater(quota.reserve(), throwsA(StudyFailure.quotaReached));
      time = time.add(const Duration(minutes: 1));
      await quota.reserve();
      expect(stored, '2026-12-15|1');
    },
  );

  test('quota fails closed when persistence fails', () async {
    final quota = DailyStudyQuota(
      read: () async => null,
      write: (_) async {
        throw Exception();
      },
      now: DateTime.now,
    );
    await expectLater(quota.reserve(), throwsA(StudyFailure.quotaUnavailable));
  });
}
