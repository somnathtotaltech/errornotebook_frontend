import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:fl_chart/fl_chart.dart';

import '../../../core/utils/constants.dart';
import '../../../data/models/practice_session_model.dart';
import '../../viewmodels/practice_session_viewmodel.dart';
import '../../widgets/bottom_navigation_bar.dart' as nav;

/// Practice Session Summary Screen
/// 
/// Purpose: Display session results and statistics
/// 
/// Features:
/// - Success/completion animation
/// - Summary statistics (total, correct, incorrect, unable to solve, accuracy)
/// - Mistake category breakdown (pie chart)
/// - Weak questions list
/// - Action buttons (Retry, Add to Revision, View Analytics, Back to Home)
class PracticeSummaryScreen extends ConsumerStatefulWidget {
  final String sessionId;

  const PracticeSummaryScreen({
    super.key,
    required this.sessionId,
  });

  @override
  ConsumerState<PracticeSummaryScreen> createState() =>
      _PracticeSummaryScreenState();
}

class _PracticeSummaryScreenState
    extends ConsumerState<PracticeSummaryScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeIn,
      ),
    );
    _animationController.forward();
    _loadSession();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _loadSession() async {
    final viewModel = ref.read(practiceSessionViewModelProvider.notifier);
    await viewModel.loadSession(widget.sessionId);
  }

  @override
  Widget build(BuildContext context) {
    final viewModelState = ref.watch(practiceSessionViewModelProvider);
    final session = viewModelState.currentSession;
    final summary = session?.summary;

    if (session == null || summary == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Session Summary')),
        body: Center(
          child: viewModelState.isLoading
              ? const CircularProgressIndicator()
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.error_outline, size: 48),
                    const SizedBox(height: 16),
                    Text(viewModelState.error ?? 'Failed to load session summary'),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: _loadSession,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Session Summary'),
        automaticallyImplyLeading: false,
      ),
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(UIConstants.paddingMedium),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Success Animation
              _buildSuccessAnimation(),
              const SizedBox(height: UIConstants.paddingLarge),

              // Summary Statistics
              _buildSummaryStatistics(summary),
              const SizedBox(height: UIConstants.paddingLarge),

              // Mistake Category Breakdown
              _buildMistakeCategoryBreakdown(summary),
              const SizedBox(height: UIConstants.paddingLarge),

              // Weak Questions List
              if (summary.weakQuestions.isNotEmpty) ...[
                _buildWeakQuestionsList(summary.weakQuestions),
                const SizedBox(height: UIConstants.paddingLarge),
              ],

              // Action Buttons
              _buildActionButtons(session),
            ],
          ),
        ),
      ),
      bottomNavigationBar: const nav.BottomNavigationBarWidget(
        currentIndex: 2,
      ),
    );
  }

  Widget _buildSuccessAnimation() {
    return Card(
      color: Colors.green.withOpacity(0.1),
      child: Padding(
        padding: const EdgeInsets.all(UIConstants.paddingLarge),
        child: Column(
          children: [
            const Icon(
              Icons.check_circle,
              size: 64,
              color: Colors.green,
            ),
            const SizedBox(height: UIConstants.paddingMedium),
            Text(
              'Session Completed!',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: Colors.green,
                    fontWeight: FontWeight.bold,
                  ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryStatistics(SessionSummary summary) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(UIConstants.paddingMedium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Summary Statistics',
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: UIConstants.paddingMedium),
            Row(
              children: [
                Expanded(
                  child: _StatCard(
                    title: 'Total',
                    value: summary.totalQuestions.toString(),
                    icon: Icons.quiz,
                    color: Colors.blue,
                  ),
                ),
                const SizedBox(width: UIConstants.paddingSmall),
                Expanded(
                  child: _StatCard(
                    title: 'Correct',
                    value: summary.correctAnswers.toString(),
                    icon: Icons.check_circle,
                    color: Colors.green,
                  ),
                ),
              ],
            ),
            const SizedBox(height: UIConstants.paddingSmall),
            Row(
              children: [
                Expanded(
                  child: _StatCard(
                    title: 'Incorrect',
                    value: summary.incorrectAnswers.toString(),
                    icon: Icons.cancel,
                    color: Colors.red,
                  ),
                ),
                const SizedBox(width: UIConstants.paddingSmall),
                Expanded(
                  child: _StatCard(
                    title: 'Unable',
                    value: summary.unableToSolve.toString(),
                    icon: Icons.help_outline,
                    color: Colors.orange,
                  ),
                ),
              ],
            ),
            const SizedBox(height: UIConstants.paddingMedium),
            Container(
              padding: const EdgeInsets.all(UIConstants.paddingMedium),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(UIConstants.radiusMedium),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Accuracy: ',
                    style: theme.textTheme.titleMedium,
                  ),
                  Text(
                    summary.accuracyFormatted,
                    style: theme.textTheme.headlineMedium?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMistakeCategoryBreakdown(SessionSummary summary) {
    final theme = Theme.of(context);
    final breakdown = summary.mistakeCategoryBreakdown;

    if (breakdown.isEmpty) {
      return const SizedBox.shrink();
    }

    // Prepare data for pie chart
    final pieChartData = breakdown.entries.map((entry) {
      final category = MistakeCategory.fromString(entry.key);
      return PieChartSectionData(
        value: entry.value.toDouble(),
        title: '${entry.value}',
        color: _getCategoryColor(category),
        radius: 60,
        titleStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      );
    }).toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(UIConstants.paddingMedium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Mistake Category Breakdown',
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: UIConstants.paddingMedium),
            SizedBox(
              height: 200,
              child: PieChart(
                PieChartData(
                  sections: pieChartData,
                  centerSpaceRadius: 40,
                  sectionsSpace: 2,
                ),
              ),
            ),
            const SizedBox(height: UIConstants.paddingMedium),
            // Legend
            Wrap(
              spacing: UIConstants.paddingMedium,
              runSpacing: UIConstants.paddingSmall,
              children: breakdown.entries.map((entry) {
                final category = MistakeCategory.fromString(entry.key);
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        color: _getCategoryColor(category),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: UIConstants.paddingSmall),
                    Text(
                      '${category?.displayName ?? entry.key}: ${entry.value}',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWeakQuestionsList(List<WeakQuestion> weakQuestions) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(UIConstants.paddingMedium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Weak Questions',
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: UIConstants.paddingMedium),
            ...weakQuestions.map((weakQuestion) {
              return Card(
                margin: const EdgeInsets.only(bottom: UIConstants.paddingSmall),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Colors.red.withOpacity(0.2),
                    child: const Icon(Icons.error_outline, color: Colors.red),
                  ),
                  title: Text(weakQuestion.chapter),
                  subtitle: Text(weakQuestion.mistakeCategory.displayName),
                  trailing: IconButton(
                    icon: const Icon(Icons.refresh),
                    onPressed: () {
                      // TODO: Implement retry functionality
                    },
                    tooltip: 'Retry',
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButtons(PracticeSessionModel session) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ElevatedButton.icon(
          onPressed: () {
            // TODO: Implement retry incorrect questions
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Retry functionality coming soon'),
              ),
            );
          },
          icon: const Icon(Icons.refresh),
          label: const Text('Retry Incorrect Questions'),
        ),
        const SizedBox(height: UIConstants.paddingSmall),
        OutlinedButton.icon(
          onPressed: () {
            // TODO: Implement add to revision
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Add to revision functionality coming soon'),
              ),
            );
          },
          icon: const Icon(Icons.bookmark_add),
          label: const Text('Add to Revision'),
        ),
        const SizedBox(height: UIConstants.paddingSmall),
        OutlinedButton.icon(
          onPressed: () {
            context.go('/analytics');
          },
          icon: const Icon(Icons.analytics),
          label: const Text('View Analytics'),
        ),
        const SizedBox(height: UIConstants.paddingSmall),
        TextButton.icon(
          onPressed: () {
            context.go('/home');
          },
          icon: const Icon(Icons.home),
          label: const Text('Back to Home'),
        ),
      ],
    );
  }

  Color _getCategoryColor(MistakeCategory? category) {
    switch (category) {
      case MistakeCategory.conceptualError:
        return Colors.red;
      case MistakeCategory.sillyMistake:
        return Colors.orange;
      case MistakeCategory.timeManagementIssue:
        return Colors.yellow.shade700;
      case MistakeCategory.knowledgeGap:
        return Colors.blue;
      default:
        return Colors.grey;
    }
  }
}

/// Stat Card Widget
class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: color.withOpacity(0.1),
      child: Padding(
        padding: const EdgeInsets.all(UIConstants.paddingMedium),
        child: Column(
          children: [
            Icon(icon, color: color),
            const SizedBox(height: UIConstants.paddingSmall),
            Text(
              value,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: color,
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: UIConstants.paddingSmall),
            Text(
              title,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
