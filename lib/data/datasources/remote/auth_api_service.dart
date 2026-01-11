import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';

import '../../models/user_model.dart';
import '../../../core/network/api_client.dart';

part 'auth_api_service.g.dart';

/// Authentication API Service
/// 
/// Handles all authentication-related API calls:
/// - User registration
/// - User login
/// - Password reset
/// - Token refresh
/// - Username availability check
@RestApi()
abstract class AuthApiService {
  factory AuthApiService(Dio dio, {String baseUrl}) = _AuthApiService;

  /// Register a new user
  /// 
  /// Request: User registration data
  /// Response: User data with tokens
  @POST('/auth/register')
  Future<ApiResponse<AuthResponse>> register(
    @Body() RegisterRequest request,
  );

  /// Login user
  /// 
  /// Request: Username and password
  /// Response: User data with tokens
  @POST('/auth/login')
  Future<ApiResponse<AuthResponse>> login(
    @Body() LoginRequest request,
  );

  /// Check username availability
  /// 
  /// Query: username
  /// Response: availability status
  @GET('/auth/check-username')
  Future<ApiResponse<UsernameAvailabilityResponse>> checkUsername(
    @Query('username') String username,
  );

  /// Request password reset
  /// 
  /// Request: Username
  /// Response: Success message
  @POST('/auth/forgot-password')
  Future<ApiResponse<void>> forgotPassword(
    @Body() ForgotPasswordRequest request,
  );

  /// Reset password with token
  /// 
  /// Request: Token and new password
  /// Response: Success message
  @POST('/auth/reset-password')
  Future<ApiResponse<void>> resetPassword(
    @Body() ResetPasswordRequest request,
  );

  /// Refresh access token
  /// 
  /// Request: Refresh token
  /// Response: New access token
  @POST('/auth/refresh-token')
  Future<ApiResponse<TokenRefreshResponse>> refreshToken(
    @Body() RefreshTokenRequest request,
  );

  /// Logout user
  /// 
  /// Headers: Authorization token
  /// Response: Success message
  @POST('/auth/logout')
  Future<ApiResponse<void>> logout();
}

/// Register Request Model
class RegisterRequest {
  final String username;
  final String password;
  final String name;
  final String? email;
  final String? mobileNumber;
  final int? neetAttemptYear;
  final List<String>? preferredSubjects;

  RegisterRequest({
    required this.username,
    required this.password,
    required this.name,
    this.email,
    this.mobileNumber,
    this.neetAttemptYear,
    this.preferredSubjects,
  });

  Map<String, dynamic> toJson() {
    return {
      'username': username,
      'password': password,
      'name': name,
      if (email != null) 'email': email,
      if (mobileNumber != null) 'mobileNumber': mobileNumber,
      if (neetAttemptYear != null) 'neetAttemptYear': neetAttemptYear,
      if (preferredSubjects != null) 'preferredSubjects': preferredSubjects,
    };
  }
}

/// Login Request Model
class LoginRequest {
  final String username;
  final String password;

  LoginRequest({
    required this.username,
    required this.password,
  });

  Map<String, dynamic> toJson() {
    return {
      'username': username,
      'password': password,
    };
  }
}

/// Forgot Password Request Model
class ForgotPasswordRequest {
  final String username;

  ForgotPasswordRequest({required this.username});

  Map<String, dynamic> toJson() {
    return {'username': username};
  }
}

/// Reset Password Request Model
class ResetPasswordRequest {
  final String token;
  final String newPassword;

  ResetPasswordRequest({
    required this.token,
    required this.newPassword,
  });

  Map<String, dynamic> toJson() {
    return {
      'token': token,
      'newPassword': newPassword,
    };
  }
}

/// Refresh Token Request Model
class RefreshTokenRequest {
  final String refreshToken;

  RefreshTokenRequest({required this.refreshToken});

  Map<String, dynamic> toJson() {
    return {'refreshToken': refreshToken};
  }
}

/// Auth Response Model
class AuthResponse {
  final UserModel user;
  final String token;
  final String refreshToken;
  final int expiresIn;

  AuthResponse({
    required this.user,
    required this.token,
    required this.refreshToken,
    required this.expiresIn,
  });

  factory AuthResponse.fromJson(Map<String, dynamic> json) {
    try {
      print('🔄 Parsing AuthResponse from JSON: $json');
      final userJson = json['user'];
      print('👤 User JSON: $userJson');
      
      final user = UserModel.fromJson(userJson as Map<String, dynamic>);
      print('✅ User parsed successfully');
      
      final token = json['token'] as String;
      final refreshToken = json['refreshToken'] as String;
      final expiresIn = json['expiresIn'] as int? ?? 3600;
      
      return AuthResponse(
        user: user,
        token: token,
        refreshToken: refreshToken,
        expiresIn: expiresIn,
      );
    } catch (e, stackTrace) {
      print('❌ Error parsing AuthResponse: $e');
      print('📚 Stack trace: $stackTrace');
      rethrow;
    }
  }
}

/// Username Availability Response Model
class UsernameAvailabilityResponse {
  final bool available;

  UsernameAvailabilityResponse({required this.available});

  factory UsernameAvailabilityResponse.fromJson(Map<String, dynamic> json) {
    return UsernameAvailabilityResponse(
      available: json['available'] as bool? ?? false,
    );
  }
}

/// Token Refresh Response Model
class TokenRefreshResponse {
  final String token;
  final int expiresIn;

  TokenRefreshResponse({
    required this.token,
    required this.expiresIn,
  });

  factory TokenRefreshResponse.fromJson(Map<String, dynamic> json) {
    return TokenRefreshResponse(
      token: json['token'] as String,
      expiresIn: json['expiresIn'] as int? ?? 3600,
    );
  }
}
