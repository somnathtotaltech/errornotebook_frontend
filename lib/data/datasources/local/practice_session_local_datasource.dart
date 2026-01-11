import 'package:hive/hive.dart';

import '../../../core/storage/local_database.dart';
import '../../../core/utils/constants.dart';
import '../../models/practice_session_model.dart';

/// Practice Session Local Data Source
/// 
/// Handles local storage operations for practice sessions:
/// - Save practice sessions to local database
/// - Retrieve practice sessions from local database
/// - Queue attempts for sync
class PracticeSessionLocalDataSource {
  Box get _box => LocalDatabase.getBox(HiveBoxes.practiceSessions);
  Box get _syncQueueBox => LocalDatabase.getBox(HiveBoxes.syncQueue);

  /// Save practice session to local database
  Future<void> saveSession(PracticeSessionModel session) async {
    await _box.put(session.id, session.toJson());
  }

  /// Get practice session by ID from local database
  Future<PracticeSessionModel?> getSession(String id) async {
    final data = _box.get(id);
    if (data == null) return null;
    return PracticeSessionModel.fromJson(Map<String, dynamic>.from(data));
  }

  /// Get all practice sessions from local database
  Future<List<PracticeSessionModel>> getAllSessions() async {
    final allData = _box.values.toList();
    return allData
        .map((data) => PracticeSessionModel.fromJson(
              Map<String, dynamic>.from(data),
            ))
        .toList();
  }

  /// Delete practice session from local database
  Future<void> deleteSession(String id) async {
    await _box.delete(id);
  }

  /// Add attempt to sync queue
  Future<void> addAttemptToSyncQueue(
    String sessionId,
    Map<String, dynamic> attemptData,
  ) async {
    final queueKey = 'attempt_${sessionId}_${DateTime.now().millisecondsSinceEpoch}';
    await _syncQueueBox.put(queueKey, attemptData);
  }

  /// Get queued attempts
  Future<List<Map<String, dynamic>>> getQueuedAttempts() async {
    return _syncQueueBox.values
        .where((data) {
          final map = Map<String, dynamic>.from(data);
          return map['type'] == 'attempt';
        })
        .map((data) => Map<String, dynamic>.from(data))
        .toList();
  }

  /// Clear all local data
  Future<void> clearAll() async {
    await _box.clear();
  }

  /// Clear queued attempts by keys
  /// 
  /// **Parameters:**
  /// - `attemptKeys`: List of queue keys to remove
  Future<void> clearQueuedAttempts(List<String> attemptKeys) async {
    for (final key in attemptKeys) {
      await _syncQueueBox.delete(key);
    }
  }
}
