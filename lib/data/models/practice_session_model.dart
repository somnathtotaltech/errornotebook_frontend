import 'package:json_annotation/json_annotation.dart';

import '../../core/utils/constants.dart';
import 'error_log_model.dart';

part 'practice_session_model.g.dart';

/// Safe date parsing helper function
/// 
/// Parses ISO 8601 date strings with error handling
/// Returns fallback or current time if parsing fails
DateTime _parseDate(String? dateString, {DateTime? fallback}) {
  if (dateString == null || dateString.isEmpty) {
    return fallback ?? DateTime.now();
  }
  try {
    return DateTime.parse(dateString);
  } catch (e) {
    return fallback ?? DateTime.now();
  }
}

/// Practice Session Model
/// 
/// Represents a practice or revision session with questions and attempts.
/// Matches backend API PracticeSession model structure.
/// 
/// **Fields:**
/// - `id`: Unique session identifier
/// - `sessionType`: PRACTICE or REVISION
/// - `status`: IN_PROGRESS, COMPLETED, or ABANDONED
/// - `filters`: Filter criteria used to create the session
/// - `totalQuestions`: Total number of questions in session
/// - `currentQuestionIndex`: Current question position (0-based)
/// - `questions`: List of session questions
/// - `attempts`: List of question attempts
/// - `startedAt`: Session start timestamp
/// - `completedAt`: Session completion timestamp (null if not completed)
/// - `summary`: Session summary with statistics (null until completed)
/// 
/// **Usage:**
/// ```dart
/// final session = PracticeSessionModel.fromJson(apiResponse);
/// final progress = session.progressPercentage; // 0.0 to 1.0
/// final isDone = session.isCompleted; // true if status is COMPLETED
/// ```
@JsonSerializable()
class PracticeSessionModel {
  final String id;
  final SessionType sessionType;
  final SessionStatus status;
  final SessionFilters filters;
  final int totalQuestions;
  final int currentQuestionIndex;
  final List<SessionQuestion> questions;
  final List<SessionAttempt> attempts;
  final DateTime startedAt;
  final DateTime? completedAt;
  final SessionSummary? summary;

  const PracticeSessionModel({
    required this.id,
    required this.sessionType,
    required this.status,
    required this.filters,
    required this.totalQuestions,
    required this.currentQuestionIndex,
    required this.questions,
    required this.attempts,
    required this.startedAt,
    this.completedAt,
    this.summary,
  });

  /// Create PracticeSessionModel from JSON
  /// 
  /// Handles null/empty values and malformed dates gracefully
  factory PracticeSessionModel.fromJson(Map<String, dynamic> json) {
    return PracticeSessionModel(
      id: json['id'] as String,
      sessionType: SessionType.fromString(json['sessionType'] as String) ??
          SessionType.practice,
      status: SessionStatus.fromString(json['status'] as String) ??
          SessionStatus.inProgress,
      filters: SessionFilters.fromJson(json['filters'] as Map<String, dynamic>),
      totalQuestions: json['totalQuestions'] as int? ?? 0,
      currentQuestionIndex: json['currentQuestionIndex'] as int? ?? 0,
      questions: (json['questions'] as List<dynamic>?)
              ?.map((e) => SessionQuestion.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      attempts: (json['attempts'] as List<dynamic>?)
              ?.map((e) => SessionAttempt.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      startedAt: _parseDate(json['startedAt'] as String?),
      completedAt: json['completedAt'] != null
          ? _parseDate(json['completedAt'] as String?)
          : null,
      summary: json['summary'] != null
          ? SessionSummary.fromJson(json['summary'] as Map<String, dynamic>)
          : null,
    );
  }

  /// Convert PracticeSessionModel to JSON
  /// 
  /// Serializes all fields to JSON format for API communication
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'sessionType': sessionType.value,
      'status': status.value,
      'filters': filters.toJson(),
      'totalQuestions': totalQuestions,
      'currentQuestionIndex': currentQuestionIndex,
      'questions': questions.map((e) => e.toJson()).toList(),
      'attempts': attempts.map((e) => e.toJson()).toList(),
      'startedAt': startedAt.toIso8601String(),
      'completedAt': completedAt?.toIso8601String(),
      'summary': summary?.toJson(),
    };
  }

  /// Create a copy with updated fields
  /// 
  /// Returns a new instance with specified fields updated
  PracticeSessionModel copyWith({
    String? id,
    SessionType? sessionType,
    SessionStatus? status,
    SessionFilters? filters,
    int? totalQuestions,
    int? currentQuestionIndex,
    List<SessionQuestion>? questions,
    List<SessionAttempt>? attempts,
    DateTime? startedAt,
    DateTime? completedAt,
    SessionSummary? summary,
  }) {
    return PracticeSessionModel(
      id: id ?? this.id,
      sessionType: sessionType ?? this.sessionType,
      status: status ?? this.status,
      filters: filters ?? this.filters,
      totalQuestions: totalQuestions ?? this.totalQuestions,
      currentQuestionIndex: currentQuestionIndex ?? this.currentQuestionIndex,
      questions: questions ?? this.questions,
      attempts: attempts ?? this.attempts,
      startedAt: startedAt ?? this.startedAt,
      completedAt: completedAt ?? this.completedAt,
      summary: summary ?? this.summary,
    );
  }

  /// Get progress percentage (0.0 to 1.0)
  /// 
  /// Returns the completion percentage based on current question index
  double get progressPercentage {
    if (totalQuestions == 0) return 0.0;
    return (currentQuestionIndex + 1) / totalQuestions;
  }

  /// Check if session is completed
  /// 
  /// Returns true if status is COMPLETED
  bool get isCompleted => status == SessionStatus.completed;

  /// Check if session is in progress
  /// 
  /// Returns true if status is IN_PROGRESS
  bool get isInProgress => status == SessionStatus.inProgress;

  /// Check if session is abandoned
  /// 
  /// Returns true if status is ABANDONED
  bool get isAbandoned => status == SessionStatus.abandoned;
}

/// Session Filters Model
/// 
/// Represents filter criteria used to create a practice session.
/// Matches backend API SessionFilters structure.
/// 
/// **Fields:**
/// - `numberOfQuestions`: Number of questions to include (5-50)
/// - `subjects`: List of subject filters (BIOLOGY, PHYSICS, CHEMISTRY)
/// - `chapters`: List of chapter names to filter by
/// - `mistakeCategories`: List of mistake categories to filter by
/// - `attemptCountFilter`: Filter by attempt count (NEVER_ATTEMPTED, ATTEMPTED_ONCE, ATTEMPTED_MULTIPLE)
@JsonSerializable()
class SessionFilters {
  final int numberOfQuestions;
  final List<String>? subjects;
  final List<String>? chapters;
  final List<String>? mistakeCategories;
  final AttemptCountFilter? attemptCountFilter;

  const SessionFilters({
    required this.numberOfQuestions,
    this.subjects,
    this.chapters,
    this.mistakeCategories,
    this.attemptCountFilter,
  });

  /// Create SessionFilters from JSON
  /// 
  /// Handles null/empty lists and default values
  factory SessionFilters.fromJson(Map<String, dynamic> json) {
    return SessionFilters(
      numberOfQuestions: json['numberOfQuestions'] as int? ?? 20,
      subjects: json['subjects'] != null
          ? (json['subjects'] as List<dynamic>).map((e) => e.toString()).toList()
          : null,
      chapters: json['chapters'] != null
          ? (json['chapters'] as List<dynamic>).map((e) => e.toString()).toList()
          : null,
      mistakeCategories: json['mistakeCategories'] != null
          ? (json['mistakeCategories'] as List<dynamic>)
              .map((e) => e.toString())
              .toList()
          : null,
      attemptCountFilter: json['attemptCountFilter'] != null
          ? AttemptCountFilter.fromString(json['attemptCountFilter'] as String)
          : null,
    );
  }

  /// Convert SessionFilters to JSON
  /// 
  /// Serializes filters for API request
  /// Excludes null values and empty lists to match backend validation requirements
  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{
      'numberOfQuestions': numberOfQuestions,
    };
    
    // Only include non-null, non-empty lists
    if (subjects != null && subjects!.isNotEmpty) {
      json['subjects'] = subjects;
    }
    if (chapters != null && chapters!.isNotEmpty) {
      json['chapters'] = chapters;
    }
    if (mistakeCategories != null && mistakeCategories!.isNotEmpty) {
      json['mistakeCategories'] = mistakeCategories;
    }
    if (attemptCountFilter != null) {
      json['attemptCountFilter'] = attemptCountFilter!.value;
    }
    
    return json;
  }
}

/// Session Question Model
/// 
/// Represents a question within a practice session.
/// Matches backend API SessionQuestion structure.
/// 
/// **Fields:**
/// - `questionId`: Unique identifier for the error log question
/// - `questionText`: Question text (optional if image provided)
/// - `questionImageUrl`: URL to question image (optional if text provided)
/// - `subject`: Subject (BIOLOGY, PHYSICS, CHEMISTRY)
/// - `chapter`: Chapter name
/// - `correctOption`: Correct answer option (A, B, C, D)
/// - `solutionExplanation`: Solution explanation text (optional)
@JsonSerializable()
class SessionQuestion {
  final String questionId;
  final String? questionText;
  final String? questionImageUrl;
  final Subject subject;
  final String chapter;
  final String correctOption;
  final String? solutionExplanation;

  const SessionQuestion({
    required this.questionId,
    this.questionText,
    this.questionImageUrl,
    required this.subject,
    required this.chapter,
    required this.correctOption,
    this.solutionExplanation,
  });

  /// Create SessionQuestion from JSON
  /// 
  /// Handles null values and enum parsing
  factory SessionQuestion.fromJson(Map<String, dynamic> json) {
    return SessionQuestion(
      questionId: json['questionId'] as String,
      questionText: json['questionText'] as String?,
      questionImageUrl: json['questionImageUrl'] as String?,
      subject: Subject.fromString(json['subject'] as String) ?? Subject.biology,
      chapter: json['chapter'] as String,
      correctOption: json['correctOption'] as String,
      solutionExplanation: json['solutionExplanation'] as String?,
    );
  }

  /// Convert SessionQuestion to JSON
  /// 
  /// Serializes question data for API communication
  Map<String, dynamic> toJson() {
    return {
      'questionId': questionId,
      'questionText': questionText,
      'questionImageUrl': questionImageUrl,
      'subject': subject.value,
      'chapter': chapter,
      'correctOption': correctOption,
      'solutionExplanation': solutionExplanation,
    };
  }
}

/// Session Attempt Model
/// 
/// Represents a user's attempt on a question in a practice session.
/// Matches backend API SessionAttempt structure.
/// 
/// **Fields:**
/// - `questionId`: Unique identifier for the question
/// - `status`: Attempt status (SOLVED_CORRECTLY, UNABLE_TO_SOLVE, INCORRECT)
/// - `selectedAnswer`: Selected answer option (A, B, C, D) - optional
/// - `isCorrect`: Whether the attempt was correct
/// - `attemptedAt`: Timestamp when attempt was made
/// - `notes`: User notes for the attempt (optional, for local tracking)
/// - `timeSpent`: Time spent in seconds (optional, for local tracking)
/// - `attemptId`: Server-assigned attempt ID (optional, set after sync)
@JsonSerializable()
class SessionAttempt {
  final String questionId;
  final AttemptStatus status;
  final String? selectedAnswer;
  final bool isCorrect;
  final DateTime attemptedAt;
  final String? notes;
  final int? timeSpent;
  final String? attemptId;

  const SessionAttempt({
    required this.questionId,
    required this.status,
    this.selectedAnswer,
    required this.isCorrect,
    required this.attemptedAt,
    this.notes,
    this.timeSpent,
    this.attemptId,
  });

  /// Create SessionAttempt from JSON
  /// 
  /// Handles null values, enum parsing, and safe date parsing
  factory SessionAttempt.fromJson(Map<String, dynamic> json) {
    return SessionAttempt(
      questionId: json['questionId'] as String,
      status: AttemptStatus.fromString(json['status'] as String) ??
          AttemptStatus.incorrect,
      selectedAnswer: json['selectedAnswer'] as String?,
      isCorrect: json['isCorrect'] as bool? ?? false,
      attemptedAt: _parseDate(json['attemptedAt'] as String?),
      notes: json['notes'] as String?,
      timeSpent: json['timeSpent'] as int?,
      attemptId: json['attemptId'] as String?,
    );
  }

  /// Convert SessionAttempt to JSON
  /// 
  /// Serializes attempt data for API communication
  /// Includes optional fields only if they are not null
  Map<String, dynamic> toJson() {
    return {
      'questionId': questionId,
      'status': status.value,
      if (selectedAnswer != null) 'selectedAnswer': selectedAnswer,
      'isCorrect': isCorrect,
      'attemptedAt': attemptedAt.toIso8601String(),
      if (notes != null) 'notes': notes,
      if (timeSpent != null) 'timeSpent': timeSpent,
      if (attemptId != null) 'attemptId': attemptId,
    };
  }

  /// Create a copy with updated fields
  /// 
  /// Returns a new instance with specified fields updated
  SessionAttempt copyWith({
    String? questionId,
    AttemptStatus? status,
    String? selectedAnswer,
    bool? isCorrect,
    DateTime? attemptedAt,
    String? notes,
    int? timeSpent,
    String? attemptId,
  }) {
    return SessionAttempt(
      questionId: questionId ?? this.questionId,
      status: status ?? this.status,
      selectedAnswer: selectedAnswer ?? this.selectedAnswer,
      isCorrect: isCorrect ?? this.isCorrect,
      attemptedAt: attemptedAt ?? this.attemptedAt,
      notes: notes ?? this.notes,
      timeSpent: timeSpent ?? this.timeSpent,
      attemptId: attemptId ?? this.attemptId,
    );
  }
}

/// Session Summary Model
/// 
/// Represents summary statistics for a completed practice session.
/// Matches backend API SessionSummary structure.
/// 
/// **Fields:**
/// - `totalQuestions`: Total number of questions in session
/// - `attemptedQuestions`: Number of questions attempted
/// - `correctAnswers`: Number of correct answers
/// - `incorrectAnswers`: Number of incorrect answers
/// - `unableToSolve`: Number of questions marked as unable to solve
/// - `accuracy`: Overall accuracy percentage (0.0 to 100.0)
/// - `mistakeCategoryBreakdown`: Map of mistake category to count
/// - `weakQuestions`: List of weak questions that need revision
@JsonSerializable()
class SessionSummary {
  final int totalQuestions;
  final int attemptedQuestions;
  final int correctAnswers;
  final int incorrectAnswers;
  final int unableToSolve;
  final double accuracy;
  final Map<String, int> mistakeCategoryBreakdown;
  final List<WeakQuestion> weakQuestions;

  const SessionSummary({
    required this.totalQuestions,
    required this.attemptedQuestions,
    required this.correctAnswers,
    required this.incorrectAnswers,
    required this.unableToSolve,
    required this.accuracy,
    required this.mistakeCategoryBreakdown,
    required this.weakQuestions,
  });

  /// Create SessionSummary from JSON
  /// 
  /// Handles null values and default values
  factory SessionSummary.fromJson(Map<String, dynamic> json) {
    return SessionSummary(
      totalQuestions: json['totalQuestions'] as int? ?? 0,
      attemptedQuestions: json['attemptedQuestions'] as int? ?? 0,
      correctAnswers: json['correctAnswers'] as int? ?? 0,
      incorrectAnswers: json['incorrectAnswers'] as int? ?? 0,
      unableToSolve: json['unableToSolve'] as int? ?? 0,
      accuracy: (json['accuracy'] as num?)?.toDouble() ?? 0.0,
      mistakeCategoryBreakdown: json['mistakeCategoryBreakdown'] != null
          ? Map<String, int>.from(json['mistakeCategoryBreakdown'] as Map)
          : {},
      weakQuestions: (json['weakQuestions'] as List<dynamic>?)
              ?.map((e) => WeakQuestion.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }

  /// Convert SessionSummary to JSON
  /// 
  /// Serializes summary data for API communication
  Map<String, dynamic> toJson() {
    return {
      'totalQuestions': totalQuestions,
      'attemptedQuestions': attemptedQuestions,
      'correctAnswers': correctAnswers,
      'incorrectAnswers': incorrectAnswers,
      'unableToSolve': unableToSolve,
      'accuracy': accuracy,
      'mistakeCategoryBreakdown': mistakeCategoryBreakdown,
      'weakQuestions': weakQuestions.map((e) => e.toJson()).toList(),
    };
  }

  /// Get formatted accuracy string
  /// 
  /// Returns accuracy as a formatted percentage string (e.g., "72.5%")
  String get accuracyFormatted => '${accuracy.toStringAsFixed(1)}%';
}

/// Weak Question Model
/// 
/// Represents a question identified as weak in the session summary.
/// Matches backend API WeakQuestion structure.
/// 
/// **Fields:**
/// - `questionId`: Unique identifier for the question
/// - `chapter`: Chapter name where the question belongs
/// - `mistakeCategory`: Primary mistake category for this question
@JsonSerializable()
class WeakQuestion {
  final String questionId;
  final String chapter;
  final MistakeCategory mistakeCategory;

  const WeakQuestion({
    required this.questionId,
    required this.chapter,
    required this.mistakeCategory,
  });

  /// Create WeakQuestion from JSON
  /// 
  /// Handles enum parsing with fallback
  factory WeakQuestion.fromJson(Map<String, dynamic> json) {
    return WeakQuestion(
      questionId: json['questionId'] as String,
      chapter: json['chapter'] as String,
      mistakeCategory: MistakeCategory.fromString(
            json['mistakeCategory'] as String,
          ) ??
          MistakeCategory.conceptualError,
    );
  }

  /// Convert WeakQuestion to JSON
  /// 
  /// Serializes weak question data for API communication
  Map<String, dynamic> toJson() {
    return {
      'questionId': questionId,
      'chapter': chapter,
      'mistakeCategory': mistakeCategory.value,
    };
  }
}
