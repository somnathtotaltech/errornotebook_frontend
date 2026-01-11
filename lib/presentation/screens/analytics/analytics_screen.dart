import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';

import '../../../core/utils/constants.dart';
import '../../../data/models/analytics_model.dart';
import '../../viewmodels/analytics_viewmodel.dart';
import '../../widgets/bottom_navigation_bar.dart' as nav;

/// Analytics Screen
/// 
/// Purpose: View performance statistics and insights
/// 
/// Features:
/// - Overview cards (total errors, average accuracy, total sessions)
/// - Subject-wise performance (pie chart + list)
/// - Mistake category distribution (bar chart)
/// - Weak chapters list
/// - Accuracy trend (line chart with time period selector)
/// - Pull-to-refresh
class AnalyticsScreen extends ConsumerStatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  ConsumerState<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends ConsumerState<AnalyticsScreen> {
  String _selectedTimePeriod = '7'; // 7 days, 30 days, or 'all'
  String? _selectedSubject;

  @override
  void initState() {
    super.initState();
    // Load dashboard and trends when screen initializes
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(analyticsViewModelProvider.notifier).loadDashboard();
      _loadTrends();
    });
  }

  Future<void> _loadTrends() async {
    final now = DateTime.now();
    DateTime? startDate;

    switch (_selectedTimePeriod) {
      case '7':
        startDate = now.subtract(const Duration(days: 7));
        break;
      case '30':
        startDate = now.subtract(const Duration(days: 30));
        break;
      case 'all':
        startDate = null;
        break;
    }

    await ref.read(analyticsViewModelProvider.notifier).loadTrends(
          startDate: startDate?.toIso8601String(),
          endDate: now.toIso8601String(),
          subject: _selectedSubject,
          groupBy: _selectedTimePeriod == '7' ? 'DAY' : 'WEEK',
        );
  }

  Future<void> _refresh() async {
    await ref.read(analyticsViewModelProvider.notifier).refresh();
    await _loadTrends();
  }

  @override
  Widget build(BuildContext context) {
    final analyticsState = ref.watch(analyticsViewModelProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Analytics'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _refresh,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: analyticsState.isLoading && analyticsState.dashboard == null
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _refresh,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(UIConstants.paddingMedium),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (analyticsState.error != null) ...[
                      Card(
                        color: Colors.red.withOpacity(0.1),
                        child: Padding(
                          padding: const EdgeInsets.all(UIConstants.paddingMedium),
                          child: Row(
                            children: [
                              const Icon(Icons.error_outline, color: Colors.red),
                              const SizedBox(width: UIConstants.paddingSmall),
                              Expanded(
                                child: Text(analyticsState.error!),
                              ),
                              IconButton(
                                icon: const Icon(Icons.close),
                                onPressed: () {
                                  ref.read(analyticsViewModelProvider.notifier)
                                      .clearError();
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: UIConstants.paddingMedium),
                    ],

                    // Overview Cards
                    if (analyticsState.dashboard != null) ...[
                      _buildOverviewCards(analyticsState.dashboard!.overview),
                      const SizedBox(height: UIConstants.paddingLarge),

                      // Subject-wise Performance
                      _buildSubjectWisePerformance(
                        analyticsState.dashboard!.subjectWisePerformance,
                      ),
                      const SizedBox(height: UIConstants.paddingLarge),

                      // Mistake Category Distribution
                      _buildMistakeCategoryDistribution(
                        analyticsState.dashboard!.mistakeCategoryDistribution,
                      ),
                      const SizedBox(height: UIConstants.paddingLarge),

                      // Weak Chapters
                      if (analyticsState.dashboard!.weakChapters.isNotEmpty) ...[
                        _buildWeakChaptersList(
                          analyticsState.dashboard!.weakChapters,
                        ),
                        const SizedBox(height: UIConstants.paddingLarge),
                      ],

                      // Accuracy Trend
                      _buildAccuracyTrend(analyticsState.trends),
                    ],
                  ],
                ),
              ),
            ),
      bottomNavigationBar: const nav.BottomNavigationBarWidget(
        currentIndex: 3,
      ),
    );
  }

  Widget _buildOverviewCards(OverviewStatistics overview) {
    return Row(
      children: [
        Expanded(
          child: _OverviewCard(
            title: 'Total Errors',
            value: overview.totalErrorsLogged.toString(),
            icon: Icons.error_outline,
            color: Colors.red,
          ),
        ),
        const SizedBox(width: UIConstants.paddingMedium),
        Expanded(
          child: _OverviewCard(
            title: 'Sessions',
            value: overview.totalPracticeSessions.toString(),
            icon: Icons.quiz,
            color: Colors.blue,
          ),
        ),
        const SizedBox(width: UIConstants.paddingMedium),
        Expanded(
          child: _OverviewCard(
            title: 'Accuracy',
            value: '${overview.averageAccuracy.toStringAsFixed(1)}%',
            icon: Icons.trending_up,
            color: Colors.green,
          ),
        ),
      ],
    );
  }

  Widget _buildSubjectWisePerformance(
    Map<String, SubjectPerformance> subjectPerformance,
  ) {
    if (subjectPerformance.isEmpty) {
      return const SizedBox.shrink();
    }

    // Prepare data for pie chart
    final pieChartData = subjectPerformance.entries.map((entry) {
      final subject = Subject.fromString(entry.key);
      return PieChartSectionData(
        value: entry.value.accuracy,
        title: '${entry.value.accuracy.toStringAsFixed(1)}%',
        color: _getSubjectColor(subject),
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
              'Subject-wise Performance',
              style: Theme.of(context).textTheme.titleLarge,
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
            // Performance List
            ...subjectPerformance.entries.map((entry) {
              final subject = Subject.fromString(entry.key);
              final performance = entry.value;
              return Card(
                margin: const EdgeInsets.only(bottom: UIConstants.paddingSmall),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: _getSubjectColor(subject).withOpacity(0.2),
                    child: Icon(
                      Icons.school,
                      color: _getSubjectColor(subject),
                    ),
                  ),
                  title: Text(subject?.displayName ?? entry.key),
                  subtitle: Text(
                    '${performance.totalAttempts} attempts, '
                    '${performance.correctAnswers} correct',
                  ),
                  trailing: Text(
                    '${performance.accuracy.toStringAsFixed(1)}%',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: _getSubjectColor(subject),
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildMistakeCategoryDistribution(
    Map<String, int> mistakeCategoryDistribution,
  ) {
    if (mistakeCategoryDistribution.isEmpty) {
      return const SizedBox.shrink();
    }

    final maxValue = mistakeCategoryDistribution.values.reduce(
      (a, b) => a > b ? a : b,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(UIConstants.paddingMedium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Mistake Category Distribution',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: UIConstants.paddingMedium),
            SizedBox(
              height: 200,
              child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  maxY: maxValue.toDouble(),
                  barTouchData: BarTouchData(
                    enabled: true,
                    touchTooltipData: BarTouchTooltipData(
                      tooltipRoundedRadius: 8,
                    ),
                  ),
                  titlesData: FlTitlesData(
                    show: true,
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          final index = value.toInt();
                          if (index >= 0 &&
                              index < mistakeCategoryDistribution.length) {
                            final category = MistakeCategory.values[index];
                            return Padding(
                              padding: const EdgeInsets.only(top: 8.0),
                              child: Text(
                                category.displayName.substring(0, 3),
                                style: const TextStyle(fontSize: 10),
                              ),
                            );
                          }
                          return const Text('');
                        },
                      ),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 40,
                      ),
                    ),
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                  ),
                  gridData: const FlGridData(show: true),
                  borderData: FlBorderData(show: true),
                  barGroups: mistakeCategoryDistribution.entries
                      .toList()
                      .asMap()
                      .entries
                      .map((entry) {
                    final index = entry.key;
                    final categoryEntry = entry.value;
                    final category = MistakeCategory.fromString(categoryEntry.key);
                    return BarChartGroupData(
                      x: index,
                      barRods: [
                        BarChartRodData(
                          toY: categoryEntry.value.toDouble(),
                          color: _getCategoryColor(category),
                          width: 20,
                        ),
                      ],
                    );
                  }).toList(),
                ),
              ),
            ),
            const SizedBox(height: UIConstants.paddingMedium),
            // Legend
            Wrap(
              spacing: UIConstants.paddingMedium,
              runSpacing: UIConstants.paddingSmall,
              children: mistakeCategoryDistribution.entries.map((entry) {
                final category = MistakeCategory.fromString(entry.key);
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        color: _getCategoryColor(category),
                        shape: BoxShape.rectangle,
                      ),
                    ),
                    const SizedBox(width: UIConstants.paddingSmall),
                    Text(
                      '${category?.displayName ?? entry.key}: ${entry.value}',
                      style: Theme.of(context).textTheme.bodySmall,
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

  Widget _buildWeakChaptersList(List<WeakChapter> weakChapters) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(UIConstants.paddingMedium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Weak Chapters',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: UIConstants.paddingMedium),
            ...weakChapters.map((chapter) {
              return Card(
                margin: const EdgeInsets.only(bottom: UIConstants.paddingSmall),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Colors.red.withOpacity(0.2),
                    child: const Icon(Icons.warning, color: Colors.red),
                  ),
                  title: Text(chapter.chapter),
                  subtitle: Text(chapter.subject.displayName),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${chapter.errorCount} errors',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      Text(
                        '${chapter.accuracy.toStringAsFixed(1)}%',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Colors.red,
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                    ],
                  ),
                  onTap: () {
                    // Navigate to error logs filtered by this chapter
                    context.go('/error-logs?chapter=${Uri.encodeComponent(chapter.chapter)}');
                  },
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildAccuracyTrend(PerformanceTrendsModel? trends) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(UIConstants.paddingMedium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Accuracy Trend',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                // Time Period Selector
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: '7', label: Text('7D')),
                    ButtonSegment(value: '30', label: Text('30D')),
                    ButtonSegment(value: 'all', label: Text('All')),
                  ],
                  selected: {_selectedTimePeriod},
                  onSelectionChanged: (Set<String> selection) {
                    setState(() {
                      _selectedTimePeriod = selection.first;
                    });
                    _loadTrends();
                  },
                ),
              ],
            ),
            const SizedBox(height: UIConstants.paddingMedium),
            if (trends != null && trends.accuracyTrend.isNotEmpty) ...[
              SizedBox(
                height: 200,
                child: LineChart(
                  LineChartData(
                    gridData: const FlGridData(show: true),
                    titlesData: FlTitlesData(
                      show: true,
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          getTitlesWidget: (value, meta) {
                            final index = value.toInt();
                            if (index >= 0 &&
                                index < trends.accuracyTrend.length) {
                              return Padding(
                                padding: const EdgeInsets.only(top: 8.0),
                                child: Text(
                                  trends.accuracyTrend[index].period,
                                  style: const TextStyle(fontSize: 10),
                                ),
                              );
                            }
                            return const Text('');
                          },
                        ),
                      ),
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 40,
                          getTitlesWidget: (value, meta) {
                            return Text(
                              '${value.toInt()}%',
                              style: const TextStyle(fontSize: 10),
                            );
                          },
                        ),
                      ),
                      topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                    ),
                    borderData: FlBorderData(show: true),
                    lineBarsData: [
                      LineChartBarData(
                        spots: trends.accuracyTrend
                            .asMap()
                            .entries
                            .map((entry) {
                          return FlSpot(
                            entry.key.toDouble(),
                            entry.value.accuracy,
                          );
                        }).toList(),
                        isCurved: true,
                        color: Colors.blue,
                        barWidth: 3,
                        dotData: const FlDotData(show: true),
                        belowBarData: BarAreaData(show: false),
                      ),
                    ],
                    minY: 0,
                    maxY: 100,
                  ),
                ),
              ),
              if (trends.improvementRate > 0) ...[
                const SizedBox(height: UIConstants.paddingMedium),
                Container(
                  padding: const EdgeInsets.all(UIConstants.paddingSmall),
                  decoration: BoxDecoration(
                    color: Colors.green.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(
                      UIConstants.radiusMedium,
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.trending_up, color: Colors.green),
                      const SizedBox(width: UIConstants.paddingSmall),
                      Text(
                        'Improvement Rate: ${trends.improvementRate.toStringAsFixed(2)}%',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Colors.green,
                            ),
                      ),
                    ],
                  ),
                ),
              ],
            ] else ...[
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(UIConstants.paddingLarge),
                  child: Text('No trend data available'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Color _getSubjectColor(Subject? subject) {
    switch (subject) {
      case Subject.biology:
        return Colors.green;
      case Subject.physics:
        return Colors.blue;
      case Subject.chemistry:
        return Colors.orange;
      default:
        return Colors.grey;
    }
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

/// Overview Card Widget
class _OverviewCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _OverviewCard({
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
            Icon(icon, color: color, size: 32),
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
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
