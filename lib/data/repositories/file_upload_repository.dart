import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';
import '../datasources/remote/file_upload_api_service.dart';

/// File Upload Repository Provider
final fileUploadRepositoryProvider = Provider<FileUploadRepository>((ref) {
  final dio = ref.watch(apiClientProvider);
  final apiService = FileUploadApiService(dio);
  return FileUploadRepository(apiService);
});

/// File Upload Repository
/// 
/// Handles:
/// - Upload question images
/// - Upload solution files (PDF and images)
/// - Convert local file paths to MultipartFile
/// - Error handling and validation
class FileUploadRepository {
  final FileUploadApiService _apiService;

  FileUploadRepository(this._apiService);

  /// Convert local file path to MultipartFile
  /// 
  /// **Parameters:**
  /// - `filePath`: Path to the local file
  /// - `fileName`: Optional custom file name (defaults to file name from path)
  /// 
  /// **Returns:** MultipartFile ready for upload
  /// 
  /// **Throws:** Exception if file doesn't exist or can't be read
  Future<MultipartFile> _fileToMultipartFile(
    String filePath, {
    String? fileName,
  }) async {
    final file = File(filePath);
    
    if (!await file.exists()) {
      throw Exception('File does not exist: $filePath');
    }

    final fileSize = await file.length();
    if (fileSize == 0) {
      throw Exception('File is empty: $filePath');
    }

    final name = fileName ?? file.path.split('/').last;
    
    return MultipartFile.fromFileSync(
      filePath,
      filename: name,
    );
  }

  /// Validate file size
  /// 
  /// **Parameters:**
  /// - `filePath`: Path to the file
  /// - `maxSizeMB`: Maximum file size in MB (default: 10MB)
  /// 
  /// **Throws:** Exception if file exceeds max size
  Future<void> _validateFileSize(
    String filePath, {
    int maxSizeMB = 10,
  }) async {
    final file = File(filePath);
    final fileSize = await file.length();
    final maxSizeBytes = maxSizeMB * 1024 * 1024; // Convert MB to bytes

    if (fileSize > maxSizeBytes) {
      throw Exception(
        'File size (${(fileSize / 1024 / 1024).toStringAsFixed(2)} MB) exceeds maximum allowed size ($maxSizeMB MB)',
      );
    }
  }

  /// Upload question image file
  /// 
  /// **Parameters:**
  /// - `filePath`: Path to the local image file
  /// - `fileName`: Optional custom file name
  /// 
  /// **Returns:** FileUploadResponse with fileUrl, fileId, and expiresAt
  /// 
  /// **File Constraints:**
  /// - Allowed types: JPG, JPEG, PNG, WEBP
  /// - Max size: 10MB
  /// - Max dimensions: 4000x4000 pixels (enforced by backend)
  /// 
  /// **Throws:** Exception on validation failure or upload error
  Future<FileUploadResponse> uploadQuestionImage(
    String filePath, {
    String? fileName,
  }) async {
    try {
      // Validate file size
      await _validateFileSize(filePath, maxSizeMB: 10);

      // Validate file extension
      final extension = filePath.split('.').last.toLowerCase();
      final allowedExtensions = ['jpg', 'jpeg', 'png', 'webp'];
      if (!allowedExtensions.contains(extension)) {
        throw Exception(
          'Invalid file type. Allowed types: ${allowedExtensions.join(", ")}',
        );
      }

      // Convert to MultipartFile
      final multipartFile = await _fileToMultipartFile(filePath, fileName: fileName);

      // Upload to server
      final response = await _apiService.uploadQuestionImage(multipartFile);

      if (!response.success || response.data == null) {
        throw Exception(
          response.error?.message ?? 'Failed to upload question image',
        );
      }

      return response.data!;
    } on DioException catch (e) {
      // Handle Dio-specific errors
      String errorMessage = 'Failed to upload question image';
      
      if (e.response != null) {
        final statusCode = e.response!.statusCode;
        if (statusCode == 413) {
          errorMessage = 'File too large. Maximum size is 10MB.';
        } else if (statusCode == 415) {
          errorMessage = 'Unsupported file type. Allowed types: JPG, JPEG, PNG, WEBP.';
        } else {
          errorMessage = e.response?.data?['error']?['message'] ?? errorMessage;
        }
      } else if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.sendTimeout) {
        errorMessage = 'Upload timeout. Please check your internet connection.';
      } else if (e.type == DioExceptionType.connectionError) {
        errorMessage = 'Unable to connect to server. Please check your internet connection.';
      }

      throw Exception(errorMessage);
    } catch (e) {
      // Re-throw if already an Exception, otherwise wrap it
      if (e is Exception) {
        rethrow;
      }
      throw Exception('Failed to upload question image: ${e.toString()}');
    }
  }

  /// Upload solution file (PDF or image)
  /// 
  /// **Parameters:**
  /// - `filePath`: Path to the local file
  /// - `fileName`: Optional custom file name
  /// 
  /// **Returns:** FileUploadResponse with fileUrl, fileId, and expiresAt
  /// 
  /// **File Constraints:**
  /// - Allowed types: PDF, JPG, JPEG, PNG, WEBP
  /// - Max size: 10MB
  /// - Images: Max 4000x4000 pixels (enforced by backend)
  /// 
  /// **Throws:** Exception on validation failure or upload error
  Future<FileUploadResponse> uploadSolutionFile(
    String filePath, {
    String? fileName,
  }) async {
    try {
      // Validate file size
      await _validateFileSize(filePath, maxSizeMB: 10);

      // Validate file extension
      final extension = filePath.split('.').last.toLowerCase();
      final allowedExtensions = ['pdf', 'jpg', 'jpeg', 'png', 'webp'];
      if (!allowedExtensions.contains(extension)) {
        throw Exception(
          'Invalid file type. Allowed types: ${allowedExtensions.join(", ")}',
        );
      }

      // Convert to MultipartFile
      final multipartFile = await _fileToMultipartFile(filePath, fileName: fileName);

      // Upload to server
      final response = await _apiService.uploadSolutionFile(multipartFile);

      if (!response.success || response.data == null) {
        throw Exception(
          response.error?.message ?? 'Failed to upload solution file',
        );
      }

      return response.data!;
    } on DioException catch (e) {
      // Handle Dio-specific errors
      String errorMessage = 'Failed to upload solution file';
      
      if (e.response != null) {
        final statusCode = e.response!.statusCode;
        if (statusCode == 413) {
          errorMessage = 'File too large. Maximum size is 10MB.';
        } else if (statusCode == 415) {
          errorMessage = 'Unsupported file type. Allowed types: PDF, JPG, JPEG, PNG, WEBP.';
        } else {
          errorMessage = e.response?.data?['error']?['message'] ?? errorMessage;
        }
      } else if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.sendTimeout) {
        errorMessage = 'Upload timeout. Please check your internet connection.';
      } else if (e.type == DioExceptionType.connectionError) {
        errorMessage = 'Unable to connect to server. Please check your internet connection.';
      }

      throw Exception(errorMessage);
    } catch (e) {
      // Re-throw if already an Exception, otherwise wrap it
      if (e is Exception) {
        rethrow;
      }
      throw Exception('Failed to upload solution file: ${e.toString()}');
    }
  }
}
