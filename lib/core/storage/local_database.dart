import 'package:hive_flutter/hive_flutter.dart';

import '../utils/constants.dart';

/// Local Database Service
/// 
/// Manages:
/// - Hive box initialization
/// - Local data storage
/// - Database operations
class LocalDatabase {
  static bool _initialized = false;

  /// Initialize all Hive boxes
  static Future<void> initialize() async {
    if (_initialized) return;

    // Open all required boxes
    await Future.wait([
      Hive.openBox(HiveBoxes.errorLogs),
      Hive.openBox(HiveBoxes.practiceSessions),
      Hive.openBox(HiveBoxes.userProfile),
      Hive.openBox(HiveBoxes.analytics),
      Hive.openBox(HiveBoxes.drafts),
      Hive.openBox(HiveBoxes.syncQueue),
    ]);

    _initialized = true;
  }

  /// Get a Hive box by name
  static Box getBox(String boxName) {
    if (!_initialized) {
      throw Exception('LocalDatabase not initialized. Call initialize() first.');
    }
    return Hive.box(boxName);
  }

  /// Clear all data from a box
  static Future<void> clearBox(String boxName) async {
    final box = getBox(boxName);
    await box.clear();
  }

  /// Clear all local data
  static Future<void> clearAll() async {
    await Future.wait([
      clearBox(HiveBoxes.errorLogs),
      clearBox(HiveBoxes.practiceSessions),
      clearBox(HiveBoxes.userProfile),
      clearBox(HiveBoxes.analytics),
      clearBox(HiveBoxes.drafts),
      clearBox(HiveBoxes.syncQueue),
    ]);
  }
}
