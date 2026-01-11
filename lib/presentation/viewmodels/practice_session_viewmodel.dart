import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/constants.dart';
import '../../data/models/practice_session_model.dart';
import '../../data/repositories/practice_session_repository.dart';
import '../../data/datasources/remote/practice_session_api_service.dart';

/// Practice Session ViewModel Provider
final practiceSessionViewModelProvider =
    StateNotifierProvider<PracticeSessionViewModel, PracticeSessionState>(
  (ref) {
    final repository = ref.watch(practiceSessionRepositoryProvider);
    return PracticeSessionViewModel(repository);
  },
);

/// Practice Session State
class PracticeSessionState {
  final PracticeSessionModel? currentSession;
  final List<PracticeSessionModel> sessions;
  final bool isLoading;
  final String? error;
  final bool isSubmittingAttempt;
  final AttemptResponse? lastAttempt;

  const PracticeSessionState({
    this.currentSession,
    this.sessions = const [],
    this.isLoading = false,
    this.error,
    this.isSubmittingAttempt = false,
    this.lastAttempt,
  });

  PracticeSessionState copyWith({
    PracticeSessionModel? currentSession,
    List<PracticeSessionModel>? sessions,
    bool? isLoading,
    String? error,
    bool? isSubmittingAttempt,
    AttemptResponse? lastAttempt,
    bool clearError = false,
    bool clearLastAttempt = false,
  }) {
    return PracticeSessionState(
      currentSession: currentSession ?? this.currentSession,
      sessions: sessions ?? this.sessions,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
      isSubmittingAttempt: isSubmittingAttempt ?? this.isSubmittingAttempt,
      lastAttempt: clearLastAttempt ? null : (lastAttempt ?? this.lastAttempt),
    );
  }
}

/// Practice Session ViewModel
/// 
/// Handles:
/// - Creating practice sessions
/// - Loading session details
/// - Submitting attempts
/// - Updating progress
/// - Completing sessions
/// - Managing session state
class PracticeSessionViewModel extends StateNotifier<PracticeSessionState> {
  final PracticeSessionRepository _repository;

  PracticeSessionViewModel(this._repository)
      : super(const PracticeSessionState());

  /// Create a new practice session
  /// 
  /// **Parameters:**
  /// - `sessionType`: PRACTICE | REVISION
  /// - `filters`: SessionFilters with filter criteria
  /// 
  /// **Returns:** Created session on success
  /// 
  /// **Example:**
  /// ```dart
  /// await viewModel.createSession(
  ///   sessionType: SessionType.practice,
  ///   filters: SessionFilters(
  ///     numberOfQuestions: 20,
  ///     subjects: ['BIOLOGY'],
  ///   ),
  /// );
  /// ```
  Future<PracticeSessionModel?> createSession({
    required SessionType sessionType,
    required SessionFilters filters,
  }) async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final session = await _repository.createSession(
        sessionType: sessionType,
        filters: filters,
      );

      print('✅ ViewModel received session: ${session.id}');

      state = state.copyWith(
        currentSession: session,
        isLoading: false,
        clearError: true,
      );

      return session;
    } catch (e) {
      final errorMessage = e.toString().replaceFirst('Exception: ', '');
      state = state.copyWith(
        isLoading: false,
        error: errorMessage,
      );
      return null;
    }
  }

  /// Load practice session by ID
  /// 
  /// **Parameters:**
  /// - `id`: Session ID
  /// 
  /// **Returns:** Session on success, null on error
  /// 
  /// **Example:**
  /// ```dart
  /// await viewModel.loadSession('session-uuid');
  /// ```
  Future<PracticeSessionModel?> loadSession(String id) async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final session = await _repository.getSession(id);

      if (session == null) {
        state = state.copyWith(
          isLoading: false,
          error: 'Session not found',
        );
        return null;
      }

      state = state.copyWith(
        currentSession: session,
        isLoading: false,
        clearError: true,
      );

      return session;
    } catch (e) {
      final errorMessage = e.toString().replaceFirst('Exception: ', '');
      state = state.copyWith(
        isLoading: false,
        error: errorMessage,
      );
      return null;
    }
  }

  /// Submit answer for a question
  /// 
  /// **Parameters:**
  /// - `questionId`: Question ID
  /// - `selectedAnswer`: Selected answer option (A, B, C, D) - optional
  /// - `status`: SOLVED_CORRECTLY | UNABLE_TO_SOLVE | INCORRECT
  /// - `notes`: User notes (optional)
  /// - `timeSpent`: Time spent in seconds (optional)
  /// 
  /// **Returns:** AttemptResponse on success, null on error
  /// 
  /// **Example:**
  /// ```dart
  /// await viewModel.submitAttempt(
  ///   questionId: 'question-uuid',
  ///   selectedAnswer: 'A',
  ///   status: AttemptStatus.solvedCorrectly,
  /// );
  /// ```
  Future<AttemptResponse?> submitAttempt({
    required String questionId,
    String? selectedAnswer,
    required AttemptStatus status,
    String? notes,
    int? timeSpent,
  }) async {
    final session = state.currentSession;
    if (session == null) {
      state = state.copyWith(error: 'No active session');
      return null;
    }

    state = state.copyWith(isSubmittingAttempt: true, error: null);

    try {
      final attempt = await _repository.submitAttempt(
        sessionId: session.id,
        questionId: questionId,
        selectedAnswer: selectedAnswer,
        status: status,
        notes: notes,
        timeSpent: timeSpent,
      );

      // Reload session to get updated attempts
      final updatedSession = await _repository.getSession(session.id);
      if (updatedSession != null) {
        state = state.copyWith(
          currentSession: updatedSession,
          isSubmittingAttempt: false,
          lastAttempt: attempt,
          clearError: true,
        );
      } else {
        state = state.copyWith(
          isSubmittingAttempt: false,
          lastAttempt: attempt,
          clearError: true,
        );
      }

      return attempt;
    } catch (e) {
      final errorMessage = e.toString().replaceFirst('Exception: ', '');
      state = state.copyWith(
        isSubmittingAttempt: false,
        error: errorMessage,
      );
      return null;
    }
  }

  /// Update current question index (for navigation)
  /// 
  /// **Parameters:**
  /// - `currentQuestionIndex`: New current question index (0-based)
  /// 
  /// **Example:**
  /// ```dart
  /// await viewModel.updateProgress(5);
  /// ```
  Future<void> updateProgress(int currentQuestionIndex) async {
    final session = state.currentSession;
    if (session == null) {
      state = state.copyWith(error: 'No active session');
      return;
    }

    try {
      await _repository.updateProgress(
        id: session.id,
        currentQuestionIndex: currentQuestionIndex,
      );

      // Update local state immediately for better UX
      final updatedSession = session.copyWith(
        currentQuestionIndex: currentQuestionIndex,
      );

      state = state.copyWith(
        currentSession: updatedSession,
        clearError: true,
      );
    } catch (e) {
      final errorMessage = e.toString().replaceFirst('Exception: ', '');
      state = state.copyWith(error: errorMessage);
    }
  }

  /// Complete practice session
  /// 
  /// **Returns:** CompletedSessionResponse on success, null on error
  /// 
  /// **Example:**
  /// ```dart
  /// final completed = await viewModel.completeSession();
  /// if (completed != null) {
  ///   // Navigate to summary screen
  /// }
  /// ```
  Future<CompletedSessionResponse?> completeSession() async {
    final session = state.currentSession;
    if (session == null) {
      state = state.copyWith(error: 'No active session');
      return null;
    }

    state = state.copyWith(isLoading: true, error: null);

    try {
      final completed = await _repository.completeSession(session.id);

      // Reload session to get updated status and summary
      final updatedSession = await _repository.getSession(session.id);
      if (updatedSession != null) {
        state = state.copyWith(
          currentSession: updatedSession,
          isLoading: false,
          clearError: true,
        );
      } else {
        state = state.copyWith(
          isLoading: false,
          clearError: true,
        );
      }

      return completed;
    } catch (e) {
      final errorMessage = e.toString().replaceFirst('Exception: ', '');
      state = state.copyWith(
        isLoading: false,
        error: errorMessage,
      );
      return null;
    }
  }

  /// Load user's practice sessions
  /// 
  /// **Parameters:**
  /// - `status`: Filter by status (optional)
  /// - `sessionType`: Filter by session type (optional)
  /// - `page`: Page number (default: 1)
  /// - `limit`: Items per page (default: 20)
  /// 
  /// **Example:**
  /// ```dart
  /// await viewModel.loadUserSessions(
  ///   status: SessionStatus.inProgress,
  /// );
  /// ```
  Future<void> loadUserSessions({
    SessionStatus? status,
    SessionType? sessionType,
    int page = 1,
    int limit = 20,
  }) async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final result = await _repository.getUserSessions(
        status: status,
        sessionType: sessionType,
        page: page,
        limit: limit,
      );

      state = state.copyWith(
        sessions: result.sessions,
        isLoading: false,
        clearError: true,
      );
    } catch (e) {
      final errorMessage = e.toString().replaceFirst('Exception: ', '');
      state = state.copyWith(
        isLoading: false,
        error: errorMessage,
      );
    }
  }

  /// Get in-progress sessions (for resume functionality)
  /// 
  /// **Returns:** List of in-progress sessions
  /// 
  /// **Example:**
  /// ```dart
  /// final inProgress = await viewModel.getInProgressSessions();
  /// ```
  Future<List<PracticeSessionModel>> getInProgressSessions() async {
    try {
      return await _repository.getInProgressSessions();
    } catch (e) {
      state = state.copyWith(
        error: 'Failed to load in-progress sessions',
      );
      return [];
    }
  }

  /// Clear current session
  /// 
  /// Clears the current session from state
  void clearCurrentSession() {
    state = state.copyWith(
      currentSession: null,
      lastAttempt: null,
      clearLastAttempt: true,
      clearError: true,
    );
  }

  /// Clear error
  /// 
  /// Clears the error message from state
  void clearError() {
    state = state.copyWith(clearError: true);
  }

  /// Clear last attempt
  /// 
  /// Clears the last attempt result from state
  void clearLastAttempt() {
    state = state.copyWith(clearLastAttempt: true);
  }
}
