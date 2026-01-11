import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Shared Bottom Navigation Bar Widget
/// 
/// Provides consistent bottom navigation across all main screens.
/// Maintains current index based on route and handles navigation.
class BottomNavigationBarWidget extends StatelessWidget {
  final int? currentIndex;

  const BottomNavigationBarWidget({
    super.key,
    this.currentIndex,
  });

  /// Get current index based on route if not provided
  int _getCurrentIndex(BuildContext context) {
    if (currentIndex != null) return currentIndex!;

    final location = GoRouterState.of(context).uri.path;
    if (location.startsWith('/home')) return 0;
    if (location.startsWith('/error-logs')) return 1;
    if (location.startsWith('/practice')) return 2;
    if (location.startsWith('/analytics')) return 3;
    if (location.startsWith('/profile')) return 4;
    return 0;
  }

  void _onTabTapped(BuildContext context, int index) {
    switch (index) {
      case 0:
        context.go('/home');
        break;
      case 1:
        context.go('/error-logs');
        break;
      case 2:
        context.go('/practice/setup');
        break;
      case 3:
        context.go('/analytics');
        break;
      case 4:
        context.go('/profile');
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final index = _getCurrentIndex(context);

    return BottomNavigationBar(
      currentIndex: index,
      onTap: (i) => _onTabTapped(context, i),
      type: BottomNavigationBarType.fixed,
      items: const [
        BottomNavigationBarItem(
          icon: Icon(Icons.home_outlined),
          activeIcon: Icon(Icons.home),
          label: 'Home',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.list_outlined),
          activeIcon: Icon(Icons.list),
          label: 'Error Logs',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.quiz_outlined),
          activeIcon: Icon(Icons.quiz),
          label: 'Practice',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.analytics_outlined),
          activeIcon: Icon(Icons.analytics),
          label: 'Analytics',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.person_outline),
          activeIcon: Icon(Icons.person),
          label: 'Profile',
        ),
      ],
    );
  }
}
