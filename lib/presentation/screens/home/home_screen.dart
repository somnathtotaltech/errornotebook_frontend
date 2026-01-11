import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';

import '../../viewmodels/analytics_viewmodel.dart';
import '../../../core/utils/constants.dart';
import '../../../core/config/app_config.dart';
import '../../../data/models/error_log_model.dart';
import '../../../data/repositories/error_log_repository.dart';
import '../../widgets/bottom_navigation_bar.dart' as nav;

/// Home Screen
/// 
/// Purpose: Dashboard with quick actions and statistics
/// 
/// Features:
/// - Quick stats cards (total errors, sessions, accuracy)
/// - Quick action buttons (Log Error, Start Practice, View Analytics)
/// - Recent error logs list (last 5)
/// - Pull-to-refresh functionality
/// - Bottom navigation bar
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  List<ErrorLogModel> _recentErrorLogs = [];
  bool _isLoadingRecentLogs = false;

  @override
  void initState() {
    super.initState();
    // Load dashboard data and recent error logs when screen initializes
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(analyticsViewModelProvider.notifier).loadDashboard();
      _loadRecentErrorLogs();
    });
  }

  Future<void> _loadRecentErrorLogs() async {
    setState(() {
      _isLoadingRecentLogs = true;
    });

    try {
      final repository = ref.read(errorLogRepositoryProvider);
      final result = await repository.getErrorLogs(
        page: 1,
        limit: 5,
        sortBy: 'createdAt',
        sortOrder: 'DESC',
      );

      if (mounted) {
        setState(() {
          _recentErrorLogs = result.errorLogs;
          _isLoadingRecentLogs = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingRecentLogs = false;
        });
      }
    }
  }

  Future<void> _refreshDashboard() async {
    await ref.read(analyticsViewModelProvider.notifier).refresh();
    await _loadRecentErrorLogs();
  }

  @override
  Widget build(BuildContext context) {
    final analyticsState = ref.watch(analyticsViewModelProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Error Notebook'),
        actions: [
          IconButton(
            icon: const Icon(Icons.account_circle_outlined),
            onPressed: () {
              context.push('/profile');
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refreshDashboard,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(UIConstants.paddingMedium),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Quick Stats Cards
              if (analyticsState.dashboard != null) ...[
                Row(
                  children: [
                    Expanded(
                      child: _StatCard(
                        title: 'Total Errors',
                        value: analyticsState.dashboard!.overview.totalErrorsLogged
                            .toString(),
                        icon: Icons.error_outline,
                        color: Colors.red,
                      ),
                    ),
                    const SizedBox(width: UIConstants.paddingMedium),
                    Expanded(
                      child: _StatCard(
                        title: 'Sessions',
                        value: analyticsState.dashboard!.overview.totalPracticeSessions
                            .toString(),
                        icon: Icons.quiz_outlined,
                        color: Colors.blue,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: UIConstants.paddingMedium),
                _StatCard(
                  title: 'Average Accuracy',
                  value:
                      '${analyticsState.dashboard!.overview.averageAccuracy.toStringAsFixed(1)}%',
                  icon: Icons.trending_up_outlined,
                  color: Colors.green,
                  fullWidth: true,
                ),
                const SizedBox(height: UIConstants.paddingLarge),
              ] else if (analyticsState.isLoading) ...[
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(UIConstants.paddingXLarge),
                    child: CircularProgressIndicator(),
                  ),
                ),
              ],

              // Quick Action Buttons
              Text(
                'Quick Actions',
                style: theme.textTheme.titleLarge,
              ),
              const SizedBox(height: UIConstants.paddingMedium),
              Row(
                children: [
                  Expanded(
                    child: _ActionButton(
                      icon: Icons.camera_alt_outlined,
                      label: 'Log Error',
                      color: theme.colorScheme.primary,
                      onTap: () {
                        context.push('/error-logs/create');
                      },
                    ),
                  ),
                  const SizedBox(width: UIConstants.paddingMedium),
                  Expanded(
                    child: _ActionButton(
                      icon: Icons.play_circle_outline,
                      label: 'Practice',
                      color: Colors.green,
                      onTap: () {
                        context.push('/practice/setup');
                      },
                    ),
                  ),
                  const SizedBox(width: UIConstants.paddingMedium),
                  Expanded(
                    child: _ActionButton(
                      icon: Icons.analytics_outlined,
                      label: 'Analytics',
                      color: Colors.orange,
                      onTap: () {
                        context.push('/analytics');
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: UIConstants.paddingXLarge),

              // Recent Error Logs Section
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Recent Error Logs',
                    style: theme.textTheme.titleLarge,
                  ),
                  TextButton(
                    onPressed: () {
                      context.push('/error-logs');
                    },
                    child: const Text('View All'),
                  ),
                ],
              ),
              const SizedBox(height: UIConstants.paddingMedium),

              // Recent Error Logs List
              if (_isLoadingRecentLogs)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(UIConstants.paddingLarge),
                    child: CircularProgressIndicator(),
                  ),
                )
              else if (_recentErrorLogs.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(UIConstants.paddingMedium),
                    child: Column(
                      children: [
                        ListTile(
                          leading: const Icon(Icons.error_outline),
                          title: const Text('No recent error logs'),
                          subtitle: const Text('Start logging your mistakes!'),
                          trailing: IconButton(
                            icon: const Icon(Icons.add_circle_outline),
                            onPressed: () {
                              context.push('/error-logs/create');
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                ..._recentErrorLogs.map((errorLog) {
                  return Card(
                    margin: const EdgeInsets.only(bottom: UIConstants.paddingSmall),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: _getSubjectColor(errorLog.subject)
                            .withOpacity(0.2),
                        child: Icon(
                          Icons.error_outline,
                          color: _getSubjectColor(errorLog.subject),
                        ),
                      ),
                      title: Text(
                        errorLog.chapter,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            errorLog.mistakeCategory.displayName,
                            style: theme.textTheme.bodySmall,
                          ),
                          Text(
                            DateFormat('MMM d, y').format(errorLog.createdAt),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurface.withOpacity(0.6),
                            ),
                          ),
                        ],
                      ),
                      trailing: Chip(
                        label: Text(errorLog.subject.displayName),
                        backgroundColor:
                            _getSubjectColor(errorLog.subject).withOpacity(0.2),
                      ),
                      onTap: () {
                        context.push('/error-logs/${errorLog.id}');
                      },
                    ),
                  );
                }),
            ],
          ),
        ),
      ),
      bottomNavigationBar: const nav.BottomNavigationBarWidget(
        currentIndex: 0,
      ),
    );
  }

  Color _getSubjectColor(Subject subject) {
    switch (subject) {
      case Subject.biology:
        return Colors.green;
      case Subject.physics:
        return Colors.blue;
      case Subject.chemistry:
        return Colors.orange;
    }
  }
}

/// Stat Card Widget
class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final bool fullWidth;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    this.fullWidth = false,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(UIConstants.paddingMedium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(icon, color: color),
                if (!fullWidth) Text(value, style: const TextStyle(fontSize: 24)),
              ],
            ),
            const SizedBox(height: UIConstants.paddingSmall),
            Text(
              title,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (fullWidth) ...[
              const SizedBox(height: UIConstants.paddingSmall),
              Text(
                value,
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: color,
                    ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Action Button Widget
class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(UIConstants.radiusMedium),
      child: Container(
        padding: const EdgeInsets.all(UIConstants.paddingMedium),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(UIConstants.radiusMedium),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(height: UIConstants.paddingSmall),
            Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w500,
                  ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
