import 'dart:async';

import 'package:dio/dio.dart';

import '../domain/study_assistant.dart';
import 'claude_sse.dart';

class ClaudeConfig {
  const ClaudeConfig({
    this.model = const String.fromEnvironment(
      'STUDY_CLAUDE_MODEL',
      defaultValue: 'claude-opus-5-5',
    ),
    this.version = const String.fromEnvironment(
      'STUDY_CLAUDE_VERSION',
      defaultValue: '2026-10-21',
    ),
    this.adaptiveThinking = const bool.fromEnvironment(
      'STUDY_CLAUDE_ADAPTIVE',
      defaultValue: true,
    ),
  });

  final String model;
  final String version;
  final bool adaptiveThinking;

  Map<String, Object> payload(StudyTopic topic) => {
    'model': model,
    'system': studySystemPrompt,
    'messages': [
      {'role': 'user', 'content': topic.question},
    ],
    'stream': true,
    'max_tokens': 512,
    if (adaptiveThinking) ...{
      'thinking': {'type': 'adaptive'},
      'output_config': {'effort': 'low'},
    },
  };
}

class ClaudeMessagesClient implements StudyRepository {
  ClaudeMessagesClient(
    this._dio,
    this._keys,
    this._quota, {
    this.config = const ClaudeConfig(),
    this.idleTimeout = const Duration(seconds: 20),
    this.totalTimeout = const Duration(seconds: 60),
  });

  static const endpoint = 'https://api.anthropic.com/v1/messages';
  final Dio _dio;
  final DemoKeyStore _keys;
  final StudyQuota _quota;
  final ClaudeConfig config;
  final Duration idleTimeout;
  final Duration totalTimeout;

  @override
  Stream<String> streamReply(
    StudyTopic topic,
    StudyCancellation cancellation,
  ) async* {
    if (cancellation.isCancelled) return;
    if (config.model.trim().isEmpty ||
        !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(config.version)) {
      throw StudyFailure.configuration;
    }
    final String? key;
    try {
      key = (await _keys.read())?.trim();
    } on Exception {
      throw StudyFailure.keyUnavailable;
    }
    if (cancellation.isCancelled) return;
    if (key == null || key.isEmpty) throw StudyFailure.keyUnavailable;
    await _quota.reserve();
    if (cancellation.isCancelled) return;

    final token = CancelToken();
    unawaited(cancellation.whenCancelled.then((_) => token.cancel()));
    var timedOut = false;
    final timer = Timer(totalTimeout, () {
      timedOut = true;
      token.cancel();
    });
    try {
      final response = await _dio.post<ResponseBody>(
        endpoint,
        data: config.payload(topic),
        cancelToken: token,
        options: Options(
          headers: {
            'x-api-key': key,
            'anthropic-version': config.version,
            'accept': 'text/event-stream',
          },
          contentType: Headers.jsonContentType,
          responseType: ResponseType.stream,
          followRedirects: false,
          receiveDataWhenStatusError: false,
          validateStatus: (status) => status == 200,
        ),
      );
      if (cancellation.isCancelled) return;
      if (timedOut) throw StudyFailure.unavailable;
      final body = response.data;
      final contentType = response.headers.value('content-type');
      if (body == null ||
          contentType?.split(';').first.trim().toLowerCase() !=
              'text/event-stream') {
        throw StudyFailure.invalidReply;
      }
      await for (final delta in readClaudeSse(
        body.stream.timeout(idleTimeout),
      )) {
        if (cancellation.isCancelled) return;
        if (timedOut) throw StudyFailure.unavailable;
        yield delta;
      }
      if (cancellation.isCancelled) return;
      if (timedOut) throw StudyFailure.unavailable;
    } on Exception catch (error) {
      // User cancellation is silent. A deadline may look like a cancelled
      // request or a truncated SSE body, so classify it before parser errors.
      if (cancellation.isCancelled) return;
      if (timedOut || error is TimeoutException) throw StudyFailure.unavailable;
      if (error is StudyFailure) rethrow;
      if (error is DioException) {
        switch (error.type) {
          case DioExceptionType.connectionTimeout:
          case DioExceptionType.sendTimeout:
          case DioExceptionType.receiveTimeout:
            throw StudyFailure.unavailable;
          default:
            throw switch (error.response?.statusCode) {
              401 || 403 => StudyFailure.authorization,
              429 => StudyFailure.rateLimited,
              400 || 404 => StudyFailure.configuration,
              _ => StudyFailure.unavailable,
            };
        }
      }
      throw StudyFailure.unavailable;
    } finally {
      timer.cancel();
      token.cancel();
    }
  }
}
