import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/error_log_model.dart';
import '../../data/repositories/error_log_repository.dart';
import '../../data/datasources/remote/error_log_api_service.dart';
import '../../core/utils/constants.dart';

/// Error Log List State
class ErrorLogListState {
  final bool isLoading;
  final bool isLoadingMore;
  final String? error;
  final List<ErrorLogModel> errorLogs;
  final PaginationInfo? pagination;
  final bool hasMore;
  
  // Filter state
  final String? searchQuery;
  final List<Subject>? selectedSubjects;
  final List<String>? selectedChapters;
  final List<MistakeCategory>? selectedMistakeCategories;
  final AttemptCountFilter? attemptCountFilter;
  final DateTime? startDate;
  final DateTime? endDate;

  const ErrorLogListState({
    this.isLoading = false,
    this.isLoadingMore = false,
    this.error,
    this.errorLogs = const [],
    this.pagination,
    this.hasMore = false,
    this.searchQuery,
    this.selectedSubjects,
    this.selectedChapters,
    this.selectedMistakeCategories,
    this.attemptCountFilter,
    this.startDate,
    this.endDate,
  });

  ErrorLogListState copyWith({
    bool? isLoading,
    bool? isLoadingMore,
    String? error,
    List<ErrorLogModel>? errorLogs,
    PaginationInfo? pagination,
    bool? hasMore,
    String? searchQuery,
    List<Subject>? selectedSubjects,
    List<String>? selectedChapters,
    List<MistakeCategory>? selectedMistakeCategories,
    AttemptCountFilter? attemptCountFilter,
    DateTime? startDate,
    DateTime? endDate,
  }) {
    return ErrorLogListState(
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      error: error,
      errorLogs: errorLogs ?? this.errorLogs,
      pagination: pagination ?? this.pagination,
      hasMore: hasMore ?? this.hasMore,
      searchQuery: searchQuery,
      selectedSubjects: selectedSubjects,
      selectedChapters: selectedChapters,
      selectedMistakeCategories: selectedMistakeCategories,
      attemptCountFilter: attemptCountFilter,
      startDate: startDate,
      endDate: endDate,
    );
  }
}

/// Error Log List ViewModel Provider
final errorLogListViewModelProvider =
    StateNotifierProvider<ErrorLogListViewModel, ErrorLogListState>((ref) {
  final repository = ref.watch(errorLogRepositoryProvider);
  return ErrorLogListViewModel(repository);
});

/// Error Log List ViewModel
/// 
/// Manages error log list state:
/// - Fetch error logs with pagination
/// - Filter and search
/// - Load more
class ErrorLogListViewModel extends StateNotifier<ErrorLogListState> {
  final ErrorLogRepository _repository;
  int _currentPage = 1;

  ErrorLogListViewModel(this._repository) : super(const ErrorLogListState());

  /// Apply filters and reload
  /// 
  /// Updates only provided filters, preserves others
  /// To clear search, pass empty string
  /// To clear lists, pass empty list
  Future<void> applyFilters({
    String? searchQuery,
    List<Subject>? subjects,
    List<String>? chapters,
    List<MistakeCategory>? mistakeCategories,
    AttemptCountFilter? attemptCountFilter,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    // Create new state, only updating provided parameters
    // Use current state values for parameters not provided
    // Treat empty string as clearing search
    final newState = ErrorLogListState(
      isLoading: state.isLoading,
      isLoadingMore: state.isLoadingMore,
      error: state.error,
      errorLogs: state.errorLogs,
      pagination: state.pagination,
      hasMore: state.hasMore,
      searchQuery: searchQuery != null
          ? (searchQuery.isEmpty ? null : searchQuery)
          : state.searchQuery,
      selectedSubjects: subjects != null
          ? (subjects.isEmpty ? null : subjects)
          : state.selectedSubjects,
      selectedChapters: chapters != null
          ? (chapters.isEmpty ? null : chapters)
          : state.selectedChapters,
      selectedMistakeCategories: mistakeCategories != null
          ? (mistakeCategories.isEmpty ? null : mistakeCategories)
          : state.selectedMistakeCategories,
      attemptCountFilter: attemptCountFilter ?? state.attemptCountFilter,
      startDate: startDate ?? state.startDate,
      endDate: endDate ?? state.endDate,
    );
    
    state = newState;

    await _loadWithCurrentFilters();
  }

  /// Clear all filters
  Future<void> clearFilters() async {
    state = state.copyWith(
      searchQuery: null,
      selectedSubjects: null,
      selectedChapters: null,
      selectedMistakeCategories: null,
      attemptCountFilter: null,
      startDate: null,
      endDate: null,
    );

    await _loadWithCurrentFilters();
  }

  /// Load with current filter state
  Future<void> _loadWithCurrentFilters() async {
    await loadErrorLogs(
      subject: state.selectedSubjects?.isNotEmpty == true
          ? state.selectedSubjects!.map((s) => s.value).join(',')
          : null,
      chapter: state.selectedChapters?.isNotEmpty == true
          ? state.selectedChapters!.join(',')
          : null,
      mistakeCategory: state.selectedMistakeCategories?.isNotEmpty == true
          ? state.selectedMistakeCategories!.map((c) => c.value).join(',')
          : null,
      attemptCountFilter: state.attemptCountFilter?.value,
      startDate: state.startDate?.toIso8601String(),
      endDate: state.endDate?.toIso8601String(),
      search: state.searchQuery,
    );
  }

  /// Load error logs (initial load)
  /// 
  /// If no parameters provided, uses current filter state
  Future<void> loadErrorLogs({
    String? subject,
    String? chapter,
    String? mistakeCategory,
    int? attemptCount,
    String? attemptCountFilter,
    String? startDate,
    String? endDate,
    String? search,
    String? sortBy,
    String? sortOrder,
  }) async {
    state = state.copyWith(isLoading: true, error: null);
    _currentPage = 1;

    // Use provided parameters or fall back to state filters
    final effectiveSubject = subject ??
        (state.selectedSubjects?.isNotEmpty == true
            ? state.selectedSubjects!.map((s) => s.value).join(',')
            : null);
    final effectiveChapter = chapter ??
        (state.selectedChapters?.isNotEmpty == true
            ? state.selectedChapters!.join(',')
            : null);
    final effectiveMistakeCategory = mistakeCategory ??
        (state.selectedMistakeCategories?.isNotEmpty == true
            ? state.selectedMistakeCategories!.map((c) => c.value).join(',')
            : null);
    final effectiveAttemptCountFilter = attemptCountFilter ?? state.attemptCountFilter?.value;
    final effectiveStartDate = startDate ?? state.startDate?.toIso8601String();
    final effectiveEndDate = endDate ?? state.endDate?.toIso8601String();
    final effectiveSearch = search ?? state.searchQuery;

    try {
      final result = await _repository.getErrorLogs(
        subject: effectiveSubject,
        chapter: effectiveChapter,
        mistakeCategory: effectiveMistakeCategory,
        attemptCount: attemptCount,
        attemptCountFilter: effectiveAttemptCountFilter,
        startDate: effectiveStartDate,
        endDate: effectiveEndDate,
        search: effectiveSearch,
        page: _currentPage,
        sortBy: sortBy,
        sortOrder: sortOrder,
      );

      state = state.copyWith(
        isLoading: false,
        errorLogs: result.errorLogs,
        pagination: result.pagination,
        hasMore: result.pagination.hasNextPage,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to load error logs. Please try again.',
      );
    }
  }

  /// Load more error logs (pagination)
  /// 
  /// Uses current filter state
  Future<void> loadMore() async {
    if (!state.hasMore || state.isLoadingMore) return;

    state = state.copyWith(isLoadingMore: true);
    _currentPage++;

    try {
      final result = await _repository.getErrorLogs(
        subject: state.selectedSubjects?.isNotEmpty == true
            ? state.selectedSubjects!.map((s) => s.value).join(',')
            : null,
        chapter: state.selectedChapters?.isNotEmpty == true
            ? state.selectedChapters!.join(',')
            : null,
        mistakeCategory: state.selectedMistakeCategories?.isNotEmpty == true
            ? state.selectedMistakeCategories!.map((c) => c.value).join(',')
            : null,
        attemptCountFilter: state.attemptCountFilter?.value,
        startDate: state.startDate?.toIso8601String(),
        endDate: state.endDate?.toIso8601String(),
        search: state.searchQuery,
        page: _currentPage,
      );

      state = state.copyWith(
        isLoadingMore: false,
        errorLogs: [...state.errorLogs, ...result.errorLogs],
        pagination: result.pagination,
        hasMore: result.pagination.hasNextPage,
      );
    } catch (e) {
      _currentPage--; // Revert page on error
      state = state.copyWith(
        isLoadingMore: false,
        error: 'Failed to load more error logs.',
      );
    }
  }

  /// Refresh error logs
  /// 
  /// Uses current filter state
  Future<void> refresh() async {
    await _loadWithCurrentFilters();
  }

  /// Toggle mark for revision
  Future<bool> toggleMarkForRevision(String id, bool currentValue) async {
    try {
      await _repository.updateErrorLogJson(
        id,
        {'isMarkedForRevision': !currentValue},
      );
      
      // Update in list
      final updatedLogs = state.errorLogs.map((log) {
        if (log.id == id) {
          return log.copyWith(isMarkedForRevision: !currentValue);
        }
        return log;
      }).toList();
      
      state = state.copyWith(errorLogs: updatedLogs);
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Delete error log
  Future<bool> deleteErrorLog(String id) async {
    try {
      await _repository.deleteErrorLog(id);
      
      // Remove from list
      state = state.copyWith(
        errorLogs: state.errorLogs.where((log) => log.id != id).toList(),
      );
      
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Clear error
  void clearError() {
    state = state.copyWith(error: null);
  }

  /// Bulk delete error logs
  /// 
  /// **Parameters:**
  /// - `errorLogIds`: List of error log IDs to delete
  /// 
  /// **Returns:** true if successful, false otherwise
  /// 
  /// **Example:**
  /// ```dart
  /// final success = await viewModel.bulkDeleteErrorLogs(['id1', 'id2']);
  /// ```
  Future<bool> bulkDeleteErrorLogs(List<String> errorLogIds) async {
    try {
      final deletedCount = await _repository.bulkDeleteErrorLogs(errorLogIds);
      
      // Remove from list
      state = state.copyWith(
        errorLogs: state.errorLogs.where((log) => !errorLogIds.contains(log.id)).toList(),
      );
      
      return deletedCount > 0;
    } catch (e) {
      return false;
    }
  }

  /// Bulk update mistake category
  /// 
  /// **Parameters:**
  /// - `errorLogIds`: List of error log IDs to update
  /// - `mistakeCategory`: New mistake category
  /// 
  /// **Returns:** true if successful, false otherwise
  /// 
  /// **Example:**
  /// ```dart
  /// final success = await viewModel.bulkUpdateCategory(
  ///   ['id1', 'id2'],
  ///   MistakeCategory.conceptualError,
  /// );
  /// ```
  Future<bool> bulkUpdateCategory(
    List<String> errorLogIds,
    MistakeCategory mistakeCategory,
  ) async {
    try {
      final updatedCount = await _repository.bulkUpdateCategory(
        errorLogIds,
        mistakeCategory,
      );
      
      // Update in list
      final updatedLogs = state.errorLogs.map((log) {
        if (errorLogIds.contains(log.id)) {
          return log.copyWith(mistakeCategory: mistakeCategory);
        }
        return log;
      }).toList();
      
      state = state.copyWith(errorLogs: updatedLogs);
      
      return updatedCount > 0;
    } catch (e) {
      return false;
    }
  }
}
