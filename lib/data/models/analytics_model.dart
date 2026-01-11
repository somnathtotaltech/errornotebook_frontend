import 'package:json_annotation/json_annotation.dart';

import '../../core/utils/constants.dart';

part 'analytics_model.g.dart';

/// Analytics Dashboard Model
/// 
/// Represents comprehensive dashboard statistics
/// Matches backend API Analytics Dashboard response structure
@JsonSerializable()
class AnalyticsDashboardModel {
  final OverviewStatistics overview;
  final Map<String, SubjectPerformance> subjectWisePerformance;
  final Map<String, int> mistakeCategoryDistribution;
  final List<WeakChapter> weakChapters;
  final RecentActivity recentActivity;

  const AnalyticsDashboardModel({
    required this.overview,
    required this.subjectWisePerformance,
    required this.mistakeCategoryDistribution,
    required this.weakChapters,
    required this.recentActivity,
  });

  factory AnalyticsDashboardModel.fromJson(Map<String, dynamic> json) {
    return AnalyticsDashboardModel(
      overview: OverviewStatistics.fromJson(
        json['overview'] as Map<String, dynamic>,
      ),
      subjectWisePerformance: (json['subjectWisePerformance'] as Map<String, dynamic>)
          .map((key, value) => MapEntry(
                key,
                SubjectPerformance.fromJson(value as Map<String, dynamic>),
              )),
      mistakeCategoryDistribution: Map<String, int>.from(
        json['mistakeCategoryDistribution'] as Map,
      ),
      weakChapters: (json['weakChapters'] as List<dynamic>?)
              ?.map((e) => WeakChapter.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      recentActivity: RecentActivity.fromJson(
        json['recentActivity'] as Map<String, dynamic>,
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'overview': overview.toJson(),
      'subjectWisePerformance': subjectWisePerformance
          .map((key, value) => MapEntry(key, value.toJson())),
      'mistakeCategoryDistribution': mistakeCategoryDistribution,
      'weakChapters': weakChapters.map((e) => e.toJson()).toList(),
      'recentActivity': recentActivity.toJson(),
    };
  }
}

/// Overview Statistics Model
@JsonSerializable()
class OverviewStatistics {
  final int totalErrorsLogged;
  final int totalPracticeSessions;
  final int totalQuestionsAttempted;
  final double averageAccuracy;
  final int totalChapters;

  const OverviewStatistics({
    required this.totalErrorsLogged,
    required this.totalPracticeSessions,
    required this.totalQuestionsAttempted,
    required this.averageAccuracy,
    required this.totalChapters,
  });

  factory OverviewStatistics.fromJson(Map<String, dynamic> json) {
    return OverviewStatistics(
      totalErrorsLogged: json['totalErrorsLogged'] as int? ?? 0,
      totalPracticeSessions: json['totalPracticeSessions'] as int? ?? 0,
      totalQuestionsAttempted: json['totalQuestionsAttempted'] as int? ?? 0,
      averageAccuracy: (json['averageAccuracy'] as num?)?.toDouble() ?? 0.0,
      totalChapters: json['totalChapters'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'totalErrorsLogged': totalErrorsLogged,
      'totalPracticeSessions': totalPracticeSessions,
      'totalQuestionsAttempted': totalQuestionsAttempted,
      'averageAccuracy': averageAccuracy,
      'totalChapters': totalChapters,
    };
  }
}

/// Subject Performance Model
@JsonSerializable()
class SubjectPerformance {
  final int totalErrors;
  final int totalAttempts;
  final int correctAnswers;
  final double accuracy;

  const SubjectPerformance({
    required this.totalErrors,
    required this.totalAttempts,
    required this.correctAnswers,
    required this.accuracy,
  });

  factory SubjectPerformance.fromJson(Map<String, dynamic> json) {
    return SubjectPerformance(
      totalErrors: json['totalErrors'] as int? ?? 0,
      totalAttempts: json['totalAttempts'] as int? ?? 0,
      correctAnswers: json['correctAnswers'] as int? ?? 0,
      accuracy: (json['accuracy'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'totalErrors': totalErrors,
      'totalAttempts': totalAttempts,
      'correctAnswers': correctAnswers,
      'accuracy': accuracy,
    };
  }
}

/// Weak Chapter Model
@JsonSerializable()
class WeakChapter {
  final String chapter;
  final Subject subject;
  final int errorCount;
  final double accuracy;

  const WeakChapter({
    required this.chapter,
    required this.subject,
    required this.errorCount,
    required this.accuracy,
  });

  factory WeakChapter.fromJson(Map<String, dynamic> json) {
    return WeakChapter(
      chapter: json['chapter'] as String,
      subject: Subject.fromString(json['subject'] as String) ?? Subject.biology,
      errorCount: json['errorCount'] as int? ?? 0,
      accuracy: (json['accuracy'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'chapter': chapter,
      'subject': subject.value,
      'errorCount': errorCount,
      'accuracy': accuracy,
    };
  }
}

/// Recent Activity Model
@JsonSerializable()
class RecentActivity {
  final DateTime? lastErrorLogged;
  final DateTime? lastPracticeSession;
  final DateTime? lastQuestionPaperGenerated;

  const RecentActivity({
    this.lastErrorLogged,
    this.lastPracticeSession,
    this.lastQuestionPaperGenerated,
  });

  factory RecentActivity.fromJson(Map<String, dynamic> json) {
    return RecentActivity(
      lastErrorLogged: json['lastErrorLogged'] != null
          ? DateTime.parse(json['lastErrorLogged'] as String)
          : null,
      lastPracticeSession: json['lastPracticeSession'] != null
          ? DateTime.parse(json['lastPracticeSession'] as String)
          : null,
      lastQuestionPaperGenerated: json['lastQuestionPaperGenerated'] != null
          ? DateTime.parse(json['lastQuestionPaperGenerated'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'lastErrorLogged': lastErrorLogged?.toIso8601String(),
      'lastPracticeSession': lastPracticeSession?.toIso8601String(),
      'lastQuestionPaperGenerated': lastQuestionPaperGenerated?.toIso8601String(),
    };
  }
}

/// Performance Trends Model
@JsonSerializable()
class PerformanceTrendsModel {
  final List<AccuracyTrendPoint> accuracyTrend;
  final List<ErrorLogTrendPoint> errorLogTrend;
  final double improvementRate;

  const PerformanceTrendsModel({
    required this.accuracyTrend,
    required this.errorLogTrend,
    required this.improvementRate,
  });

  factory PerformanceTrendsModel.fromJson(Map<String, dynamic> json) {
    return PerformanceTrendsModel(
      accuracyTrend: (json['accuracyTrend'] as List<dynamic>?)
              ?.map((e) => AccuracyTrendPoint.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      errorLogTrend: (json['errorLogTrend'] as List<dynamic>?)
              ?.map((e) => ErrorLogTrendPoint.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      improvementRate: (json['improvementRate'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'accuracyTrend': accuracyTrend.map((e) => e.toJson()).toList(),
      'errorLogTrend': errorLogTrend.map((e) => e.toJson()).toList(),
      'improvementRate': improvementRate,
    };
  }
}

/// Accuracy Trend Point Model
@JsonSerializable()
class AccuracyTrendPoint {
  final String period;
  final double accuracy;
  final int attempts;

  const AccuracyTrendPoint({
    required this.period,
    required this.accuracy,
    required this.attempts,
  });

  factory AccuracyTrendPoint.fromJson(Map<String, dynamic> json) {
    return AccuracyTrendPoint(
      period: json['period'] as String,
      accuracy: (json['accuracy'] as num?)?.toDouble() ?? 0.0,
      attempts: json['attempts'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'period': period,
      'accuracy': accuracy,
      'attempts': attempts,
    };
  }
}

/// Error Log Trend Point Model
@JsonSerializable()
class ErrorLogTrendPoint {
  final String period;
  final int errorsLogged;

  const ErrorLogTrendPoint({
    required this.period,
    required this.errorsLogged,
  });

  factory ErrorLogTrendPoint.fromJson(Map<String, dynamic> json) {
    return ErrorLogTrendPoint(
      period: json['period'] as String,
      errorsLogged: json['errorsLogged'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'period': period,
      'errorsLogged': errorsLogged,
    };
  }
}

/// Chapter-Wise Performance Model
@JsonSerializable()
class ChapterWisePerformanceModel {
  final List<ChapterPerformance> chapters;

  const ChapterWisePerformanceModel({
    required this.chapters,
  });

  factory ChapterWisePerformanceModel.fromJson(Map<String, dynamic> json) {
    return ChapterWisePerformanceModel(
      chapters: (json['chapters'] as List<dynamic>?)
              ?.map((e) => ChapterPerformance.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'chapters': chapters.map((e) => e.toJson()).toList(),
    };
  }
}

/// Chapter Performance Model
@JsonSerializable()
class ChapterPerformance {
  final String chapter;
  final Subject subject;
  final int totalErrors;
  final int totalAttempts;
  final int correctAnswers;
  final double accuracy;
  final Map<String, int> mistakeCategoryBreakdown;

  const ChapterPerformance({
    required this.chapter,
    required this.subject,
    required this.totalErrors,
    required this.totalAttempts,
    required this.correctAnswers,
    required this.accuracy,
    required this.mistakeCategoryBreakdown,
  });

  factory ChapterPerformance.fromJson(Map<String, dynamic> json) {
    return ChapterPerformance(
      chapter: json['chapter'] as String,
      subject: Subject.fromString(json['subject'] as String) ?? Subject.biology,
      totalErrors: json['totalErrors'] as int? ?? 0,
      totalAttempts: json['totalAttempts'] as int? ?? 0,
      correctAnswers: json['correctAnswers'] as int? ?? 0,
      accuracy: (json['accuracy'] as num?)?.toDouble() ?? 0.0,
      mistakeCategoryBreakdown: json['mistakeCategoryBreakdown'] != null
          ? Map<String, int>.from(json['mistakeCategoryBreakdown'] as Map)
          : {},
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'chapter': chapter,
      'subject': subject.value,
      'totalErrors': totalErrors,
      'totalAttempts': totalAttempts,
      'correctAnswers': correctAnswers,
      'accuracy': accuracy,
      'mistakeCategoryBreakdown': mistakeCategoryBreakdown,
    };
  }
}
