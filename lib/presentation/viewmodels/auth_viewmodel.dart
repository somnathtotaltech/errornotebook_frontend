import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';
import '../../data/datasources/remote/auth_api_service.dart';
import '../../data/models/user_model.dart';
import '../../data/repositories/auth_repository.dart';
import '../providers/auth_provider.dart';

/// Auth ViewModel State
class AuthState {
  final bool isLoading;
  final String? error;
  final UserModel? user;

  const AuthState({
    this.isLoading = false,
    this.error,
    this.user,
  });

  AuthState copyWith({
    bool? isLoading,
    String? error,
    UserModel? user,
  }) {
    return AuthState(
      isLoading: isLoading ?? this.isLoading,
      error: error,
      user: user ?? this.user,
    );
  }
}

/// Auth ViewModel Provider
final authViewModelProvider =
    StateNotifierProvider<AuthViewModel, AuthState>((ref) {
  final authRepository = ref.watch(authRepositoryProvider);
  final authNotifier = ref.watch(authStateProvider.notifier);
  return AuthViewModel(authRepository, authNotifier);
});

/// Auth ViewModel
/// 
/// Manages authentication state and operations:
/// - Login
/// - Registration
/// - Logout
/// - Password reset
class AuthViewModel extends StateNotifier<AuthState> {
  final AuthRepository _authRepository;
  final AuthNotifier _authNotifier;

  AuthViewModel(this._authRepository, this._authNotifier)
      : super(const AuthState());

  /// Login user
  Future<bool> login(String username, String password) async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final result = await _authRepository.login(
        LoginRequest(username: username, password: password),
      );

      // Update auth state
      _authNotifier.setAuthenticated(
        user: result.user,
        accessToken: result.accessToken,
        refreshToken: result.refreshToken,
      );

      state = state.copyWith(
        isLoading: false,
        user: result.user,
      );

      return true;
    } catch (e) {
      final errorMessage = e is ApiException
          ? e.error.message
          : 'Login failed. Please try again.';

      state = state.copyWith(
        isLoading: false,
        error: errorMessage,
      );

      return false;
    }
  }

  /// Register user
  Future<bool> register(RegisterRequest request) async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final result = await _authRepository.register(request);

      // Update auth state
      _authNotifier.setAuthenticated(
        user: result.user,
        accessToken: result.accessToken,
        refreshToken: result.refreshToken,
      );

      state = state.copyWith(
        isLoading: false,
        user: result.user,
      );

      return true;
    } catch (e) {
      final errorMessage = e is ApiException
          ? e.error.message
          : 'Registration failed. Please try again.';

      state = state.copyWith(
        isLoading: false,
        error: errorMessage,
      );

      return false;
    }
  }

  /// Check username availability
  Future<bool> checkUsernameAvailability(String username) async {
    try {
      return await _authRepository.checkUsernameAvailability(username);
    } catch (e) {
      return false;
    }
  }

  /// Request password reset
  Future<bool> forgotPassword(String username) async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      await _authRepository.forgotPassword(username);
      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      final errorMessage = e is ApiException
          ? e.error.message
          : 'Failed to send reset link. Please try again.';

      state = state.copyWith(
        isLoading: false,
        error: errorMessage,
      );

      return false;
    }
  }

  /// Reset password
  Future<bool> resetPassword(String token, String newPassword) async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      await _authRepository.resetPassword(token, newPassword);
      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      final errorMessage = e is ApiException
          ? e.error.message
          : 'Password reset failed. Please try again.';

      state = state.copyWith(
        isLoading: false,
        error: errorMessage,
      );

      return false;
    }
  }

  /// Logout user
  Future<void> logout() async {
    state = state.copyWith(isLoading: true);

    try {
      await _authRepository.logout();
      _authNotifier.logout();
      state = const AuthState();
    } catch (e) {
      // Clear state even if API call fails
      _authNotifier.logout();
      state = const AuthState();
    }
  }

  /// Clear error
  void clearError() {
    state = state.copyWith(error: null);
  }
}
