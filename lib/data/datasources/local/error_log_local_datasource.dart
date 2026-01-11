import 'package:hive/hive.dart';

import '../../../core/storage/local_database.dart';
import '../../../core/utils/constants.dart';
import '../../models/error_log_model.dart';

/// Error Log Local Data Source
/// 
/// Handles local storage operations for error logs:
/// - Save error logs to local database
/// - Retrieve error logs from local database
/// - Delete error logs from local database
/// - Sync queue management
class ErrorLogLocalDataSource {
  Box get _box => LocalDatabase.getBox(HiveBoxes.errorLogs);
  Box get _draftsBox => LocalDatabase.getBox(HiveBoxes.drafts);
  Box get _syncQueueBox => LocalDatabase.getBox(HiveBoxes.syncQueue);

  /// Save error log to local database
  Future<void> saveErrorLog(ErrorLogModel errorLog) async {
    await _box.put(errorLog.id, errorLog.toJson());
  }

  /// Get error log by ID from local database
  Future<ErrorLogModel?> getErrorLog(String id) async {
    final data = _box.get(id);
    if (data == null) return null;
    return ErrorLogModel.fromJson(Map<String, dynamic>.from(data));
  }

  /// Get all error logs from local database
  Future<List<ErrorLogModel>> getAllErrorLogs() async {
    final allData = _box.values.toList();
    return allData
        .map((data) => ErrorLogModel.fromJson(
              Map<String, dynamic>.from(data),
            ))
        .toList();
  }

  /// Delete error log from local database
  Future<void> deleteErrorLog(String id) async {
    await _box.delete(id);
  }

  /// Save draft error log
  Future<void> saveDraft(ErrorLogModel draft) async {
    await _draftsBox.put(draft.id, draft.toJson());
  }

  /// Get draft by ID
  Future<ErrorLogModel?> getDraft(String id) async {
    final data = _draftsBox.get(id);
    if (data == null) return null;
    return ErrorLogModel.fromJson(Map<String, dynamic>.from(data));
  }

  /// Get all drafts
  Future<List<ErrorLogModel>> getAllDrafts() async {
    final allData = _draftsBox.values.toList();
    return allData
        .map((data) => ErrorLogModel.fromJson(
              Map<String, dynamic>.from(data),
            ))
        .toList();
  }

  /// Delete draft
  Future<void> deleteDraft(String id) async {
    await _draftsBox.delete(id);
  }

  /// Add to sync queue
  Future<void> addToSyncQueue(String id, Map<String, dynamic> data) async {
    await _syncQueueBox.put(id, data);
  }

  /// Get sync queue items
  Future<List<Map<String, dynamic>>> getSyncQueue() async {
    return _syncQueueBox.values
        .map((data) => Map<String, dynamic>.from(data))
        .toList();
  }

  /// Remove from sync queue
  Future<void> removeFromSyncQueue(String id) async {
    await _syncQueueBox.delete(id);
  }

  /// Clear all local data
  Future<void> clearAll() async {
    await _box.clear();
    await _draftsBox.clear();
    await _syncQueueBox.clear();
  }
}
