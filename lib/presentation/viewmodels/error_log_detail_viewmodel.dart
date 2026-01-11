import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/error_log_model.dart';
import '../../data/repositories/error_log_repository.dart';

/// Error Log Detail State
/// 
/// Manages state for error log detail screen:
/// - Loading state
/// - Error log data
/// - Error messages
class ErrorLogDetailState {
  final bool isLoading;
  final ErrorLogModel? errorLog;
  final String? error;

  const ErrorLogDetailState({
    this.isLoading = false,
    this.errorLog,
    this.error,
  });

  ErrorLogDetailState copyWith({
    bool? isLoading,
    ErrorLogModel? errorLog,
    String? error,
  }) {
    return ErrorLogDetailState(
      isLoading: isLoading ?? this.isLoading,
      errorLog: errorLog ?? this.errorLog,
      error: error,
    );
  }
}

/// Error Log Detail ViewModel Provider
final errorLogDetailViewModelProvider =
    StateNotifierProvider.family<ErrorLogDetailViewModel, ErrorLogDetailState, String>(
  (ref, errorLogId) {
    final repository = ref.watch(errorLogRepositoryProvider);
    return ErrorLogDetailViewModel(repository, errorLogId);
  },
);

/// Error Log Detail ViewModel
/// 
/// Manages error log detail screen state:
/// - Load error log by ID
/// - Delete error log
/// - Toggle mark for revision
/// - Error handling
class ErrorLogDetailViewModel extends StateNotifier<ErrorLogDetailState> {
  final ErrorLogRepository _repository;
  final String _errorLogId;

  ErrorLogDetailViewModel(this._repository, this._errorLogId)
      : super(const ErrorLogDetailState()) {
    // Load error log when ViewModel is created
    loadErrorLog();
  }

  /// Load error log by ID
  /// 
  /// Fetches error log from repository (with offline support)
  Future<void> loadErrorLog() async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final errorLog = await _repository.getErrorLog(_errorLogId);

      if (errorLog == null) {
        state = state.copyWith(
          isLoading: false,
          error: 'Error log not found',
        );
        return;
      }

      state = state.copyWith(
        isLoading: false,
        errorLog: errorLog,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to load error log. Please try again.',
      );
    }
  }

  /// Delete error log
  /// 
  /// Deletes error log and returns success status
  /// Returns true if deletion was successful, false otherwise
  Future<bool> deleteErrorLog() async {
    try {
      await _repository.deleteErrorLog(_errorLogId);
      return true;
    } catch (e) {
      state = state.copyWith(
        error: 'Failed to delete error log. Please try again.',
      );
      return false;
    }
  }

  /// Toggle mark for revision
  /// 
  /// Updates the isMarkedForRevision flag
  Future<bool> toggleMarkForRevision() async {
    final currentErrorLog = state.errorLog;
    if (currentErrorLog == null) return false;

    try {
      final updated = await _repository.updateErrorLogJson(
        _errorLogId,
        {
          'isMarkedForRevision': !currentErrorLog.isMarkedForRevision,
        },
      );

      state = state.copyWith(errorLog: updated);
      return true;
    } catch (e) {
      state = state.copyWith(
        error: 'Failed to update error log. Please try again.',
      );
      return false;
    }
  }

  /// Refresh error log
  /// 
  /// Reloads error log from server
  Future<void> refresh() async {
    await loadErrorLog();
  }

  /// Clear error
  /// 
  /// Clears error message from state
  void clearError() {
    state = state.copyWith(error: null);
  }
}
