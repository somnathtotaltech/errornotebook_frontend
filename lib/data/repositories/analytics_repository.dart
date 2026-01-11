import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';
import '../datasources/remote/analytics_api_service.dart';
import '../models/analytics_model.dart';

/// Analytics Repository Provider
final analyticsRepositoryProvider = Provider<AnalyticsRepository>((ref) {
  final dio = ref.watch(apiClientProvider);
  final apiService = AnalyticsApiService(dio);
  return AnalyticsRepository(apiService);
});

/// Analytics Repository
/// 
/// Handles:
/// - Get dashboard statistics
/// - Get performance trends
/// - Get chapter-wise performance
/// - Export analytics report
class AnalyticsRepository {
  final AnalyticsApiService _apiService;

  AnalyticsRepository(this._apiService);

  /// Get dashboard statistics
  Future<AnalyticsDashboardModel> getDashboard() async {
    final response = await _apiService.getDashboard();
    
    if (!response.success || response.data == null) {
      throw response.error != null
          ? ApiException(response.error!, null)
          : ApiException(
              const ApiError(
                code: 'ANALYTICS_ERROR',
                message: 'Failed to fetch dashboard',
              ),
              null,
            );
    }

    return response.data!;
  }

  /// Get performance trends
  Future<PerformanceTrendsModel> getTrends({
    String? startDate,
    String? endDate,
    String? subject,
    String? groupBy,
  }) async {
    final response = await _apiService.getTrends(
      startDate: startDate,
      endDate: endDate,
      subject: subject,
      groupBy: groupBy,
    );
    
    if (!response.success || response.data == null) {
      throw response.error != null
          ? ApiException(response.error!, null)
          : ApiException(
              const ApiError(
                code: 'TRENDS_ERROR',
                message: 'Failed to fetch trends',
              ),
              null,
            );
    }

    return response.data!;
  }

  /// Get chapter-wise performance
  Future<ChapterWisePerformanceModel> getChapterWisePerformance({
    String? subject,
    String? sortBy,
    String? sortOrder,
  }) async {
    final response = await _apiService.getChapterWisePerformance(
      subject: subject,
      sortBy: sortBy,
      sortOrder: sortOrder,
    );
    
    if (!response.success || response.data == null) {
      throw response.error != null
          ? ApiException(response.error!, null)
          : ApiException(
              const ApiError(
                code: 'CHAPTERS_ERROR',
                message: 'Failed to fetch chapter performance',
              ),
              null,
            );
    }

    return response.data!;
  }
}
