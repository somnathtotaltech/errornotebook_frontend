import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/user_model.dart';

/// Authentication state model
class AuthState {
  final bool isAuthenticated;
  final UserModel? user;
  final String? accessToken;
  final String? refreshToken;

  const AuthState({
    this.isAuthenticated = false,
    this.user,
    this.accessToken,
    this.refreshToken,
  });

  AuthState copyWith({
    bool? isAuthenticated,
    UserModel? user,
    String? accessToken,
    String? refreshToken,
  }) {
    return AuthState(
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      user: user ?? this.user,
      accessToken: accessToken ?? this.accessToken,
      refreshToken: refreshToken ?? this.refreshToken,
    );
  }
}

/// Authentication state provider
/// 
/// Manages:
/// - User authentication status
/// - Current user data
/// - Access and refresh tokens
final authStateProvider = StateNotifierProvider<AuthNotifier, AuthState>(
  (ref) => AuthNotifier(),
);

/// StateNotifier for authentication state management
class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier() : super(const AuthState());

  /// Set authenticated user and tokens
  void setAuthenticated({
    required UserModel user,
    required String accessToken,
    required String refreshToken,
  }) {
    state = AuthState(
      isAuthenticated: true,
      user: user,
      accessToken: accessToken,
      refreshToken: refreshToken,
    );
  }

  /// Clear authentication state (logout)
  void logout() {
    state = const AuthState();
  }

  /// Update access token
  void updateAccessToken(String accessToken) {
    state = state.copyWith(accessToken: accessToken);
  }

  /// Update user profile
  void updateUser(UserModel user) {
    state = state.copyWith(user: user);
  }
}
