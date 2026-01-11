import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';
import '../../core/network/api_client.dart' as api;
import '../../core/utils/constants.dart';
import '../datasources/local/practice_session_local_datasource.dart';
import '../datasources/remote/error_log_api_service.dart'; // For PaginationInfo
import '../datasources/remote/practice_session_api_service.dart';
import '../models/practice_session_model.dart';

/// Practice Session Repository Provider
final practiceSessionRepositoryProvider =
    Provider<PracticeSessionRepository>((ref) {
  final dio = ref.watch(apiClientProvider);
  final apiService = PracticeSessionApiService(dio);
  final localDataSource = PracticeSessionLocalDataSource();
  return PracticeSessionRepository(apiService, localDataSource);
});

/// Practice Session Repository
/// 
/// Handles:
/// - CRUD operations for practice sessions
/// - Offline support with local caching
/// - Sync queue management for attempts
/// - Session resume functionality
class PracticeSessionRepository {
  final PracticeSessionApiService _apiService;
  final PracticeSessionLocalDataSource _localDataSource;

  PracticeSessionRepository(this._apiService, this._localDataSource);

  /// Create a new practice or revision session
  /// 
  /// **Parameters:**
  /// - `sessionType`: PRACTICE | REVISION
  /// - `filters`: SessionFilters with subject, chapter, mistake category, attempt count, and number of questions
  /// 
  /// **Returns:** Created PracticeSessionModel with questions
  /// 
  /// **Offline Support:** Saves session to local cache on success
  /// 
  /// **Example:**
  /// ```dart
  /// final session = await repository.createSession(
  ///   sessionType: SessionType.practice,
  ///   filters: SessionFilters(
  ///     numberOfQuestions: 20,
  ///     subjects: ['BIOLOGY', 'PHYSICS'],
  ///     chapters: ['Plant Physiology'],
  ///     mistakeCategories: ['CONCEPTUAL_ERROR'],
  ///     attemptCountFilter: AttemptCountFilter.neverAttempted,
  ///   ),
  /// );
  /// ```
  Future<PracticeSessionModel> createSession({
    required SessionType sessionType,
    required SessionFilters filters,
  }) async {
    try {
      final request = CreateSessionRequest(
        sessionType: sessionType.value,
        filters: filters,
      );

      final response = await _apiService.createSession(request.toJson());

      print('📥 Create Session Response - success: ${response.success}, data: ${response.data?.id}');

      if (!response.success || response.data == null) {
        print('❌ Create Session Failed - error: ${response.error?.message}');
        throw Exception(
          response.error?.message ?? 'Failed to create practice session',
        );
      }

      print('✅ Session created: ${response.data!.id}, totalQuestions: ${response.data!.totalQuestions}');

      // Save to local cache
      await _localDataSource.saveSession(response.data!);

      return response.data!;
    } catch (e) {
      // Re-throw API exceptions with proper error message
      if (e is api.ApiException) {
        throw Exception(e.error.message);
      }
      // Handle DioException with error response
      if (e is DioException && e.response?.data != null) {
        final data = e.response!.data;
        if (data is Map<String, dynamic> && data.containsKey('error')) {
          final error = api.ApiError.fromJson(data['error'] as Map<String, dynamic>);
          throw Exception(error.message);
        }
      }
      // Wrap other exceptions
      final errorMessage = e.toString().replaceFirst('Exception: ', '');
      throw Exception(errorMessage.isEmpty 
          ? 'Failed to create practice session' 
          : errorMessage);
    }
  }

  /// Get practice session by ID
  /// 
  /// **Parameters:**
  /// - `id`: Session ID
  /// 
  /// **Returns:** PracticeSessionModel with questions and attempts
  /// 
  /// **Offline Support:** Returns cached session if offline or API fails
  /// 
  /// **Example:**
  /// ```dart
  /// final session = await repository.getSession('session-uuid');
  /// ```
  Future<PracticeSessionModel?> getSession(String id) async {
    try {
      final response = await _apiService.getSession(id);

      if (!response.success || response.data == null) {
        // Try local cache
        return await _localDataSource.getSession(id);
      }

      // Save to local cache
      await _localDataSource.saveSession(response.data!);

      return response.data;
    } catch (e) {
      // Return cached session on error
      return await _localDataSource.getSession(id);
    }
  }

  /// Submit answer for a question in practice session
  /// 
  /// **Parameters:**
  /// - `sessionId`: Session ID
  /// - `questionId`: Question ID
  /// - `selectedAnswer`: Selected answer option (A, B, C, D) - optional
  /// - `status`: SOLVED_CORRECTLY | UNABLE_TO_SOLVE | INCORRECT
  /// - `notes`: User notes (optional, max 1000 chars)
  /// - `timeSpent`: Time spent in seconds (optional)
  /// 
  /// **Returns:** AttemptResponse with solution and correctness
  /// 
  /// **Offline Support:** Queues attempt for sync if offline
  /// 
  /// **Example:**
  /// ```dart
  /// final attempt = await repository.submitAttempt(
  ///   sessionId: 'session-uuid',
  ///   questionId: 'question-uuid',
  ///   selectedAnswer: 'A',
  ///   status: AttemptStatus.solvedCorrectly,
  ///   notes: 'Understood the concept',
  ///   timeSpent: 120,
  /// );
  /// ```
  Future<AttemptResponse> submitAttempt({
    required String sessionId,
    required String questionId,
    String? selectedAnswer,
    required AttemptStatus status,
    String? notes,
    int? timeSpent,
  }) async {
    try {
      final request = SubmitAttemptRequest(
        questionId: questionId,
        selectedAnswer: selectedAnswer,
        status: status.value,
        notes: notes,
        timeSpent: timeSpent,
      );

      final response = await _apiService.submitAttempt(sessionId, request);

      if (!response.success || response.data == null) {
        throw Exception(
          response.error?.message ?? 'Failed to submit attempt',
        );
      }

      // Update local session with new attempt
      final session = await _localDataSource.getSession(sessionId);
      if (session != null) {
        final updatedAttempts = [
          ...session.attempts,
          SessionAttempt(
            questionId: questionId,
            status: status,
            selectedAnswer: selectedAnswer,
            isCorrect: response.data!.isCorrect,
            attemptedAt: response.data!.attemptedAt,
            notes: notes,
            timeSpent: timeSpent,
            attemptId: response.data!.attemptId,
          ),
        ];

        final updatedSession = session.copyWith(
          attempts: updatedAttempts,
        );
        await _localDataSource.saveSession(updatedSession);
      }

      return response.data!;
    } catch (e) {
      // Queue attempt for sync if offline
      await _localDataSource.addAttemptToSyncQueue(
        sessionId,
        {
          'type': 'attempt',
          'sessionId': sessionId,
          'questionId': questionId,
          'selectedAnswer': selectedAnswer,
          'status': status.value,
          'notes': notes,
          'timeSpent': timeSpent,
          'timestamp': DateTime.now().toIso8601String(),
        },
      );

      // If it's a network error, return a local attempt response
      if (e is! api.ApiException) {
        return AttemptResponse(
          attemptId: 'local_${DateTime.now().millisecondsSinceEpoch}',
          questionId: questionId,
          selectedAnswer: selectedAnswer,
          status: status.value,
          isCorrect: false, // Will be determined after sync
          correctOption: '', // Will be determined after sync
          attemptedAt: DateTime.now(),
          questionAttemptCount: 0,
        );
      }

      rethrow;
    }
  }

  /// Update current question index (for navigation)
  /// 
  /// **Parameters:**
  /// - `id`: Session ID
  /// - `currentQuestionIndex`: New current question index (0-based)
  /// 
  /// **Returns:** ProgressResponse with updated progress
  /// 
  /// **Offline Support:** Updates local cache even if API fails
  /// 
  /// **Example:**
  /// ```dart
  /// await repository.updateProgress(
  ///   id: 'session-uuid',
  ///   currentQuestionIndex: 5,
  /// );
  /// ```
  Future<ProgressResponse> updateProgress({
    required String id,
    required int currentQuestionIndex,
  }) async {
    try {
      final request = UpdateProgressRequest(
        currentQuestionIndex: currentQuestionIndex,
      );

      final response = await _apiService.updateProgress(id, request);

      if (!response.success || response.data == null) {
        throw Exception(
          response.error?.message ?? 'Failed to update progress',
        );
      }

      // Update local session
      final session = await _localDataSource.getSession(id);
      if (session != null) {
        final updatedSession = session.copyWith(
          currentQuestionIndex: currentQuestionIndex,
        );
        await _localDataSource.saveSession(updatedSession);
      }

      return response.data!;
    } catch (e) {
      // Update local cache even if API fails
      final session = await _localDataSource.getSession(id);
      if (session != null) {
        final updatedSession = session.copyWith(
          currentQuestionIndex: currentQuestionIndex,
        );
        await _localDataSource.saveSession(updatedSession);
      }

      // Return local progress response
      return ProgressResponse(
        currentQuestionIndex: currentQuestionIndex,
        totalQuestions: session?.totalQuestions ?? 0,
      );
    }
  }

  /// Mark session as completed and generate summary
  /// 
  /// **Parameters:**
  /// - `id`: Session ID
  /// 
  /// **Returns:** CompletedSessionResponse with summary statistics
  /// 
  /// **Offline Support:** Updates local cache even if API fails
  /// 
  /// **Example:**
  /// ```dart
  /// final completed = await repository.completeSession('session-uuid');
  /// print('Accuracy: ${completed.summary.accuracy}%');
  /// ```
  Future<CompletedSessionResponse> completeSession(String id) async {
    try {
      final response = await _apiService.completeSession(id);

      if (!response.success || response.data == null) {
        throw Exception(
          response.error?.message ?? 'Failed to complete session',
        );
      }

      // Update local session with completed status and summary
      final session = await _localDataSource.getSession(id);
      if (session != null) {
        final updatedSession = session.copyWith(
          status: SessionStatus.completed,
          completedAt: response.data!.completedAt,
          summary: response.data!.summary,
        );
        await _localDataSource.saveSession(updatedSession);
      }

      return response.data!;
    } catch (e) {
      // Update local cache even if API fails
      final session = await _localDataSource.getSession(id);
      if (session != null) {
        final updatedSession = session.copyWith(
          status: SessionStatus.completed,
          completedAt: DateTime.now(),
        );
        await _localDataSource.saveSession(updatedSession);
      }

      // If it's a network error, create a local summary
      if (e is! api.ApiException && session != null) {
        // Calculate basic summary from local attempts
        final attempts = session.attempts;
        final correctCount = attempts.where((a) => a.isCorrect).length;
        final totalAttempted = attempts.length;
        final accuracy = totalAttempted > 0
            ? (correctCount / totalAttempted) * 100.0
            : 0.0;

        final summary = SessionSummary(
          totalQuestions: session.totalQuestions,
          attemptedQuestions: totalAttempted,
          correctAnswers: correctCount,
          incorrectAnswers: attempts
              .where((a) => a.status == AttemptStatus.incorrect)
              .length,
          unableToSolve: attempts
              .where((a) => a.status == AttemptStatus.unableToSolve)
              .length,
          accuracy: accuracy,
          mistakeCategoryBreakdown: {},
          weakQuestions: [],
        );

        return CompletedSessionResponse(
          sessionId: id,
          status: SessionStatus.completed.value,
          summary: summary,
          completedAt: DateTime.now(),
        );
      }

      rethrow;
    }
  }

  /// Get user's practice sessions with optional filtering
  /// 
  /// **Parameters:**
  /// - `status`: IN_PROGRESS | COMPLETED | ABANDONED (optional)
  /// - `sessionType`: PRACTICE | REVISION (optional)
  /// - `page`: Page number (default: 1)
  /// - `limit`: Items per page (default: 20)
  /// 
  /// **Returns:** PracticeSessionListResult with paginated sessions
  /// 
  /// **Offline Support:** Returns cached sessions if offline
  /// 
  /// **Example:**
  /// ```dart
  /// final result = await repository.getUserSessions(
  ///   status: SessionStatus.inProgress,
  ///   page: 1,
  ///   limit: 20,
  /// );
  /// ```
  Future<PracticeSessionListResult> getUserSessions({
    SessionStatus? status,
    SessionType? sessionType,
    int page = 1,
    int limit = 20,
  }) async {
    try {
      final response = await _apiService.getSessions(
        status: status?.value,
        sessionType: sessionType?.value,
        page: page,
        limit: limit,
      );

      if (!response.success || response.data == null) {
        // Return cached sessions
        final cachedSessions = await _localDataSource.getAllSessions();
        return PracticeSessionListResult(
          sessions: cachedSessions,
          pagination: PaginationInfo(
            currentPage: 1,
            totalPages: 1,
            totalItems: cachedSessions.length,
            itemsPerPage: cachedSessions.length,
            hasNextPage: false,
            hasPreviousPage: false,
          ),
        );
      }

      // Save sessions to local cache
      for (final sessionSummary in response.data!.sessions) {
        // Try to get full session details
        try {
          final fullSession = await getSession(sessionSummary.id);
          if (fullSession != null) {
            await _localDataSource.saveSession(fullSession);
          }
        } catch (e) {
          // Continue if individual session fetch fails
        }
      }

      // Convert summaries to full sessions from cache
      final sessions = <PracticeSessionModel>[];
      for (final summary in response.data!.sessions) {
        final session = await _localDataSource.getSession(summary.id);
        if (session != null) {
          sessions.add(session);
        }
      }

      return PracticeSessionListResult(
        sessions: sessions,
        pagination: response.data!.pagination,
      );
    } catch (e) {
      // Return cached sessions on error
      final cachedSessions = await _localDataSource.getAllSessions();
      return PracticeSessionListResult(
        sessions: cachedSessions,
        pagination: PaginationInfo(
          currentPage: 1,
          totalPages: 1,
          totalItems: cachedSessions.length,
          itemsPerPage: cachedSessions.length,
          hasNextPage: false,
          hasPreviousPage: false,
        ),
      );
    }
  }

  /// Get in-progress sessions (for resume functionality)
  /// 
  /// **Returns:** List of in-progress practice sessions
  /// 
  /// **Example:**
  /// ```dart
  /// final inProgress = await repository.getInProgressSessions();
  /// if (inProgress.isNotEmpty) {
  ///   // Show resume option
  /// }
  /// ```
  Future<List<PracticeSessionModel>> getInProgressSessions() async {
    final allSessions = await _localDataSource.getAllSessions();
    return allSessions
        .where((session) => session.status == SessionStatus.inProgress)
        .toList();
  }

  /// Get cached sessions (offline)
  /// 
  /// **Returns:** List of all cached practice sessions
  Future<List<PracticeSessionModel>> getCachedSessions() async {
    return await _localDataSource.getAllSessions();
  }

  /// Get queued attempts (for sync)
  /// 
  /// **Returns:** List of queued attempt data
  Future<List<Map<String, dynamic>>> getQueuedAttempts() async {
    return await _localDataSource.getQueuedAttempts();
  }

  /// Clear queued attempts (after successful sync)
  /// 
  /// **Parameters:**
  /// - `attemptKeys`: List of queue keys to remove
  Future<void> clearQueuedAttempts(List<String> attemptKeys) async {
    await _localDataSource.clearQueuedAttempts(attemptKeys);
  }
}

/// Practice Session List Result Model
class PracticeSessionListResult {
  final List<PracticeSessionModel> sessions;
  final PaginationInfo pagination;

  PracticeSessionListResult({
    required this.sessions,
    required this.pagination,
  });
}
