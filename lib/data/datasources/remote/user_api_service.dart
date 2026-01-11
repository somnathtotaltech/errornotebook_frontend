import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';

import '../../models/user_model.dart';
import '../../../core/network/api_client.dart';

part 'user_api_service.g.dart';

/// User Profile API Service
/// 
/// Handles user profile-related API calls:
/// - Get user profile
/// - Update user profile
@RestApi()
abstract class UserApiService {
  factory UserApiService(Dio dio, {String baseUrl}) = _UserApiService;

  /// Get authenticated user's profile
  /// 
  /// Headers: Authorization token
  /// Response: User profile with statistics
  @GET('/users/profile')
  Future<ApiResponse<UserModel>> getProfile();

  /// Update authenticated user's profile
  /// 
  /// Headers: Authorization token
  /// Request: Partial user profile data
  /// Response: Updated user profile
  @PUT('/users/profile')
  Future<ApiResponse<UserModel>> updateProfile(
    @Body() UpdateProfileRequest request,
  );
}

/// Update Profile Request Model
class UpdateProfileRequest {
  final String? name;
  final String? email;
  final String? mobileNumber;
  final int? neetAttemptYear;
  final List<String>? preferredSubjects;

  UpdateProfileRequest({
    this.name,
    this.email,
    this.mobileNumber,
    this.neetAttemptYear,
    this.preferredSubjects,
  });

  Map<String, dynamic> toJson() {
    return {
      if (name != null) 'name': name,
      if (email != null) 'email': email,
      if (mobileNumber != null) 'mobileNumber': mobileNumber,
      if (neetAttemptYear != null) 'neetAttemptYear': neetAttemptYear,
      if (preferredSubjects != null) 'preferredSubjects': preferredSubjects,
    };
  }
}
