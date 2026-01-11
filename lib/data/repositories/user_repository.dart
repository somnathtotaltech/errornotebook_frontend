import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';
import '../datasources/remote/user_api_service.dart';
import '../models/user_model.dart';

/// User Repository Provider
final userRepositoryProvider = Provider<UserRepository>((ref) {
  final dio = ref.watch(apiClientProvider);
  final apiService = UserApiService(dio);
  return UserRepository(apiService);
});

/// User Repository
/// 
/// Handles:
/// - Get user profile
/// - Update user profile
class UserRepository {
  final UserApiService _apiService;

  UserRepository(this._apiService);

  /// Get authenticated user's profile
  Future<UserModel> getProfile() async {
    final response = await _apiService.getProfile();
    
    if (!response.success || response.data == null) {
      throw response.error != null
          ? ApiException(response.error!, null)
          : ApiException(
              const ApiError(
                code: 'PROFILE_ERROR',
                message: 'Failed to fetch profile',
              ),
              null,
            );
    }

    return response.data!;
  }

  /// Update user profile
  Future<UserModel> updateProfile(UpdateProfileRequest request) async {
    final response = await _apiService.updateProfile(request);
    
    if (!response.success || response.data == null) {
      throw response.error != null
          ? ApiException(response.error!, null)
          : ApiException(
              const ApiError(
                code: 'UPDATE_ERROR',
                message: 'Failed to update profile',
              ),
              null,
            );
    }

    return response.data!;
  }
}
