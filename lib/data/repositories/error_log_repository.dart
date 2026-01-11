import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';
import '../../core/utils/constants.dart';
import '../datasources/local/error_log_local_datasource.dart';
import '../datasources/remote/error_log_api_service.dart';
import '../datasources/remote/error_log_api_service.dart' as api;
import '../models/error_log_model.dart';

/// Error Log Repository Provider
final errorLogRepositoryProvider = Provider<ErrorLogRepository>((ref) {
  final dio = ref.watch(apiClientProvider);
  final apiService = ErrorLogApiService(dio);
  final localDataSource = ErrorLogLocalDataSource();
  return ErrorLogRepository(apiService, localDataSource);
});

/// Error Log Repository
/// 
/// Handles:
/// - CRUD operations for error logs
/// - Offline support with local caching
/// - Sync queue management
/// - Chapter suggestions
class ErrorLogRepository {
  final ErrorLogApiService _apiService;
  final ErrorLogLocalDataSource _localDataSource;

  ErrorLogRepository(this._apiService, this._localDataSource);

  /// Get chapter suggestions for autocomplete
  Future<List<String>> getChapterSuggestions({
    String? subject,
    String? search,
    int? limit,
  }) async {
    try {
      final response = await _apiService.getChapterSuggestions(
        subject: subject,
        search: search,
        limit: limit,
      );
      
      if (!response.success || response.data == null) {
        return [];
      }

      return response.data!.chapters;
    } catch (e) {
      return [];
    }
  }

  /// Create error log
  /// 
  /// Supports offline mode - saves as draft if offline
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
  /// - `questionImage`: MultipartFile (JPG, PNG, WEBP, max 10MB) - Direct file upload
  /// - `questionImageUrl`: string - URL of pre-uploaded question image (use with file upload API)
  /// - `solutionExplanation`: string (max 10000 chars)
  /// - `solutionFile`: MultipartFile (PDF or image, max 10MB) - Direct file upload
  /// - `solutionFileUrl`: string - URL of pre-uploaded solution file (use with file upload API)
  /// 
  /// **Note:** You can use pre-uploaded file URLs from the file upload endpoints instead of uploading files directly.
  /// The `isMarkedForRevision` field is not supported in create and defaults to false.
  Future<ErrorLogModel> createErrorLog({
    required String subject,
    required String chapter,
    required String mistakeCategory,
    required String correctOption,
    required String mistakeDescription,
    String? questionText,
    String? solutionExplanation,
    String? questionImageUrl,
    String? solutionFileUrl,
    MultipartFile? questionImage,
    MultipartFile? solutionFile,
  }) async {
    try {
      final response = await _apiService.createErrorLog(
        subject,
        chapter,
        mistakeCategory,
        correctOption,
        mistakeDescription,
        questionText,
        solutionExplanation,
        questionImageUrl,
        solutionFileUrl,
        questionImage,
        solutionFile,
      );

      if (!response.success || response.data == null) {
        throw Exception(response.error?.message ?? 'Failed to create error log');
      }

      // Save to local cache
      await _localDataSource.saveErrorLog(response.data!);

      return response.data!;
    } catch (e) {
      // Save as draft if offline or on error
      final draft = ErrorLogModel(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        subject: Subject.fromString(subject) ?? Subject.biology,
        chapter: chapter,
        mistakeCategory: MistakeCategory.fromString(mistakeCategory) ??
            MistakeCategory.conceptualError,
        correctOption: correctOption,
        mistakeDescription: mistakeDescription,
        questionText: questionText,
        questionImageUrl: questionImageUrl,
        solutionExplanation: solutionExplanation,
        solutionFileUrl: solutionFileUrl,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      await _localDataSource.saveDraft(draft);
      rethrow;
    }
  }

  /// Get error logs list with pagination and filters
  /// 
  /// Returns cached data if offline
  Future<ErrorLogListResult> getErrorLogs({
    String? subject,
    String? chapter,
    String? mistakeCategory,
    int? attemptCount,
    String? attemptCountFilter,
    String? startDate,
    String? endDate,
    String? search,
    int page = 1,
    int limit = 20,
    String? sortBy,
    String? sortOrder,
  }) async {
    try {
      final response = await _apiService.getErrorLogs(
        subject: subject,
        chapter: chapter,
        mistakeCategory: mistakeCategory,
        attemptCount: attemptCount,
        attemptCountFilter: attemptCountFilter,
        startDate: startDate,
        endDate: endDate,
        search: search,
        page: page,
        limit: limit,
        sortBy: sortBy,
        sortOrder: sortOrder,
      );
      
      if (!response.success || response.data == null) {
        // Return cached data if available
        final cachedLogs = await _localDataSource.getAllErrorLogs();
        return ErrorLogListResult(
          errorLogs: cachedLogs,
          pagination: PaginationInfo(
            currentPage: 1,
            totalPages: 1,
            totalItems: cachedLogs.length,
            itemsPerPage: cachedLogs.length,
            hasNextPage: false,
            hasPreviousPage: false,
          ),
        );
      }

      // Save to local cache
      for (final log in response.data!.errorLogs) {
        await _localDataSource.saveErrorLog(log);
      }

      return ErrorLogListResult(
        errorLogs: response.data!.errorLogs,
        pagination: response.data!.pagination,
      );
    } catch (e) {
      // Return cached data on error
      final cachedLogs = await _localDataSource.getAllErrorLogs();
      return ErrorLogListResult(
        errorLogs: cachedLogs,
        pagination: PaginationInfo(
          currentPage: 1,
          totalPages: 1,
          totalItems: cachedLogs.length,
          itemsPerPage: cachedLogs.length,
          hasNextPage: false,
          hasPreviousPage: false,
        ),
      );
    }
  }

  /// Get single error log by ID
  /// 
  /// Returns cached data if offline
  Future<ErrorLogModel?> getErrorLog(String id) async {
    try {
      final response = await _apiService.getErrorLog(id);
      
      if (!response.success || response.data == null) {
        // Try local cache
        return await _localDataSource.getErrorLog(id);
      }

      // Save to local cache
      await _localDataSource.saveErrorLog(response.data!);

      return response.data;
    } catch (e) {
      // Return cached data on error
      return await _localDataSource.getErrorLog(id);
    }
  }

  /// Update error log (supports partial updates)
  /// 
  /// **Content Types:**
  /// - `application/json`: For text-only updates (use updateErrorLogJson)
  /// - `multipart/form-data`: For updates that include files (use updateErrorLogMultipart)
  /// 
  /// **Optional Fields (all fields support partial updates):**
  /// - `questionText`: string (max 5000 chars)
  /// - `chapter`: string (min 1, max 200 chars)
  /// - `mistakeCategory`: CONCEPTUAL_ERROR | SILLY_MISTAKE | TIME_MANAGEMENT_ISSUE | KNOWLEDGE_GAP
  /// - `correctOption`: string (non-empty)
  /// - `mistakeDescription`: string (min 1, max 2000 chars)
  /// - `solutionExplanation`: string (max 10000 chars)
  /// - `isMarkedForRevision`: boolean
  /// 
  /// **Note:** For file updates, use updateErrorLogMultipart method.
  Future<ErrorLogModel> updateErrorLogJson(
    String id,
    Map<String, dynamic> updates,
  ) async {
    try {
      final response = await _apiService.updateErrorLog(id, updates);

      if (!response.success || response.data == null) {
        throw Exception(response.error?.message ?? 'Failed to update error log');
      }

      // Update local cache
      await _localDataSource.saveErrorLog(response.data!);

      return response.data!;
    } catch (e) {
      rethrow;
    }
  }

  /// Update error log with multipart form data (for file updates)
  /// 
  /// Use this method when updating files. For text-only updates, use updateErrorLogJson.
  /// 
  /// **Optional Fields:**
  /// - `questionText`: string (max 5000 chars)
  /// - `questionImage`: MultipartFile (JPG, PNG, WEBP, max 10MB) - Direct file upload
  /// - `questionImageUrl`: string - URL of pre-uploaded question image
  /// - `chapter`: string (min 1, max 200 chars)
  /// - `mistakeCategory`: CONCEPTUAL_ERROR | SILLY_MISTAKE | TIME_MANAGEMENT_ISSUE | KNOWLEDGE_GAP
  /// - `correctOption`: string (non-empty)
  /// - `mistakeDescription`: string (min 1, max 2000 chars)
  /// - `solutionExplanation`: string (max 10000 chars)
  /// - `solutionFile`: MultipartFile (PDF or image, max 10MB) - Direct file upload
  /// - `solutionFileUrl`: string - URL of pre-uploaded solution file
  /// - `isMarkedForRevision`: boolean
  Future<ErrorLogModel> updateErrorLogMultipart({
    required String id,
    String? questionText,
    String? chapter,
    String? mistakeCategory,
    String? correctOption,
    String? mistakeDescription,
    String? solutionExplanation,
    String? questionImageUrl,
    String? solutionFileUrl,
    bool? isMarkedForRevision,
    MultipartFile? questionImage,
    MultipartFile? solutionFile,
  }) async {
    try {
      final response = await _apiService.updateErrorLogMultipart(
        id,
        questionText,
        chapter,
        mistakeCategory,
        correctOption,
        mistakeDescription,
        solutionExplanation,
        questionImageUrl,
        solutionFileUrl,
        isMarkedForRevision,
        questionImage,
        solutionFile,
      );

      if (!response.success || response.data == null) {
        throw Exception(response.error?.message ?? 'Failed to update error log');
      }

      // Update local cache
      await _localDataSource.saveErrorLog(response.data!);

      return response.data!;
    } catch (e) {
      rethrow;
    }
  }

  /// Delete error log
  Future<void> deleteErrorLog(String id) async {
    try {
      await _apiService.deleteErrorLog(id);
      await _localDataSource.deleteErrorLog(id);
    } catch (e) {
      // Delete from local cache even if API call fails
      await _localDataSource.deleteErrorLog(id);
      rethrow;
    }
  }

  /// Get cached error logs (offline)
  Future<List<ErrorLogModel>> getCachedErrorLogs() async {
    return await _localDataSource.getAllErrorLogs();
  }

  /// Save draft error log
  Future<void> saveDraft(ErrorLogModel draft) async {
    await _localDataSource.saveDraft(draft);
  }

  /// Get drafts
  Future<List<ErrorLogModel>> getDrafts() async {
    return await _localDataSource.getAllDrafts();
  }

  /// Bulk delete error logs
  /// 
  /// **Parameters:**
  /// - `errorLogIds`: List of error log IDs to delete
  /// 
  /// **Returns:** Number of deleted error logs
  /// 
  /// **Example:**
  /// ```dart
  /// final deletedCount = await repository.bulkDeleteErrorLogs(['id1', 'id2']);
  /// ```
  Future<int> bulkDeleteErrorLogs(List<String> errorLogIds) async {
    try {
      final response = await _apiService.bulkDeleteErrorLogs(
        api.BulkDeleteRequest(errorLogIds: errorLogIds),
      );

      if (!response.success || response.data == null) {
        throw Exception(
          response.error?.message ?? 'Failed to delete error logs',
        );
      }

      // Delete from local cache
      for (final id in errorLogIds) {
        await _localDataSource.deleteErrorLog(id);
      }

      return response.data!.deletedCount;
    } catch (e) {
      // Delete from local cache even if API call fails
      for (final id in errorLogIds) {
        await _localDataSource.deleteErrorLog(id);
      }
      rethrow;
    }
  }

  /// Bulk update mistake category
  /// 
  /// **Parameters:**
  /// - `errorLogIds`: List of error log IDs to update
  /// - `mistakeCategory`: New mistake category
  /// 
  /// **Returns:** Number of updated error logs
  /// 
  /// **Example:**
  /// ```dart
  /// final updatedCount = await repository.bulkUpdateCategory(
  ///   ['id1', 'id2'],
  ///   MistakeCategory.conceptualError,
  /// );
  /// ```
  Future<int> bulkUpdateCategory(
    List<String> errorLogIds,
    MistakeCategory mistakeCategory,
  ) async {
    try {
      final response = await _apiService.bulkUpdateCategory(
        api.BulkUpdateCategoryRequest(
          errorLogIds: errorLogIds,
          mistakeCategory: mistakeCategory.value,
        ),
      );

      if (!response.success || response.data == null) {
        throw Exception(
          response.error?.message ?? 'Failed to update mistake category',
        );
      }

      // Update local cache
      for (final id in errorLogIds) {
        final errorLog = await _localDataSource.getErrorLog(id);
        if (errorLog != null) {
          final updated = ErrorLogModel(
            id: errorLog.id,
            questionText: errorLog.questionText,
            questionImageUrl: errorLog.questionImageUrl,
            subject: errorLog.subject,
            chapter: errorLog.chapter,
            mistakeCategory: mistakeCategory,
            correctOption: errorLog.correctOption,
            mistakeDescription: errorLog.mistakeDescription,
            solutionExplanation: errorLog.solutionExplanation,
            solutionFileUrl: errorLog.solutionFileUrl,
            attemptCount: errorLog.attemptCount,
            isMarkedForRevision: errorLog.isMarkedForRevision,
            createdAt: errorLog.createdAt,
            updatedAt: DateTime.now(),
            attemptHistory: errorLog.attemptHistory,
          );
          await _localDataSource.saveErrorLog(updated);
        }
      }

      return response.data!.updatedCount;
    } catch (e) {
      rethrow;
    }
  }
}

/// Error Log List Result Model
class ErrorLogListResult {
  final List<ErrorLogModel> errorLogs;
  final PaginationInfo pagination;

  ErrorLogListResult({
    required this.errorLogs,
    required this.pagination,
  });
}
