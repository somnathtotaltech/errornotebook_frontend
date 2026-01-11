import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';

import '../../models/practice_session_model.dart';
import '../../../core/network/api_client.dart';
import 'error_log_api_service.dart'; // For PaginationInfo

part 'practice_session_api_service.g.dart';

/// Practice Session API Service
/// 
/// Handles practice session-related API calls:
/// - Create practice session
/// - Get practice session
/// - Submit question attempt
/// - Update session progress
/// - Complete practice session
/// - Get user's practice sessions
@RestApi()
abstract class PracticeSessionApiService {
  factory PracticeSessionApiService(Dio dio, {String baseUrl}) =
      _PracticeSessionApiService;

  /// Create a new practice or revision session
  /// 
  /// Headers: Authorization token
  /// Request: Session type and filters
  /// Response: Created session with questions
  @POST('/practice-sessions')
  Future<ApiResponse<PracticeSessionModel>> createSession(
    @Body() Map<String, dynamic> request,
  );

  /// Get practice session details with progress
  /// 
  /// Headers: Authorization token
  /// Path: Session ID
  /// Response: Session with questions and attempts
  @GET('/practice-sessions/{id}')
  Future<ApiResponse<PracticeSessionModel>> getSession(
    @Path('id') String id,
  );

  /// Submit answer for a question in practice session
  /// 
  /// Headers: Authorization token
  /// Path: Session ID
  /// Request: Question attempt data
  /// 
  /// **Request Fields:**
  /// - `questionId`: string (required) - Question identifier
  /// - `selectedAnswer`: string (optional) - Selected answer option (A, B, C, D)
  /// - `status`: string (required) - SOLVED_CORRECTLY | UNABLE_TO_SOLVE | INCORRECT
  /// - `notes`: string (optional, max 1000 chars) - User notes
  /// - `timeSpent`: integer (optional) - Time spent in seconds
  /// 
  /// Response: Attempt result with solution
  @POST('/practice-sessions/{sessionId}/attempts')
  Future<ApiResponse<AttemptResponse>> submitAttempt(
    @Path('sessionId') String sessionId,
    @Body() SubmitAttemptRequest request,
  );

  /// Update current question index (for navigation)
  /// 
  /// Headers: Authorization token
  /// Path: Session ID
  /// Request: Current question index
  /// Response: Updated progress
  @PUT('/practice-sessions/{id}/progress')
  Future<ApiResponse<ProgressResponse>> updateProgress(
    @Path('id') String id,
    @Body() UpdateProgressRequest request,
  );

  /// Mark session as completed and generate summary
  /// 
  /// Headers: Authorization token
  /// Path: Session ID
  /// Response: Completed session with summary
  @POST('/practice-sessions/{id}/complete')
  Future<ApiResponse<CompletedSessionResponse>> completeSession(
    @Path('id') String id,
  );

  /// List all practice sessions with optional filtering
  /// 
  /// Headers: Authorization token
  /// 
  /// **Query Parameters:**
  /// - `status`: IN_PROGRESS | COMPLETED | ABANDONED (optional) - Filter by session status
  /// - `sessionType`: PRACTICE | REVISION (optional) - Filter by session type
  /// - `page`: integer (default: 1) - Page number for pagination
  /// - `limit`: integer (default: 20) - Items per page
  /// 
  /// Response: Paginated sessions list with pagination info
  @GET('/practice-sessions')
  Future<ApiResponse<PracticeSessionListResponse>> getSessions({
    @Query('status') String? status,
    @Query('sessionType') String? sessionType,
    @Query('page') int? page,
    @Query('limit') int? limit,
  });
}

/// Create Session Request Model
class CreateSessionRequest {
  final String sessionType;
  final SessionFilters filters;

  CreateSessionRequest({
    required this.sessionType,
    required this.filters,
  });

  Map<String, dynamic> toJson() {
    return {
      'sessionType': sessionType,
      'filters': filters.toJson(),
    };
  }
}

/// Submit Attempt Request Model
class SubmitAttemptRequest {
  final String questionId;
  final String? selectedAnswer;
  final String status;
  final String? notes;
  final int? timeSpent;

  SubmitAttemptRequest({
    required this.questionId,
    this.selectedAnswer,
    required this.status,
    this.notes,
    this.timeSpent,
  });

  Map<String, dynamic> toJson() {
    return {
      'questionId': questionId,
      if (selectedAnswer != null) 'selectedAnswer': selectedAnswer,
      'status': status,
      if (notes != null) 'notes': notes,
      if (timeSpent != null) 'timeSpent': timeSpent,
    };
  }
}

/// Attempt Response Model
class AttemptResponse {
  final String attemptId;
  final String questionId;
  final String? selectedAnswer;
  final String status;
  final bool isCorrect;
  final String correctOption;
  final String? solutionExplanation;
  final DateTime attemptedAt;
  final int questionAttemptCount;

  AttemptResponse({
    required this.attemptId,
    required this.questionId,
    this.selectedAnswer,
    required this.status,
    required this.isCorrect,
    required this.correctOption,
    this.solutionExplanation,
    required this.attemptedAt,
    required this.questionAttemptCount,
  });

  factory AttemptResponse.fromJson(Map<String, dynamic> json) {
    return AttemptResponse(
      attemptId: json['attemptId'] as String,
      questionId: json['questionId'] as String,
      selectedAnswer: json['selectedAnswer'] as String?,
      status: json['status'] as String,
      isCorrect: json['isCorrect'] as bool? ?? false,
      correctOption: json['correctOption'] as String,
      solutionExplanation: json['solutionExplanation'] as String?,
      attemptedAt: DateTime.parse(json['attemptedAt'] as String),
      questionAttemptCount: json['questionAttemptCount'] as int? ?? 0,
    );
  }
}

/// Update Progress Request Model
class UpdateProgressRequest {
  final int currentQuestionIndex;

  UpdateProgressRequest({required this.currentQuestionIndex});

  Map<String, dynamic> toJson() {
    return {'currentQuestionIndex': currentQuestionIndex};
  }
}

/// Progress Response Model
class ProgressResponse {
  final int currentQuestionIndex;
  final int totalQuestions;

  ProgressResponse({
    required this.currentQuestionIndex,
    required this.totalQuestions,
  });

  factory ProgressResponse.fromJson(Map<String, dynamic> json) {
    return ProgressResponse(
      currentQuestionIndex: json['currentQuestionIndex'] as int? ?? 0,
      totalQuestions: json['totalQuestions'] as int? ?? 0,
    );
  }
}

/// Completed Session Response Model
class CompletedSessionResponse {
  final String sessionId;
  final String status;
  final SessionSummary summary;
  final DateTime completedAt;

  CompletedSessionResponse({
    required this.sessionId,
    required this.status,
    required this.summary,
    required this.completedAt,
  });

  factory CompletedSessionResponse.fromJson(Map<String, dynamic> json) {
    return CompletedSessionResponse(
      sessionId: json['sessionId'] as String,
      status: json['status'] as String,
      summary: SessionSummary.fromJson(
        json['summary'] as Map<String, dynamic>,
      ),
      completedAt: DateTime.parse(json['completedAt'] as String),
    );
  }
}

/// Practice Session List Response Model
class PracticeSessionListResponse {
  final List<PracticeSessionSummary> sessions;
  final PaginationInfo pagination;

  PracticeSessionListResponse({
    required this.sessions,
    required this.pagination,
  });

  factory PracticeSessionListResponse.fromJson(Map<String, dynamic> json) {
    return PracticeSessionListResponse(
      sessions: (json['sessions'] as List<dynamic>?)
              ?.map((e) => PracticeSessionSummary.fromJson(
                    e as Map<String, dynamic>,
                  ))
              .toList() ??
          [],
      pagination: PaginationInfo.fromJson(
        json['pagination'] as Map<String, dynamic>,
      ),
    );
  }
}

/// Practice Session Summary Model (for list view)
class PracticeSessionSummary {
  final String id;
  final String sessionType;
  final String status;
  final int totalQuestions;
  final DateTime startedAt;
  final DateTime? completedAt;

  PracticeSessionSummary({
    required this.id,
    required this.sessionType,
    required this.status,
    required this.totalQuestions,
    required this.startedAt,
    this.completedAt,
  });

  factory PracticeSessionSummary.fromJson(Map<String, dynamic> json) {
    return PracticeSessionSummary(
      id: json['id'] as String,
      sessionType: json['sessionType'] as String,
      status: json['status'] as String,
      totalQuestions: json['totalQuestions'] as int? ?? 0,
      startedAt: DateTime.parse(json['startedAt'] as String),
      completedAt: json['completedAt'] != null
          ? DateTime.parse(json['completedAt'] as String)
          : null,
    );
  }
}
