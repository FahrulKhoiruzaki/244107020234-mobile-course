import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/study_assistant.dart';

class SecureDemoKeyStore implements DemoKeyStore {
  const SecureDemoKeyStore(this._storage);
  final FlutterSecureStorage _storage;
  static const _key = 'polinema.week10.study.claude_demo_key.v1';

  @override
  Future<String?> read() => _storage.read(key: _key);

  @override
  Future<void> save(String value) => _storage.write(key: _key, value: value);

  @override
  Future<void> delete() => _storage.delete(key: _key);
}

class DailyStudyQuota implements StudyQuota {
  DailyStudyQuota({required this.read, required this.write, required this.now});

  factory DailyStudyQuota.preferences(SharedPreferencesAsync prefs) =>
      DailyStudyQuota(
        read: () => prefs.getString(_key),
        write: (value) => prefs.setString(_key, value),
        now: DateTime.now,
      );

  static const _key = 'polinema.week10.study.cloud_attempts.v1';
  final Future<String?> Function() read;
  final Future<void> Function(String) write;
  final DateTime Function() now;
  Future<void> _tail = Future<void>.value();

  @override
  Future<void> reserve() {
    final result = _tail.then((_) => _reserve());
    _tail = result.then((_) {}, onError: (Object _) {});
    return result;
  }

  Future<void> _reserve() async {
    try {
      final day = now().toUtc().toIso8601String().split('T').first;
      final previous = await read();
      var count = 0;
      if (previous != null) {
        // Store the day and count atomically in one preference entry.
        final parts = previous.split('|');
        if (parts.length != 2 ||
            !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(parts[0])) {
          throw StudyFailure.quotaUnavailable;
        }
        final storedCount = int.tryParse(parts[1]);
        if (storedCount == null ||
            storedCount < 0 ||
            storedCount > 5 ||
            parts[0].compareTo(day) > 0) {
          throw StudyFailure.quotaUnavailable;
        }
        if (parts[0] == day) count = storedCount;
      }
      if (count >= 5) throw StudyFailure.quotaReached;
      await write('$day|${count + 1}');
    } on StudyFailure {
      rethrow;
    } on Exception {
      throw StudyFailure.quotaUnavailable;
    }
  }
}
