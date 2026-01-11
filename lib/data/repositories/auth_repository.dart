import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';
import '../../core/storage/secure_storage.dart';
import '../datasources/remote/auth_api_service.dart';
import '../models/user_model.dart';

/// Auth Repository Provider
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final dio = ref.watch(apiClientProvider);
  final apiService = AuthApiService(dio);
  return AuthRepository(apiService);
});

/// Authentication Repository
/// 
/// Handles:
/// - User registration
/// - User login
/// - Token management
/// - Password reset
/// - Token refresh
class AuthRepository {
  final AuthApiService _apiService;

  AuthRepository(this._apiService);

  /// Handle network errors and provide user-friendly messages
  ApiException _handleNetworkError(dynamic e) {
    if (e is ApiException) return e;
    
    String errorMessage = 'Network error occurred';
    if (e is DioException) {
      switch (e.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.sendTimeout:
        case DioExceptionType.receiveTimeout:
          errorMessage = 'Connection timeout. Please check your internet connection.';
          break;
        case DioExceptionType.badResponse:
          errorMessage = 'Server error. Please try again later.';
          break;
        case DioExceptionType.cancel:
          errorMessage = 'Request cancelled.';
          break;
        case DioExceptionType.connectionError:
          errorMessage = 'Unable to connect to server. Please check:\n'
              '1. Server is running\n'
              '2. Correct API URL in app_config.dart\n'
              '3. Network connection';
          break;
        default:
          errorMessage = 'Network error: ${e.message ?? "Unknown error"}';
      }
    }
    
    return ApiException(
      ApiError(
        code: 'NETWORK_ERROR',
        message: errorMessage,
      ),
      null,
    );
  }

  /// Register a new user
  /// 
  /// Returns: User data and tokens
  /// Throws: ApiException on error
  Future<AuthResult> register(RegisterRequest request) async {
    try {
      final response = await _apiService.register(request);
      
      if (!response.success || response.data == null) {
        throw response.error != null
            ? ApiException(response.error!, null)
            : ApiException(
                const ApiError(
                  code: 'REGISTRATION_ERROR',
                  message: 'Registration failed',
                ),
                null,
              );
      }

      final authResponse = response.data!;
      
      // Save tokens
      await SecureStorage.saveTokens(
        accessToken: authResponse.token,
        refreshToken: authResponse.refreshToken,
      );

      return AuthResult(
        user: authResponse.user,
        accessToken: authResponse.token,
        refreshToken: authResponse.refreshToken,
      );
    } catch (e) {
      throw _handleNetworkError(e);
    }
  }

  /// Login user
  /// 
  /// Returns: User data and tokens
  /// Throws: ApiException on error
  Future<AuthResult> login(LoginRequest request) async {
    try {
      print('🔐 Attempting login for user: ${request.username}');
      final response = await _apiService.login(request);
      print('📦 Login response received: success=${response.success}, hasData=${response.data != null}');
      print('📦 Response message: ${response.message}');
      print('📦 Response error: ${response.error?.message}');
      
      if (!response.success || response.data == null) {
        print('❌ Login failed: success=${response.success}, data=${response.data}, error=${response.error?.message}');
        throw response.error != null
            ? ApiException(response.error!, null)
            : ApiException(
                const ApiError(
                  code: 'LOGIN_ERROR',
                  message: 'Login failed - Invalid response',
                ),
                null,
              );
      }

      final authResponse = response.data!;
      print('✅ Auth response parsed successfully');
      print('👤 User: ${authResponse.user.username}');
      print('🎫 Token received: ${authResponse.token.substring(0, 20)}...');
      
      // Save tokens
      await SecureStorage.saveTokens(
        accessToken: authResponse.token,
        refreshToken: authResponse.refreshToken,
      );
      print('💾 Tokens saved successfully');

      return AuthResult(
        user: authResponse.user,
        accessToken: authResponse.token,
        refreshToken: authResponse.refreshToken,
      );
    } catch (e, stackTrace) {
      print('❌ Exception in login: $e');
      print('📚 Stack trace: $stackTrace');
      throw _handleNetworkError(e);
    }
  }

  /// Check username availability
  /// 
  /// Returns: true if username is available
  Future<bool> checkUsernameAvailability(String username) async {
    try {
      final response = await _apiService.checkUsername(username);
      
      if (!response.success || response.data == null) {
        return false;
      }

      return response.data!.available;
    } catch (e) {
      return false;
    }
  }

  /// Request password reset
  /// 
  /// Returns: Success status
  Future<void> forgotPassword(String username) async {
    try {
      final response = await _apiService.forgotPassword(
        ForgotPasswordRequest(username: username),
      );
      
      if (!response.success) {
        throw response.error != null
            ? ApiException(response.error!, null)
            : ApiException(
                const ApiError(
                  code: 'RESET_ERROR',
                  message: 'Password reset request failed',
                ),
                null,
              );
      }
    } catch (e) {
      throw _handleNetworkError(e);
    }
  }

  /// Reset password with token
  /// 
  /// Returns: Success status
  Future<void> resetPassword(String token, String newPassword) async {
    try {
      final response = await _apiService.resetPassword(
        ResetPasswordRequest(token: token, newPassword: newPassword),
      );
      
      if (!response.success) {
        throw response.error != null
            ? ApiException(response.error!, null)
            : ApiException(
                const ApiError(
                  code: 'RESET_ERROR',
                  message: 'Password reset failed',
                ),
                null,
              );
      }
    } catch (e) {
      throw _handleNetworkError(e);
    }
  }

  /// Refresh access token
  /// 
  /// Returns: New access token
  Future<String> refreshToken() async {
    try {
      final refreshToken = await SecureStorage.getRefreshToken();
      if (refreshToken == null) {
        throw const ApiException(
          ApiError(
            code: 'NO_REFRESH_TOKEN',
            message: 'No refresh token available',
          ),
          null,
        );
      }

      final response = await _apiService.refreshToken(
        RefreshTokenRequest(refreshToken: refreshToken),
      );
      
      if (!response.success || response.data == null) {
        await SecureStorage.clearTokens();
        throw response.error != null
            ? ApiException(response.error!, null)
            : ApiException(
                const ApiError(
                  code: 'TOKEN_REFRESH_ERROR',
                  message: 'Token refresh failed',
                ),
                null,
              );
      }

      final newToken = response.data!.token;
      await SecureStorage.saveAccessToken(newToken);

      return newToken;
    } catch (e) {
      throw _handleNetworkError(e);
    }
  }

  /// Logout user
  /// 
  /// Clears tokens and calls logout API
  Future<void> logout() async {
    try {
      await _apiService.logout();
    } catch (e) {
      // Continue with logout even if API call fails
    } finally {
      await SecureStorage.clearTokens();
    }
  }
}

/// Auth Result Model
class AuthResult {
  final UserModel user;
  final String accessToken;
  final String refreshToken;

  AuthResult({
    required this.user,
    required this.accessToken,
    required this.refreshToken,
  });
}
