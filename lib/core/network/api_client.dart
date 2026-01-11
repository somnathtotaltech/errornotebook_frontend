import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/app_config.dart';
import '../storage/secure_storage.dart';
import 'api_interceptor.dart';

/// API Client Provider
/// 
/// Provides configured Dio instance with:
/// - Base URL configuration
/// - Interceptors for authentication
/// - Error handling
/// - Token refresh mechanism
final apiClientProvider = Provider<Dio>((ref) {
  final dio = Dio(
    BaseOptions(
      baseUrl: AppConfig.baseUrl,
      connectTimeout: AppConfig.connectTimeout,
      receiveTimeout: AppConfig.receiveTimeout,
      sendTimeout: AppConfig.sendTimeout,
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    ),
  );

  // Add interceptors
  dio.interceptors.add(ApiInterceptor(ref));

  return dio;
});

/// API Response Model
/// 
/// Standard API response structure matching backend format
class ApiResponse<T> {
  final bool success;
  final String? message;
  final T? data;
  final ApiError? error;

  const ApiResponse({
    required this.success,
    this.message,
    this.data,
    this.error,
  });

  factory ApiResponse.fromJson(
    Map<String, dynamic> json,
    T Function(dynamic)? fromJsonT,
  ) {
    if (json['success'] == true) {
      return ApiResponse<T>(
        success: true,
        message: json['message'],
        data: fromJsonT != null && json['data'] != null
            ? fromJsonT(json['data'])
            : json['data'] as T?,
      );
    } else {
      return ApiResponse<T>(
        success: false,
        error: json['error'] != null
            ? ApiError.fromJson(json['error'])
            : null,
      );
    }
  }
}

/// API Error Model
/// 
/// Represents an API error response with support for:
/// - Validation errors: details as array of field-specific errors
/// - Other errors: details as map with additional context
class ApiError {
  final String code;
  final String message;
  final dynamic details; // Can be List<Map<String, dynamic>> for validation errors or Map<String, dynamic> for other errors

  const ApiError({
    required this.code,
    required this.message,
    this.details,
  });

  factory ApiError.fromJson(Map<String, dynamic> json) {
    // Handle details as either array (validation errors) or map (other errors)
    dynamic details;
    if (json['details'] != null) {
      if (json['details'] is List) {
        // Validation errors: array of field-specific error objects
        details = (json['details'] as List<dynamic>)
            .map((e) => e as Map<String, dynamic>)
            .toList();
      } else if (json['details'] is Map) {
        // Other errors: map with additional context
        details = json['details'] as Map<String, dynamic>;
      }
    }

    return ApiError(
      code: json['code'] as String? ?? 'UNKNOWN_ERROR',
      message: json['message'] as String? ?? 'An error occurred',
      details: details,
    );
  }

  /// Check if this is a validation error
  /// 
  /// Returns true if details is a list (validation errors format)
  bool get isValidationError => details is List;

  /// Get validation errors as a list
  /// 
  /// Returns list of field-specific error objects: [{field: "username", message: "..."}]
  /// Returns empty list if not a validation error or if details is null
  List<Map<String, dynamic>> get validationErrors {
    if (details is List) {
      return List<Map<String, dynamic>>.from(details as List);
    }
    return [];
  }

  /// Get error details as a map
  /// 
  /// Returns map with additional error context
  /// Returns null if details is a list (validation errors) or if details is null
  Map<String, dynamic>? get errorDetails {
    if (details is Map<String, dynamic>) {
      return details as Map<String, dynamic>;
    }
    return null;
  }

  /// Get validation error message for a specific field
  /// 
  /// Returns the error message for the given field, or null if not found
  String? getFieldError(String fieldName) {
    if (!isValidationError) return null;
    
    for (final error in validationErrors) {
      if (error['field'] == fieldName) {
        return error['message'] as String?;
      }
    }
    return null;
  }

  /// Get all validation error messages as a map
  /// 
  /// Returns map of field names to error messages: {"username": "Username must be 3-50 characters"}
  Map<String, String> getFieldErrors() {
    if (!isValidationError) return {};
    
    final Map<String, String> fieldErrors = {};
    for (final error in validationErrors) {
      final field = error['field'] as String?;
      final message = error['message'] as String?;
      if (field != null && message != null) {
        fieldErrors[field] = message;
      }
    }
    return fieldErrors;
  }
}

/// API Exception
class ApiException implements Exception {
  final ApiError error;
  final int? statusCode;

  const ApiException(this.error, [this.statusCode]);

  @override
  String toString() => error.message;
}
