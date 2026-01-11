/// Application-wide constants
/// 
/// Contains:
/// - Enums for subjects, mistake categories, etc.
/// - Status codes and types
/// - UI constants
library constants;

/// NEET Subjects
enum Subject {
  biology('BIOLOGY', 'Biology'),
  physics('PHYSICS', 'Physics'),
  chemistry('CHEMISTRY', 'Chemistry');

  final String value;
  final String displayName;
  
  const Subject(this.value, this.displayName);
  
  static Subject? fromString(String value) {
    return Subject.values.firstWhere(
      (subject) => subject.value == value,
      orElse: () => Subject.biology,
    );
  }
}

/// Mistake Categories
enum MistakeCategory {
  conceptualError('CONCEPTUAL_ERROR', 'Conceptual Error', 
    'Incomplete or incorrect understanding of a concept.'),
  sillyMistake('SILLY_MISTAKE', 'Silly Mistake',
    'Misreading the question, calculation errors, or selecting the wrong option.'),
  timeManagementIssue('TIME_MANAGEMENT_ISSUE', 'Time Management Issue',
    'Rushing through questions or running out of time.'),
  knowledgeGap('KNOWLEDGE_GAP', 'Knowledge Gap',
    'Topics that were not studied or forgotten.');

  final String value;
  final String displayName;
  final String description;
  
  const MistakeCategory(this.value, this.displayName, this.description);
  
  static MistakeCategory? fromString(String value) {
    return MistakeCategory.values.firstWhere(
      (category) => category.value == value,
      orElse: () => MistakeCategory.conceptualError,
    );
  }
}

/// Practice Session Types
enum SessionType {
  practice('PRACTICE', 'Practice'),
  revision('REVISION', 'Revision');

  final String value;
  final String displayName;
  
  const SessionType(this.value, this.displayName);
  
  static SessionType? fromString(String value) {
    return SessionType.values.firstWhere(
      (type) => type.value == value,
      orElse: () => SessionType.practice,
    );
  }
}

/// Practice Session Status
enum SessionStatus {
  inProgress('IN_PROGRESS', 'In Progress'),
  completed('COMPLETED', 'Completed'),
  abandoned('ABANDONED', 'Abandoned');

  final String value;
  final String displayName;
  
  const SessionStatus(this.value, this.displayName);
  
  static SessionStatus? fromString(String value) {
    return SessionStatus.values.firstWhere(
      (status) => status.value == value,
      orElse: () => SessionStatus.inProgress,
    );
  }
}

/// Attempt Status
enum AttemptStatus {
  solvedCorrectly('SOLVED_CORRECTLY', 'Solved Correctly'),
  unableToSolve('UNABLE_TO_SOLVE', 'Unable to Solve'),
  incorrect('INCORRECT', 'Incorrect');

  final String value;
  final String displayName;
  
  const AttemptStatus(this.value, this.displayName);
  
  static AttemptStatus? fromString(String value) {
    return AttemptStatus.values.firstWhere(
      (status) => status.value == value,
      orElse: () => AttemptStatus.incorrect,
    );
  }
}

/// Attempt Count Filter
enum AttemptCountFilter {
  neverAttempted('NEVER_ATTEMPTED', 'Never Attempted'),
  attemptedOnce('ATTEMPTED_ONCE', 'Attempted Once'),
  attemptedMultiple('ATTEMPTED_MULTIPLE', 'Attempted Multiple');

  final String value;
  final String displayName;
  
  const AttemptCountFilter(this.value, this.displayName);
  
  static AttemptCountFilter? fromString(String value) {
    return AttemptCountFilter.values.firstWhere(
      (filter) => filter.value == value,
      orElse: () => AttemptCountFilter.neverAttempted,
    );
  }
}

/// Answer Options
enum AnswerOption {
  a('A'),
  b('B'),
  c('C'),
  d('D');

  final String value;
  
  const AnswerOption(this.value);
  
  static AnswerOption? fromString(String value) {
    return AnswerOption.values.firstWhere(
      (option) => option.value == value.toUpperCase(),
      orElse: () => AnswerOption.a,
    );
  }
}

/// User Roles
enum UserRole {
  student('STUDENT', 'Student'),
  admin('ADMIN', 'Admin');

  final String value;
  final String displayName;
  
  const UserRole(this.value, this.displayName);
  
  static UserRole? fromString(String value) {
    return UserRole.values.firstWhere(
      (role) => role.value == value,
      orElse: () => UserRole.student,
    );
  }
}

/// UI Constants
class UIConstants {
  // Spacing
  static const double paddingSmall = 8.0;
  static const double paddingMedium = 16.0;
  static const double paddingLarge = 24.0;
  static const double paddingXLarge = 32.0;
  
  // Border Radius
  static const double radiusSmall = 4.0;
  static const double radiusMedium = 8.0;
  static const double radiusLarge = 12.0;
  static const double radiusXLarge = 16.0;
  
  // Icon Sizes
  static const double iconSmall = 16.0;
  static const double iconMedium = 24.0;
  static const double iconLarge = 32.0;
  static const double iconXLarge = 48.0;
  
  // Animation Durations
  static const Duration animationShort = Duration(milliseconds: 200);
  static const Duration animationMedium = Duration(milliseconds: 300);
  static const Duration animationLong = Duration(milliseconds: 500);
  
  // Debounce Duration
  static const Duration debounceDuration = Duration(milliseconds: 500);
}

/// Storage Keys
class StorageKeys {
  static const String accessToken = 'access_token';
  static const String refreshToken = 'refresh_token';
  static const String userProfile = 'user_profile';
  static const String themeMode = 'theme_mode';
  static const String language = 'language';
  static const String lastSyncTime = 'last_sync_time';
}

/// Hive Box Names
class HiveBoxes {
  static const String errorLogs = 'error_logs';
  static const String practiceSessions = 'practice_sessions';
  static const String userProfile = 'user_profile';
  static const String analytics = 'analytics';
  static const String drafts = 'drafts';
  static const String syncQueue = 'sync_queue';
}
