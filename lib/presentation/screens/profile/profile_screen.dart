import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../providers/auth_provider.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../../core/utils/constants.dart';

/// Profile Screen
/// 
/// Purpose: Manage user profile and settings
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  int _currentIndex = 4; // Profile tab index

  void _onTabTapped(int index) {
    setState(() {
      _currentIndex = index;
    });

    // Navigate based on tab index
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

  Future<void> _handleLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final viewModel = ref.read(authViewModelProvider.notifier);
      await viewModel.logout();
      if (mounted) {
        context.go('/login');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authStateProvider);
    final user = authState.user;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          if (user != null)
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              onPressed: () {
                context.push('/profile/edit');
              },
              tooltip: 'Edit Profile',
            ),
        ],
      ),
      body: user == null
          ? const Center(
              child: Text('No user data available'),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(UIConstants.paddingMedium),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Profile Header Card
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(UIConstants.paddingLarge),
                      child: Column(
                        children: [
                          // Profile Avatar
                          CircleAvatar(
                            radius: 50,
                            backgroundColor: theme.colorScheme.primary.withOpacity(0.2),
                            child: Text(
                              user.name.isNotEmpty
                                  ? user.name[0].toUpperCase()
                                  : user.username[0].toUpperCase(),
                              style: TextStyle(
                                fontSize: 40,
                                fontWeight: FontWeight.bold,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                          ),
                          const SizedBox(height: UIConstants.paddingMedium),
                          // User Name
                          Text(
                            user.name,
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: UIConstants.paddingSmall),
                          // Username
                          Text(
                            '@${user.username}',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurface.withOpacity(0.6),
                            ),
                          ),
                          const SizedBox(height: UIConstants.paddingSmall),
                          // Role Badge
                          Chip(
                            label: Text(user.role.displayName),
                            backgroundColor: theme.colorScheme.primary.withOpacity(0.1),
                            labelStyle: TextStyle(
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: UIConstants.paddingLarge),

                  // Contact Information Section
                  Text(
                    'Contact Information',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: UIConstants.paddingMedium),
                  Card(
                    child: Column(
                      children: [
                        if (user.email != null && user.email!.isNotEmpty)
                          _InfoTile(
                            icon: Icons.email_outlined,
                            label: 'Email',
                            value: user.email!,
                          ),
                        if (user.mobileNumber != null &&
                            user.mobileNumber!.isNotEmpty)
                          _InfoTile(
                            icon: Icons.phone_outlined,
                            label: 'Mobile Number',
                            value: user.mobileNumber!,
                          ),
                        if ((user.email == null || user.email!.isEmpty) &&
                            (user.mobileNumber == null ||
                                user.mobileNumber!.isEmpty))
                          Padding(
                            padding: const EdgeInsets.all(UIConstants.paddingMedium),
                            child: Text(
                              'No contact information available',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurface.withOpacity(0.6),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: UIConstants.paddingLarge),

                  // NEET Information Section
                  Text(
                    'NEET Information',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: UIConstants.paddingMedium),
                  Card(
                    child: Column(
                      children: [
                        if (user.neetAttemptYear != null)
                          _InfoTile(
                            icon: Icons.calendar_today_outlined,
                            label: 'NEET Attempt Year',
                            value: user.neetAttemptYear.toString(),
                          ),
                        if (user.preferredSubjects.isNotEmpty)
                          _InfoTile(
                            icon: Icons.book_outlined,
                            label: 'Preferred Subjects',
                            value: user.preferredSubjects.join(', '),
                          ),
                        if (user.neetAttemptYear == null &&
                            user.preferredSubjects.isEmpty)
                          Padding(
                            padding: const EdgeInsets.all(UIConstants.paddingMedium),
                            child: Text(
                              'No NEET information available',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurface.withOpacity(0.6),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: UIConstants.paddingLarge),

                  // Statistics Section
                  if (user.statistics != null) ...[
                    Text(
                      'Statistics',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: UIConstants.paddingMedium),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(UIConstants.paddingMedium),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: _StatItem(
                                    icon: Icons.error_outline,
                                    label: 'Total Errors',
                                    value: user.statistics!.totalErrorsLogged
                                        .toString(),
                                    color: Colors.red,
                                  ),
                                ),
                                Expanded(
                                  child: _StatItem(
                                    icon: Icons.quiz_outlined,
                                    label: 'Sessions',
                                    value: user.statistics!.totalPracticeSessions
                                        .toString(),
                                    color: Colors.blue,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: UIConstants.paddingMedium),
                            _StatItem(
                              icon: Icons.trending_up_outlined,
                              label: 'Average Accuracy',
                              value:
                                  '${user.statistics!.averageAccuracy.toStringAsFixed(1)}%',
                              color: Colors.green,
                              fullWidth: true,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: UIConstants.paddingLarge),
                  ],

                  // Account Information Section
                  Text(
                    'Account Information',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: UIConstants.paddingMedium),
                  Card(
                    child: Column(
                      children: [
                        _InfoTile(
                          icon: Icons.person_outlined,
                          label: 'User ID',
                          value: user.id,
                        ),
                        if (user.createdAt != null)
                          _InfoTile(
                            icon: Icons.calendar_today_outlined,
                            label: 'Member Since',
                            value: DateFormat('MMM dd, yyyy')
                                .format(user.createdAt),
                          ),
                        if (user.lastLoginAt != null)
                          _InfoTile(
                            icon: Icons.login_outlined,
                            label: 'Last Login',
                            value: DateFormat('MMM dd, yyyy HH:mm')
                                .format(user.lastLoginAt!),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: UIConstants.paddingXLarge),

                  // Logout Button
                  ElevatedButton.icon(
                    onPressed: _handleLogout,
                    icon: const Icon(Icons.logout),
                    label: const Text('Logout'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        vertical: UIConstants.paddingMedium,
                      ),
                    ),
                  ),
                  const SizedBox(height: UIConstants.paddingLarge),
                ],
              ),
            ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: _onTabTapped,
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
      ),
    );
  }
}

/// Info Tile Widget
class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      leading: Icon(icon, color: theme.colorScheme.primary),
      title: Text(
        label,
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurface.withOpacity(0.6),
        ),
      ),
      subtitle: Text(
        value,
        style: theme.textTheme.bodyMedium,
      ),
    );
  }
}

/// Stat Item Widget
class _StatItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final bool fullWidth;

  const _StatItem({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    this.fullWidth = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(UIConstants.paddingMedium),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(UIConstants.radiusMedium),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, color: color),
              if (!fullWidth)
                Text(
                  value,
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: color,
                    fontWeight: FontWeight.bold,
                  ),
                ),
            ],
          ),
          const SizedBox(height: UIConstants.paddingSmall),
          Text(
            label,
            style: theme.textTheme.bodySmall,
          ),
          if (fullWidth) ...[
            const SizedBox(height: UIConstants.paddingSmall),
            Text(
              value,
              style: theme.textTheme.headlineMedium?.copyWith(
                color: color,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
