import 'dart:convert';

String sse(Map<String, Object?> event) =>
    'event: ${event['type']}\r\ndata: ${jsonEncode(event)}\r\n\r\n';

String studyFixture({
  String text = 'Contoh é 👍',
  String reason = 'end_turn',
  bool includeStop = true,
}) => [
  {'type': 'message_start', 'message': {}},
  {'type': 'ping'},
  {
    'type': 'content_block_start',
    'index': 0,
    'content_block': {'type': 'thinking', 'thinking': ''},
  },
  {
    'type': 'content_block_delta',
    'index': 0,
    'delta': {'type': 'thinking_delta', 'thinking': 'Not visible'},
  },
  {'type': 'content_block_stop', 'index': 0},
  {
    'type': 'content_block_start',
    'index': 1,
    'content_block': {'type': 'text', 'text': ''},
  },
  {
    'type': 'content_block_delta',
    'index': 1,
    'delta': {
      'type': 'text_delta',
      'text': text.startsWith('Contoh ') ? 'Contoh ' : text,
    },
  },
  if (text.startsWith('Contoh '))
    {
      'type': 'content_block_delta',
      'index': 1,
      'delta': {'type': 'text_delta', 'text': text.substring(7)},
    },
  {'type': 'content_block_stop', 'index': 1},
  {
    'type': 'message_delta',
    'delta': {'stop_reason': reason},
  },
  if (includeStop) {'type': 'message_stop'},
].map(sse).join();
