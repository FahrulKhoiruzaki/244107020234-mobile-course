import 'dart:convert';

import '../domain/study_assistant.dart';

/// Decodes visible text only. Normal completion requires an explicit end turn
/// and a complete message_stop frame; a socket closing is not success.
Stream<String> readClaudeSse(Stream<List<int>> bytes) async* {
  var totalBytes = 0;
  final bounded = bytes.map((chunk) {
    totalBytes += chunk.length;
    if (totalBytes > 256 * 1024) throw StudyFailure.invalidReply;
    return chunk;
  });
  final frames = bounded
      .transform(utf8.decoder)
      .transform(const LineSplitter());
  final data = <String>[];
  final visible = StringBuffer();
  var started = false;
  var ended = false;
  final blocks = <int, String>{};
  final usedIndices = <int>{};

  try {
    await for (final line in frames) {
      if (line.startsWith('data:')) {
        final value = line.substring(5);
        data.add(value.startsWith(' ') ? value.substring(1) : value);
      }
      if (line.isNotEmpty || data.isEmpty) continue;
      final event = jsonDecode(data.join('\n'));
      data.clear();
      if (event is! Map<String, dynamic> || event['type'] is! String) {
        throw StudyFailure.invalidReply;
      }
      final type = event['type'];
      if (type == 'ping') continue;
      if (type == 'error') {
        final error = event['error'];
        throw switch (error is Map ? error['type'] : null) {
          'authentication_error' ||
          'permission_error' => StudyFailure.authorization,
          'rate_limit_error' => StudyFailure.rateLimited,
          'invalid_request_error' ||
          'not_found_error' => StudyFailure.configuration,
          _ => StudyFailure.unavailable,
        };
      }
      if (type == 'message_start') {
        if (started) throw StudyFailure.invalidReply;
        started = true;
        continue;
      }
      if (!started) {
        if (type == 'content_block_start' ||
            type == 'content_block_delta' ||
            type == 'content_block_stop' ||
            type == 'message_delta' ||
            type == 'message_stop') {
          throw StudyFailure.invalidReply;
        }
        continue;
      }
      String? text;
      final index = event['index'];
      switch (type) {
        case 'content_block_start':
          final block = event['content_block'];
          if (ended ||
              index is! int ||
              index < 0 ||
              !usedIndices.add(index) ||
              block is! Map ||
              block['type'] is! String) {
            throw StudyFailure.invalidReply;
          }
          blocks[index] = block['type'] as String;
          if (blocks[index] == 'text') {
            if (block['text'] is! String) throw StudyFailure.invalidReply;
            text = block['text'] as String;
          }
        case 'content_block_delta':
          final delta = event['delta'];
          if (ended ||
              !blocks.containsKey(index) ||
              delta is! Map ||
              delta['type'] is! String) {
            throw StudyFailure.invalidReply;
          }
          if (delta['type'] == 'text_delta') {
            if (blocks[index] != 'text' || delta['text'] is! String) {
              throw StudyFailure.invalidReply;
            }
            text = delta['text'] as String;
          }
        case 'content_block_stop':
          if (ended || blocks.remove(index) == null) {
            throw StudyFailure.invalidReply;
          }
        case 'message_delta':
          final delta = event['delta'];
          if (blocks.isNotEmpty || delta is! Map) {
            throw StudyFailure.invalidReply;
          }
          final reason = delta['stop_reason'];
          if (reason != null) {
            if (ended || reason != 'end_turn') throw StudyFailure.invalidReply;
            ended = true;
          }
        case 'message_stop':
          if (!ended || visible.toString().trim().isEmpty) {
            throw StudyFailure.invalidReply;
          }
          return;
        // Anthropic may add new event types; don't render unknown events.
      }
      if (text != null && text.isNotEmpty) {
        visible.write(text);
        yield text;
      }
    }
  } on FormatException {
    throw StudyFailure.invalidReply;
  }
  throw StudyFailure.invalidReply;
}
