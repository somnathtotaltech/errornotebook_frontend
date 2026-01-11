import 'package:json_annotation/json_annotation.dart';

import '../../core/utils/constants.dart';

part 'error_log_model.g.dart';

/// Error Log Model
/// 
/// Represents an error log entry with question, mistake details, and solution
/// Matches backend API ErrorLog model structure
@JsonSerializable()
class ErrorLogModel {
  final String id;
  final String? questionText;
  final String? questionImageUrl;
  final Subject subject;
  final String chapter;
  final MistakeCategory mistakeCategory;
  final String correctOption;
  final String mistakeDescription;
  final String? solutionExplanation;
  final String? solutionFileUrl;
  final int attemptCount;
  final bool isMarkedForRevision;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<AttemptHistory>? attemptHistory;

  const ErrorLogModel({
    required this.id,
    this.questionText,
    this.questionImageUrl,
    required this.subject,
    required this.chapter,
    required this.mistakeCategory,
    required this.correctOption,
    required this.mistakeDescription,
    this.solutionExplanation,
    this.solutionFileUrl,
    this.attemptCount = 0,
    this.isMarkedForRevision = false,
    required this.createdAt,
    required this.updatedAt,
    this.attemptHistory,
  });

  /// Create ErrorLogModel from JSON
  factory ErrorLogModel.fromJson(Map<String, dynamic> json) {
    return ErrorLogModel(
      id: json['id'] as String? ?? '',
      questionText: json['questionText'] as String?,
      questionImageUrl: json['questionImageUrl'] as String?,
      subject: Subject.fromString(json['subject'] as String? ?? '') ?? Subject.biology,
      chapter: json['chapter'] as String? ?? '',
      mistakeCategory: MistakeCategory.fromString(
            json['mistakeCategory'] as String? ?? '',
          ) ??
          MistakeCategory.conceptualError,
      correctOption: json['correctOption'] as String? ?? '',
      mistakeDescription: json['mistakeDescription'] as String? ?? '',
      solutionExplanation: json['solutionExplanation'] as String?,
      solutionFileUrl: json['solutionFileUrl'] as String?,
      attemptCount: json['attemptCount'] as int? ?? 0,
      isMarkedForRevision: json['isMarkedForRevision'] as bool? ?? false,
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'] as String)
          : DateTime.now(),
      updatedAt: json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'] as String)
          : DateTime.now(),
      attemptHistory: json['attemptHistory'] != null
          ? (json['attemptHistory'] as List<dynamic>)
              .map((e) => AttemptHistory.fromJson(e as Map<String, dynamic>))
              .toList()
          : null,
    );
  }

  /// Convert ErrorLogModel to JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'questionText': questionText,
      'questionImageUrl': questionImageUrl,
      'subject': subject.value,
      'chapter': chapter,
      'mistakeCategory': mistakeCategory.value,
      'correctOption': correctOption,
      'mistakeDescription': mistakeDescription,
      'solutionExplanation': solutionExplanation,
      'solutionFileUrl': solutionFileUrl,
      'attemptCount': attemptCount,
      'isMarkedForRevision': isMarkedForRevision,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'attemptHistory': attemptHistory?.map((e) => e.toJson()).toList(),
    };
  }

  /// Create a copy with updated fields
  ErrorLogModel copyWith({
    String? id,
    String? questionText,
    String? questionImageUrl,
    Subject? subject,
    String? chapter,
    MistakeCategory? mistakeCategory,
    String? correctOption,
    String? mistakeDescription,
    String? solutionExplanation,
    String? solutionFileUrl,
    int? attemptCount,
    bool? isMarkedForRevision,
    DateTime? createdAt,
    DateTime? updatedAt,
    List<AttemptHistory>? attemptHistory,
  }) {
    return ErrorLogModel(
      id: id ?? this.id,
      questionText: questionText ?? this.questionText,
      questionImageUrl: questionImageUrl ?? this.questionImageUrl,
      subject: subject ?? this.subject,
      chapter: chapter ?? this.chapter,
      mistakeCategory: mistakeCategory ?? this.mistakeCategory,
      correctOption: correctOption ?? this.correctOption,
      mistakeDescription: mistakeDescription ?? this.mistakeDescription,
      solutionExplanation: solutionExplanation ?? this.solutionExplanation,
      solutionFileUrl: solutionFileUrl ?? this.solutionFileUrl,
      attemptCount: attemptCount ?? this.attemptCount,
      isMarkedForRevision: isMarkedForRevision ?? this.isMarkedForRevision,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      attemptHistory: attemptHistory ?? this.attemptHistory,
    );
  }
}

/// Attempt History Model
/// 
/// Represents a single attempt on an error log question
@JsonSerializable()
class AttemptHistory {
  final String id;
  final AttemptStatus status;
  final String? selectedAnswer;
  final bool isCorrect;
  final DateTime attemptedAt;

  const AttemptHistory({
    required this.id,
    required this.status,
    this.selectedAnswer,
    required this.isCorrect,
    required this.attemptedAt,
  });

  factory AttemptHistory.fromJson(Map<String, dynamic> json) {
    return AttemptHistory(
      id: json['id'] as String? ?? '',
      status: AttemptStatus.fromString(json['status'] as String? ?? '') ??
          AttemptStatus.incorrect,
      selectedAnswer: json['selectedAnswer'] as String?,
      isCorrect: json['isCorrect'] as bool? ?? false,
      attemptedAt: json['attemptedAt'] != null
          ? DateTime.parse(json['attemptedAt'] as String)
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'status': status.value,
      'selectedAnswer': selectedAnswer,
      'isCorrect': isCorrect,
      'attemptedAt': attemptedAt.toIso8601String(),
    };
  }
}
