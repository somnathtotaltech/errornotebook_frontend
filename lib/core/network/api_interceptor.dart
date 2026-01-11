import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../storage/secure_storage.dart';
import '../config/app_config.dart';
import '../utils/constants.dart';
import 'api_client.dart';

/// API Interceptor
/// 
/// Handles:
/// - Adding authentication tokens to requests
/// - Token refresh on 401 errors
/// - Error response parsing
/// - Request/response logging
class ApiInterceptor extends Interceptor {
  final Ref ref;
  bool _isRefreshing = false;

  ApiInterceptor(this.ref);

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    // Add access token to request headers
    final accessToken = await SecureStorage.getAccessToken();
    if (accessToken != null) {
      options.headers['Authorization'] = 'Bearer $accessToken';
    }

    // Debug logging
    print('🌐 API Request: ${options.method} ${options.baseUrl}${options.path}');
    print('📤 Request Data: ${options.data}');
    
    return handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    // Debug logging
    print('✅ API Response: ${response.statusCode} ${response.requestOptions.path}');
    print('📥 Response Data: ${response.data}');
    
    // Parse standard API response format
    if (response.data is Map<String, dynamic>) {
      final data = response.data as Map<String, dynamic>;
      if (data.containsKey('success') && !data['success']) {
        // Convert error response to exception
        final error = ApiError.fromJson(data['error'] ?? {});
        print('❌ API Error: ${error.message}');
        return handler.reject(
          DioException(
            requestOptions: response.requestOptions,
            response: response,
            type: DioExceptionType.badResponse,
            error: ApiException(error, response.statusCode),
          ),
        );
      }
    }

    return handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    // Debug logging
    print('❌ API Error: ${err.type}');
    print('📍 URL: ${err.requestOptions.baseUrl}${err.requestOptions.path}');
    print('📊 Status: ${err.response?.statusCode}');
    print('💬 Message: ${err.message}');
    print('📥 Error Data: ${err.response?.data}');
    
    // Handle 401 Unauthorized - Token expired
    if (err.response?.statusCode == 401) {
      // Try to refresh token
      final refreshed = await _refreshToken();
      
      if (refreshed) {
        // Retry original request with new token
        final accessToken = await SecureStorage.getAccessToken();
        if (accessToken != null) {
          err.requestOptions.headers['Authorization'] = 'Bearer $accessToken';
          
          try {
            final dio = Dio();
            final response = await dio.fetch(err.requestOptions);
            return handler.resolve(response);
          } catch (e) {
            // If retry fails, continue with error
          }
        }
      }
      
      // If refresh failed, clear auth and return error
      await SecureStorage.clearTokens();
    }

    // Parse error response
    if (err.response?.data is Map<String, dynamic>) {
      final data = err.response!.data as Map<String, dynamic>;
      if (data.containsKey('error')) {
        final error = ApiError.fromJson(data['error']);
        return handler.reject(
          DioException(
            requestOptions: err.requestOptions,
            response: err.response,
            type: err.type,
            error: ApiException(error, err.response?.statusCode),
          ),
        );
      }
    }

    return handler.next(err);
  }

  /// Refresh access token using refresh token
  Future<bool> _refreshToken() async {
    if (_isRefreshing) {
      // Wait for ongoing refresh
      await Future.delayed(const Duration(milliseconds: 100));
      return await SecureStorage.getAccessToken() != null;
    }

    _isRefreshing = true;

    try {
      final refreshToken = await SecureStorage.getRefreshToken();
      if (refreshToken == null) {
        return false;
      }

      final dio = Dio(
        BaseOptions(
          baseUrl: AppConfig.baseUrl,
          headers: {'Content-Type': 'application/json'},
        ),
      );

      final response = await dio.post(
        '/auth/refresh-token',
        data: {'refreshToken': refreshToken},
      );

      if (response.statusCode == 200 && response.data['success'] == true) {
        final data = response.data['data'];
        await SecureStorage.saveAccessToken(data['token']);
        return true;
      }

      return false;
    } catch (e) {
      return false;
    } finally {
      _isRefreshing = false;
    }
  }
}
