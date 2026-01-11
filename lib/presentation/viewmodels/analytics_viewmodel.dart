import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/analytics_model.dart';
import '../../data/repositories/analytics_repository.dart';
import '../../core/network/api_client.dart';

/// Analytics State
class AnalyticsState {
  final bool isLoading;
  final String? error;
  final AnalyticsDashboardModel? dashboard;
  final PerformanceTrendsModel? trends;
  final ChapterWisePerformanceModel? chapterPerformance;

  const AnalyticsState({
    this.isLoading = false,
    this.error,
    this.dashboard,
    this.trends,
    this.chapterPerformance,
  });

  AnalyticsState copyWith({
    bool? isLoading,
    String? error,
    AnalyticsDashboardModel? dashboard,
    PerformanceTrendsModel? trends,
    ChapterWisePerformanceModel? chapterPerformance,
  }) {
    return AnalyticsState(
      isLoading: isLoading ?? this.isLoading,
      error: error,
      dashboard: dashboard ?? this.dashboard,
      trends: trends ?? this.trends,
      chapterPerformance: chapterPerformance ?? this.chapterPerformance,
    );
  }
}

/// Analytics ViewModel Provider
final analyticsViewModelProvider =
    StateNotifierProvider<AnalyticsViewModel, AnalyticsState>((ref) {
  final repository = ref.watch(analyticsRepositoryProvider);
  return AnalyticsViewModel(repository);
});

/// Analytics ViewModel
/// 
/// Manages analytics state:
/// - Dashboard statistics
/// - Performance trends
/// - Chapter-wise performance
class AnalyticsViewModel extends StateNotifier<AnalyticsState> {
  final AnalyticsRepository _repository;

  AnalyticsViewModel(this._repository) : super(const AnalyticsState());

  /// Load dashboard statistics
  Future<void> loadDashboard() async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final dashboard = await _repository.getDashboard();
      state = state.copyWith(
        isLoading: false,
        dashboard: dashboard,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to load dashboard. Please try again.',
      );
    }
  }

  /// Load performance trends
  Future<void> loadTrends({
    String? startDate,
    String? endDate,
    String? subject,
    String? groupBy,
  }) async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final trends = await _repository.getTrends(
        startDate: startDate,
        endDate: endDate,
        subject: subject,
        groupBy: groupBy,
      );
      state = state.copyWith(
        isLoading: false,
        trends: trends,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to load trends. Please try again.',
      );
    }
  }

  /// Load chapter-wise performance
  Future<void> loadChapterPerformance({
    String? subject,
    String? sortBy,
    String? sortOrder,
  }) async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final chapterPerformance = await _repository.getChapterWisePerformance(
        subject: subject,
        sortBy: sortBy,
        sortOrder: sortOrder,
      );
      state = state.copyWith(
        isLoading: false,
        chapterPerformance: chapterPerformance,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to load chapter performance. Please try again.',
      );
    }
  }

  /// Refresh dashboard
  Future<void> refresh() async {
    await loadDashboard();
  }

  /// Clear error
  void clearError() {
    state = state.copyWith(error: null);
  }
}
