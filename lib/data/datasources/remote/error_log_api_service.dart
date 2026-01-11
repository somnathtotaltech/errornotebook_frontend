import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';

import '../../models/error_log_model.dart';
import '../../../core/network/api_client.dart';

part 'error_log_api_service.g.dart';

/// Error Log Management API Service
/// 
/// Handles error log-related API calls:
/// - Get chapter suggestions
/// - Create error log
/// - Get error logs list
/// - Get single error log
/// - Update error log
/// - Delete error log
/// - Bulk operations
@RestApi()
abstract class ErrorLogApiService {
  factory ErrorLogApiService(Dio dio, {String baseUrl}) = _ErrorLogApiService;

  /// Get chapter name suggestions for autocomplete
  /// 
  /// Headers: Authorization token
  /// 
  /// **Query Parameters:**
  /// - `subject`: BIOLOGY | PHYSICS | CHEMISTRY (optional) - Filter by subject
  /// - `search`: string (optional) - Partial match for chapter name
  /// - `limit`: integer (default: 20, max: 50) - Maximum number of suggestions
  /// 
  /// Response: List of chapter names matching the criteria
  @GET('/error-logs/chapters')
  Future<ApiResponse<ChapterSuggestionsResponse>> getChapterSuggestions({
    @Query('subject') String? subject,
    @Query('search') String? search,
    @Query('limit') int? limit,
  });

  /// Create a new error log entry
  /// 
  /// Headers: Authorization token, Content-Type: multipart/form-data
  /// Request: Form data with error log fields and files
  /// 
  /// **Required Fields:**
  /// - `subject`: BIOLOGY | PHYSICS | CHEMISTRY
  /// - `chapter`: string (min 1, max 200 chars)
  /// - `mistakeCategory`: CONCEPTUAL_ERROR | SILLY_MISTAKE | TIME_MANAGEMENT_ISSUE | KNOWLEDGE_GAP
  /// - `correctOption`: string (required, non-empty)
  /// - `mistakeDescription`: string (min 1, max 2000 chars)
  /// 
  /// **Optional Fields:**
  /// - `questionText`: string (max 5000 chars) - At least one of questionText, questionImage, or questionImageUrl must be provided
  /// - `questionImage`: file (JPG, PNG, WEBP, max 10MB) - Image file upload
  /// - `questionImageUrl`: string - URL of pre-uploaded question image (use with file upload API)
  /// - `solutionExplanation`: string (max 10000 chars)
  /// - `solutionFile`: file (PDF or image, max 10MB) - Solution file upload
  /// - `solutionFileUrl`: string - URL of pre-uploaded solution file (use with file upload API)
  /// 
  /// **Note:** You can use pre-uploaded file URLs from the file upload endpoints instead of uploading files directly.
  /// The `isMarkedForRevision` field is not supported in create and defaults to false.
  /// 
  /// Response: Created error log
  @POST('/error-logs')
  @MultiPart()
  Future<ApiResponse<ErrorLogModel>> createErrorLog(
    @Part() String subject,
    @Part() String chapter,
    @Part() String mistakeCategory,
    @Part() String correctOption,
    @Part() String mistakeDescription,
    @Part() String? questionText,
    @Part() String? solutionExplanation,
    @Part() String? questionImageUrl,
    @Part() String? solutionFileUrl,
    @Part() MultipartFile? questionImage,
    @Part() MultipartFile? solutionFile,
  );

  /// Get paginated list of error logs with filtering
  /// 
  /// Headers: Authorization token
  /// 
  /// **Query Parameters (all optional):**
  /// - `subject`: BIOLOGY | PHYSICS | CHEMISTRY - Filter by subject
  /// - `chapter`: string - Partial match for chapter name
  /// - `mistakeCategory`: CONCEPTUAL_ERROR | SILLY_MISTAKE | TIME_MANAGEMENT_ISSUE | KNOWLEDGE_GAP - Filter by mistake category
  /// - `attemptCount`: integer - Exact match for attempt count
  /// - `attemptCountFilter`: NEVER_ATTEMPTED | ATTEMPTED_ONCE | ATTEMPTED_MULTIPLE - Filter by attempt count range
  /// - `startDate`: ISO 8601 datetime string - Filter by creation date (start)
  /// - `endDate`: ISO 8601 datetime string - Filter by creation date (end)
  /// - `search`: string - Full-text search across question text and mistake description
  /// - `page`: integer (default: 1) - Page number for pagination
  /// - `limit`: integer (default: 20, max: 100) - Items per page
  /// - `sortBy`: createdAt | updatedAt | attemptCount (default: createdAt) - Sort field
  /// - `sortOrder`: ASC | DESC (default: DESC) - Sort direction
  /// 
  /// Response: Paginated error logs list with pagination info
  @GET('/error-logs')
  Future<ApiResponse<ErrorLogListResponse>> getErrorLogs({
    @Query('subject') String? subject,
    @Query('chapter') String? chapter,
    @Query('mistakeCategory') String? mistakeCategory,
    @Query('attemptCount') int? attemptCount,
    @Query('attemptCountFilter') String? attemptCountFilter,
    @Query('startDate') String? startDate,
    @Query('endDate') String? endDate,
    @Query('search') String? search,
    @Query('page') int? page,
    @Query('limit') int? limit,
    @Query('sortBy') String? sortBy,
    @Query('sortOrder') String? sortOrder,
  });

  /// Get single error log by ID
  /// 
  /// Headers: Authorization token
  /// Path: error log ID
  /// Response: Error log with attempt history
  @GET('/error-logs/{id}')
  Future<ApiResponse<ErrorLogModel>> getErrorLog(
    @Path('id') String id,
  );

  /// Update error log (supports partial updates)
  /// 
  /// Headers: Authorization token
  /// Path: error log ID
  /// 
  /// **Content Types:**
  /// - `application/json`: For text-only updates
  /// - `multipart/form-data`: For updates that include files
  /// 
  /// **Optional Fields (all fields support partial updates):**
  /// - `questionText`: string (max 5000 chars)
  /// - `questionImage`: file (JPG, PNG, WEBP, max 10MB) - Image file upload
  /// - `questionImageUrl`: string - URL of pre-uploaded question image
  /// - `chapter`: string (min 1, max 200 chars)
  /// - `mistakeCategory`: CONCEPTUAL_ERROR | SILLY_MISTAKE | TIME_MANAGEMENT_ISSUE | KNOWLEDGE_GAP
  /// - `correctOption`: string (non-empty)
  /// - `mistakeDescription`: string (min 1, max 2000 chars)
  /// - `solutionExplanation`: string (max 10000 chars)
  /// - `solutionFile`: file (PDF or image, max 10MB) - Solution file upload
  /// - `solutionFileUrl`: string - URL of pre-uploaded solution file
  /// - `isMarkedForRevision`: boolean
  /// 
  /// **Note:** You can provide either file uploads or pre-uploaded file URLs.
  /// Use multipart/form-data when updating files, or application/json for text-only updates.
  /// 
  /// Response: Updated error log
  @PUT('/error-logs/{id}')
  Future<ApiResponse<ErrorLogModel>> updateErrorLog(
    @Path('id') String id,
    @Body() Map<String, dynamic> data,
  );

  /// Update error log with multipart form data (for file updates)
  /// 
  /// Headers: Authorization token, Content-Type: multipart/form-data
  /// Path: error log ID
  /// Request: Form data with error log fields and optional files
  /// Response: Updated error log
  /// 
  /// **Use this method when updating files. For text-only updates, use updateErrorLog with JSON.**
  @PUT('/error-logs/{id}')
  @MultiPart()
  Future<ApiResponse<ErrorLogModel>> updateErrorLogMultipart(
    @Path('id') String id,
    @Part() String? questionText,
    @Part() String? chapter,
    @Part() String? mistakeCategory,
    @Part() String? correctOption,
    @Part() String? mistakeDescription,
    @Part() String? solutionExplanation,
    @Part() String? questionImageUrl,
    @Part() String? solutionFileUrl,
    @Part() bool? isMarkedForRevision,
    @Part() MultipartFile? questionImage,
    @Part() MultipartFile? solutionFile,
  );

  /// Delete error log (soft delete)
  /// 
  /// Headers: Authorization token
  /// Path: error log ID
  /// Response: Success message
  @DELETE('/error-logs/{id}')
  Future<ApiResponse<void>> deleteErrorLog(
    @Path('id') String id,
  );

  /// Bulk delete error logs
  /// 
  /// Headers: Authorization token
  /// Request: List of error log IDs
  /// Response: Deletion count
  @DELETE('/error-logs/bulk')
  Future<ApiResponse<BulkDeleteResponse>> bulkDeleteErrorLogs(
    @Body() BulkDeleteRequest request,
  );

  /// Bulk update mistake category
  /// 
  /// Headers: Authorization token
  /// Request: List of error log IDs and new category
  /// Response: Update count
  @PUT('/error-logs/bulk-update-category')
  Future<ApiResponse<BulkUpdateResponse>> bulkUpdateCategory(
    @Body() BulkUpdateCategoryRequest request,
  );
}

/// Chapter Suggestions Response Model
class ChapterSuggestionsResponse {
  final List<String> chapters;

  ChapterSuggestionsResponse({required this.chapters});

  factory ChapterSuggestionsResponse.fromJson(Map<String, dynamic> json) {
    return ChapterSuggestionsResponse(
      chapters: (json['chapters'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
    );
  }
}

/// Error Log List Response Model
class ErrorLogListResponse {
  final List<ErrorLogModel> errorLogs;
  final PaginationInfo pagination;

  ErrorLogListResponse({
    required this.errorLogs,
    required this.pagination,
  });

  factory ErrorLogListResponse.fromJson(Map<String, dynamic> json) {
    return ErrorLogListResponse(
      errorLogs: (json['errorLogs'] as List<dynamic>?)
              ?.map((e) => ErrorLogModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      pagination: PaginationInfo.fromJson(
        json['pagination'] as Map<String, dynamic>,
      ),
    );
  }
}

/// Pagination Info Model
class PaginationInfo {
  final int currentPage;
  final int totalPages;
  final int totalItems;
  final int itemsPerPage;
  final bool hasNextPage;
  final bool hasPreviousPage;

  PaginationInfo({
    required this.currentPage,
    required this.totalPages,
    required this.totalItems,
    required this.itemsPerPage,
    required this.hasNextPage,
    required this.hasPreviousPage,
  });

  factory PaginationInfo.fromJson(Map<String, dynamic> json) {
    return PaginationInfo(
      currentPage: json['currentPage'] as int? ?? 1,
      totalPages: json['totalPages'] as int? ?? 1,
      totalItems: json['totalItems'] as int? ?? 0,
      itemsPerPage: json['itemsPerPage'] as int? ?? 20,
      hasNextPage: json['hasNextPage'] as bool? ?? false,
      hasPreviousPage: json['hasPreviousPage'] as bool? ?? false,
    );
  }
}

/// Bulk Delete Request Model
class BulkDeleteRequest {
  final List<String> errorLogIds;

  BulkDeleteRequest({required this.errorLogIds});

  Map<String, dynamic> toJson() {
    return {'errorLogIds': errorLogIds};
  }
}

/// Bulk Delete Response Model
class BulkDeleteResponse {
  final int deletedCount;

  BulkDeleteResponse({required this.deletedCount});

  factory BulkDeleteResponse.fromJson(Map<String, dynamic> json) {
    return BulkDeleteResponse(
      deletedCount: json['deletedCount'] as int? ?? 0,
    );
  }
}

/// Bulk Update Category Request Model
class BulkUpdateCategoryRequest {
  final List<String> errorLogIds;
  final String mistakeCategory;

  BulkUpdateCategoryRequest({
    required this.errorLogIds,
    required this.mistakeCategory,
  });

  Map<String, dynamic> toJson() {
    return {
      'errorLogIds': errorLogIds,
      'mistakeCategory': mistakeCategory,
    };
  }
}

/// Bulk Update Response Model
class BulkUpdateResponse {
  final int updatedCount;

  BulkUpdateResponse({required this.updatedCount});

  factory BulkUpdateResponse.fromJson(Map<String, dynamic> json) {
    return BulkUpdateResponse(
      updatedCount: json['updatedCount'] as int? ?? 0,
    );
  }
}
