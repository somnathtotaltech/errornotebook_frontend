import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';

import '../../models/analytics_model.dart';
import '../../../core/network/api_client.dart';
import 'error_log_api_service.dart'; // For PaginationInfo

part 'analytics_api_service.g.dart';

/// Analytics API Service
/// 
/// Handles analytics-related API calls:
/// - Get dashboard statistics
/// - Get performance trends
/// - Get chapter-wise performance
/// - Export analytics report
@RestApi()
abstract class AnalyticsApiService {
  factory AnalyticsApiService(Dio dio, {String baseUrl}) = _AnalyticsApiService;

  /// Get comprehensive dashboard statistics
  /// 
  /// Headers: Authorization token
  /// Response: Dashboard statistics with overview, subject-wise performance, etc.
  @GET('/analytics/dashboard')
  Future<ApiResponse<AnalyticsDashboardModel>> getDashboard();

  /// Get performance trends over time
  /// 
  /// Headers: Authorization token
  /// Query: Date range, subject, groupBy
  /// Response: Performance trends data
  @GET('/analytics/trends')
  Future<ApiResponse<PerformanceTrendsModel>> getTrends({
    @Query('startDate') String? startDate,
    @Query('endDate') String? endDate,
    @Query('subject') String? subject,
    @Query('groupBy') String? groupBy,
  });

  /// Get detailed chapter-wise performance metrics
  /// 
  /// Headers: Authorization token
  /// Query: Subject, sortBy, sortOrder
  /// Response: Chapter-wise performance data
  @GET('/analytics/chapters')
  Future<ApiResponse<ChapterWisePerformanceModel>> getChapterWisePerformance({
    @Query('subject') String? subject,
    @Query('sortBy') String? sortBy,
    @Query('sortOrder') String? sortOrder,
  });

  /// Generate and export analytics report as PDF
  /// 
  /// Headers: Authorization token
  /// Request: Report type and options
  /// Response: Report URL
  @POST('/analytics/export')
  Future<ApiResponse<ExportReportResponse>> exportReport(
    @Body() ExportReportRequest request,
  );
}

/// Export Report Request Model
class ExportReportRequest {
  final String reportType;
  final bool includeCharts;
  final DateRange? dateRange;

  ExportReportRequest({
    required this.reportType,
    required this.includeCharts,
    this.dateRange,
  });

  Map<String, dynamic> toJson() {
    return {
      'reportType': reportType,
      'includeCharts': includeCharts,
      if (dateRange != null) 'dateRange': dateRange!.toJson(),
    };
  }
}

/// Date Range Model
class DateRange {
  final String startDate;
  final String endDate;

  DateRange({
    required this.startDate,
    required this.endDate,
  });

  Map<String, dynamic> toJson() {
    return {
      'startDate': startDate,
      'endDate': endDate,
    };
  }
}

/// Export Report Response Model
class ExportReportResponse {
  final String reportUrl;
  final DateTime generatedAt;

  ExportReportResponse({
    required this.reportUrl,
    required this.generatedAt,
  });

  factory ExportReportResponse.fromJson(Map<String, dynamic> json) {
    return ExportReportResponse(
      reportUrl: json['reportUrl'] as String,
      generatedAt: DateTime.parse(json['generatedAt'] as String),
    );
  }
}
