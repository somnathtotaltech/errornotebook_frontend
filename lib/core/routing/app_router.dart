import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../presentation/screens/auth/login_screen.dart';
import '../../presentation/screens/auth/register_screen.dart';
import '../../presentation/screens/auth/forgot_password_screen.dart';
import '../../presentation/screens/home/home_screen.dart';
import '../../presentation/screens/error_logs/error_log_list_screen.dart';
import '../../presentation/screens/error_logs/error_log_detail_screen.dart';
import '../../presentation/screens/error_logs/error_log_form_screen.dart';
import '../../presentation/screens/practice/practice_setup_screen.dart';
import '../../presentation/screens/practice/practice_session_screen.dart';
import '../../presentation/screens/practice/practice_summary_screen.dart';
import '../../presentation/screens/analytics/analytics_screen.dart';
import '../../presentation/screens/profile/profile_screen.dart';
import '../../presentation/screens/profile/profile_edit_screen.dart';
import '../../presentation/providers/auth_provider.dart';

/// Application router configuration using GoRouter
/// 
/// Defines:
/// - All routes in the application
/// - Route guards for authentication
/// - Navigation structure
final routerProvider = Provider<GoRouter>((ref) {
  // Watch auth state to trigger router rebuilds on auth changes
  ref.watch(authStateProvider);
  
  final router = GoRouter(
    initialLocation: '/login',
    debugLogDiagnostics: true, // Enable debug logging
    redirect: (context, state) {
      // Read auth state inside redirect to avoid circular dependency
      final authState = ref.read(authStateProvider);
      final isAuthenticated = authState.isAuthenticated;
      final isAuthRoute = state.matchedLocation.startsWith('/auth') ||
          state.matchedLocation == '/login' ||
          state.matchedLocation == '/register' ||
          state.matchedLocation == '/forgot-password';
      
      // Redirect to login if not authenticated and trying to access protected route
      if (!isAuthenticated && !isAuthRoute) {
        return '/login';
      }
      
      // Redirect to home if authenticated and trying to access auth route
      if (isAuthenticated && isAuthRoute) {
        return '/home';
      }
      
      return null; // No redirect needed
    },
    routes: [
      // Authentication Routes
      GoRoute(
        path: '/login',
        name: 'login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        name: 'register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/forgot-password',
        name: 'forgot-password',
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      
      // Main Navigation (Bottom Navigation)
      GoRoute(
        path: '/home',
        name: 'home',
        builder: (context, state) => const HomeScreen(),
      ),
      
      // Error Logs Routes
      GoRoute(
        path: '/error-logs',
        name: 'error-logs',
        builder: (context, state) => const ErrorLogListScreen(),
        routes: [
          GoRoute(
            path: 'create',
            name: 'error-log-create',
            builder: (context, state) => const ErrorLogFormScreen(),
          ),
          GoRoute(
            path: ':id',
            name: 'error-log-detail',
            builder: (context, state) {
              final id = state.pathParameters['id']!;
              return ErrorLogDetailScreen(errorLogId: id);
            },
            routes: [
              GoRoute(
                path: 'edit',
                name: 'error-log-edit',
                builder: (context, state) {
                  final id = state.pathParameters['id']!;
                  return ErrorLogFormScreen(errorLogId: id);
                },
              ),
            ],
          ),
        ],
      ),
      
      // Practice Routes
      GoRoute(
        path: '/practice',
        name: 'practice',
        redirect: (context, state) {
          // Only redirect if navigating to /practice itself, not child routes
          if (state.matchedLocation == '/practice') {
            return '/practice/setup';
          }
          return null; // No redirect for child routes
        },
        routes: [
          GoRoute(
            path: 'setup',
            name: 'practice-setup',
            builder: (context, state) => const PracticeSetupScreen(),
          ),
          GoRoute(
            path: 'session/:id',
            name: 'practice-session',
            builder: (context, state) {
              final id = state.pathParameters['id']!;
              return PracticeSessionScreen(sessionId: id);
            },
            routes: [
              GoRoute(
                path: 'summary',
                name: 'practice-summary',
                builder: (context, state) {
                  final id = state.pathParameters['id']!;
                  return PracticeSummaryScreen(sessionId: id);
                },
              ),
            ],
          ),
        ],
      ),
      
      // Analytics Route
      GoRoute(
        path: '/analytics',
        name: 'analytics',
        builder: (context, state) => const AnalyticsScreen(),
      ),
      
      // Profile Routes
      GoRoute(
        path: '/profile',
        name: 'profile',
        builder: (context, state) => const ProfileScreen(),
        routes: [
          GoRoute(
            path: 'edit',
            name: 'profile-edit',
            builder: (context, state) => const ProfileEditScreen(),
          ),
        ],
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: Center(
        child: Text('Page not found: ${state.uri}'),
      ),
    ),
  );
  
  // Listen to auth state changes and refresh router to trigger redirects
  ref.listen<AuthState>(authStateProvider, (previous, next) {
    if (previous?.isAuthenticated != next.isAuthenticated) {
      router.refresh();
    }
  });
  
  return router;
});
