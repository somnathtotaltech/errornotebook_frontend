import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../viewmodels/error_log_detail_viewmodel.dart';
import '../../widgets/image_viewer_widget.dart';
import '../../../core/utils/constants.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/config/app_config.dart';
import '../../../data/models/error_log_model.dart';

/// Error Log Detail Screen
/// 
/// Purpose: View and edit error log details
/// 
/// Features:
/// - Question display (text + image)
/// - Subject and chapter badges
/// - Mistake category with description
/// - Solution section
/// - Attempt history
/// - Edit and delete actions
class ErrorLogDetailScreen extends ConsumerStatefulWidget {
  final String errorLogId;
  
  const ErrorLogDetailScreen({
    super.key,
    required this.errorLogId,
  });

  @override
  ConsumerState<ErrorLogDetailScreen> createState() => _ErrorLogDetailScreenState();
}

class _ErrorLogDetailScreenState extends ConsumerState<ErrorLogDetailScreen> {
  bool _isSolutionExpanded = false;
  bool _isMistakeDescriptionExpanded = false;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(errorLogDetailViewModelProvider(widget.errorLogId));
    final viewModel = ref.read(errorLogDetailViewModelProvider(widget.errorLogId).notifier);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Error Log Detail'),
        actions: [
          if (state.errorLog != null) ...[
            IconButton(
              icon: const Icon(Icons.edit),
              onPressed: () {
                context.push('/error-logs/${widget.errorLogId}/edit');
              },
              tooltip: 'Edit',
            ),
            PopupMenuButton<String>(
              onSelected: (value) async {
                if (value == 'delete') {
                  final confirmed = await _showDeleteConfirmation(context);
                  if (confirmed == true) {
                    final success = await viewModel.deleteErrorLog();
                    if (success && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Error log deleted successfully')),
                      );
                      context.pop();
                    } else if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Failed to delete error log'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  }
                } else if (value == 'mark_revision') {
                  final success = await viewModel.toggleMarkForRevision();
                  if (success && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          state.errorLog?.isMarkedForRevision == true
                              ? 'Removed from revision'
                              : 'Marked for revision',
                        ),
                      ),
                    );
                  }
                }
              },
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: 'mark_revision',
                  child: Row(
                    children: [
                      Icon(
                        state.errorLog?.isMarkedForRevision == true
                            ? Icons.bookmark_remove
                            : Icons.bookmark_add,
                        size: UIConstants.iconMedium,
                      ),
                      const SizedBox(width: UIConstants.paddingSmall),
                      Text(
                        state.errorLog?.isMarkedForRevision == true
                            ? 'Remove from Revision'
                            : 'Mark for Revision',
                      ),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(Icons.delete, size: UIConstants.iconMedium, color: Colors.red),
                      SizedBox(width: UIConstants.paddingSmall),
                      Text('Delete', style: TextStyle(color: Colors.red)),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
      body: state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : state.error != null && state.errorLog == null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.error_outline,
                        size: 64,
                        color: theme.colorScheme.error,
                      ),
                      const SizedBox(height: UIConstants.paddingMedium),
                      Text(
                        state.error ?? 'Failed to load error log',
                        style: theme.textTheme.titleMedium,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: UIConstants.paddingLarge),
                      ElevatedButton.icon(
                        onPressed: () => viewModel.refresh(),
                        icon: const Icon(Icons.refresh),
                        label: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : state.errorLog == null
                  ? const Center(child: Text('Error log not found'))
                  : RefreshIndicator(
                      onRefresh: () => viewModel.refresh(),
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(UIConstants.paddingMedium),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Question Section
                            _buildQuestionSection(context, state.errorLog!, theme),
                            const SizedBox(height: UIConstants.paddingLarge),

                            // Info Cards
                            _buildInfoCards(context, state.errorLog!, theme),
                            const SizedBox(height: UIConstants.paddingLarge),

                            // Mistake Description
                            _buildMistakeDescriptionSection(
                              context,
                              state.errorLog!,
                              theme,
                            ),
                            const SizedBox(height: UIConstants.paddingLarge),

                            // Solution Section
                            _buildSolutionSection(context, state.errorLog!, theme),
                            const SizedBox(height: UIConstants.paddingLarge),

                            // Attempt History
                            _buildAttemptHistorySection(
                              context,
                              state.errorLog!,
                              theme,
                            ),
                          ],
                        ),
                      ),
                    ),
    );
  }

  Widget _buildQuestionSection(
    BuildContext context,
    ErrorLogModel errorLog,
    ThemeData theme,
  ) {
    final hasQuestionText = errorLog.questionText != null &&
        errorLog.questionText.toString().isNotEmpty;
    final hasQuestionImage = errorLog.questionImageUrl != null &&
        errorLog.questionImageUrl.toString().isNotEmpty;

    if (!hasQuestionText && !hasQuestionImage) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(UIConstants.paddingMedium),
          child: Row(
            children: [
              Icon(
                Icons.help_outline,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: UIConstants.paddingSmall),
              Text(
                'No question available',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(UIConstants.paddingMedium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Question',
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: UIConstants.paddingMedium),
            if (hasQuestionText)
              Container(
                padding: const EdgeInsets.all(UIConstants.paddingMedium),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceVariant,
                  borderRadius: BorderRadius.circular(UIConstants.radiusMedium),
                ),
                child: Text(
                  errorLog.questionText ?? '',
                  style: theme.textTheme.bodyLarge,
                ),
              ),
            if (hasQuestionText && hasQuestionImage)
              const SizedBox(height: UIConstants.paddingMedium),
            if (hasQuestionImage)
              ImageViewerWidget(
                imageUrl: _getFullImageUrl(errorLog.questionImageUrl),
                height: 300,
                fit: BoxFit.contain,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCards(
    BuildContext context,
    ErrorLogModel errorLog,
    ThemeData theme,
  ) {
    return Column(
      children: [
        // Subject and Chapter
        Row(
          children: [
            Expanded(
              child: Card(
                color: _getSubjectColor(errorLog.subject).withOpacity(0.1),
                child: Padding(
                  padding: const EdgeInsets.all(UIConstants.paddingMedium),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Subject',
                        style: theme.textTheme.labelSmall,
                      ),
                      const SizedBox(height: UIConstants.paddingSmall),
                      Row(
                        children: [
                          Container(
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(
                              color: _getSubjectColor(errorLog.subject),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: UIConstants.paddingSmall),
                          Text(
                            errorLog.subject.displayName,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: UIConstants.paddingMedium),
            Expanded(
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(UIConstants.paddingMedium),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Chapter',
                        style: theme.textTheme.labelSmall,
                      ),
                      const SizedBox(height: UIConstants.paddingSmall),
                      Text(
                        errorLog.chapter,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: UIConstants.paddingMedium),

        // Mistake Category
        Card(
          child: Padding(
            padding: const EdgeInsets.all(UIConstants.paddingMedium),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Mistake Category',
                  style: theme.textTheme.labelSmall,
                ),
                const SizedBox(height: UIConstants.paddingSmall),
                Chip(
                  label: Text(errorLog.mistakeCategory.displayName),
                  backgroundColor: theme.colorScheme.primaryContainer,
                ),
                const SizedBox(height: UIConstants.paddingSmall),
                Text(
                  errorLog.mistakeCategory.description,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: UIConstants.paddingMedium),

        // Correct Option
        Card(
          child: Padding(
            padding: const EdgeInsets.all(UIConstants.paddingMedium),
            child: Row(
              children: [
                Text(
                  'Correct Option: ',
                  style: theme.textTheme.bodyLarge,
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: UIConstants.paddingMedium,
                    vertical: UIConstants.paddingSmall,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary,
                    borderRadius: BorderRadius.circular(UIConstants.radiusSmall),
                  ),
                  child: Text(
                    errorLog.correctOption,
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: theme.colorScheme.onPrimary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMistakeDescriptionSection(
    BuildContext context,
    ErrorLogModel errorLog,
    ThemeData theme,
  ) {
    return Card(
      child: ExpansionTile(
        title: Text(
          'Mistake Description',
          style: theme.textTheme.titleMedium,
        ),
        initiallyExpanded: _isMistakeDescriptionExpanded,
        onExpansionChanged: (expanded) {
          setState(() {
            _isMistakeDescriptionExpanded = expanded;
          });
        },
        children: [
          Padding(
            padding: const EdgeInsets.all(UIConstants.paddingMedium),
            child: Text(
              errorLog.mistakeDescription,
              style: theme.textTheme.bodyLarge,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSolutionSection(
    BuildContext context,
    ErrorLogModel errorLog,
    ThemeData theme,
  ) {
    final hasSolutionExplanation = errorLog.solutionExplanation != null &&
        errorLog.solutionExplanation.toString().isNotEmpty;
    final hasSolutionFile = errorLog.solutionFileUrl != null &&
        errorLog.solutionFileUrl.toString().isNotEmpty;

    if (!hasSolutionExplanation && !hasSolutionFile) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(UIConstants.paddingMedium),
          child: Row(
            children: [
              Icon(
                Icons.info_outline,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: UIConstants.paddingSmall),
              Text(
                'No solution available',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Card(
      child: ExpansionTile(
        title: Text(
          'Solution',
          style: theme.textTheme.titleMedium,
        ),
        initiallyExpanded: _isSolutionExpanded,
        onExpansionChanged: (expanded) {
          setState(() {
            _isSolutionExpanded = expanded;
          });
        },
        children: [
          Padding(
            padding: const EdgeInsets.all(UIConstants.paddingMedium),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (hasSolutionExplanation) ...[
                  Text(
                    'Explanation',
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: UIConstants.paddingSmall),
                  Text(
                    errorLog.solutionExplanation ?? '',
                    style: theme.textTheme.bodyLarge,
                  ),
                  if (hasSolutionFile) const SizedBox(height: UIConstants.paddingLarge),
                ],
                if (hasSolutionFile) ...[
                  Text(
                    'Solution File',
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: UIConstants.paddingSmall),
                  _buildSolutionFileViewer(context, errorLog.solutionFileUrl, theme),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSolutionFileViewer(
    BuildContext context,
    String? solutionFileUrl,
    ThemeData theme,
  ) {
    if (solutionFileUrl == null || solutionFileUrl.isEmpty) {
      return const SizedBox.shrink();
    }
    
    final isPdf = solutionFileUrl.toLowerCase().endsWith('.pdf');
    final fullUrl = _getFullImageUrl(solutionFileUrl);

    if (isPdf) {
      return Card(
        color: theme.colorScheme.surfaceVariant,
        child: ListTile(
          leading: const Icon(Icons.picture_as_pdf, color: Colors.red),
          title: const Text('View PDF Solution'),
          trailing: const Icon(Icons.open_in_new),
          onTap: () async {
            try {
              final uri = Uri.parse(fullUrl);
              if (await canLaunchUrl(uri)) {
                await launchUrl(uri, mode: LaunchMode.externalApplication);
              }
            } catch (e) {
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Failed to open PDF')),
                );
              }
            }
          },
        ),
      );
    } else {
      return ImageViewerWidget(
        imageUrl: fullUrl,
        height: 300,
        fit: BoxFit.contain,
      );
    }
  }

  Widget _buildAttemptHistorySection(
    BuildContext context,
    ErrorLogModel errorLog,
    ThemeData theme,
  ) {
    final attemptHistory = errorLog.attemptHistory ?? [];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(UIConstants.paddingMedium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(
                  'Attempt History',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(width: UIConstants.paddingSmall),
                Chip(
                  label: Text('${attemptHistory.length}'),
                  backgroundColor: theme.colorScheme.primaryContainer,
                ),
              ],
            ),
            const SizedBox(height: UIConstants.paddingMedium),
            if (attemptHistory.isEmpty)
              Padding(
                padding: const EdgeInsets.all(UIConstants.paddingLarge),
                child: Text(
                  'No attempts yet',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
              )
            else
              ...attemptHistory.map((attempt) {
                return Card(
                  margin: const EdgeInsets.only(bottom: UIConstants.paddingSmall),
                  color: theme.colorScheme.surfaceVariant,
                  child: ListTile(
                    leading: Icon(
                      attempt.isCorrect ? Icons.check_circle : Icons.cancel,
                      color: attempt.isCorrect ? Colors.green : Colors.red,
                    ),
                    title: Text(attempt.status.displayName),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (attempt.selectedAnswer != null)
                          Text('Selected: ${attempt.selectedAnswer}'),
                        Text(
                          DateFormatter.formatRelativeTime(attempt.attemptedAt),
                        ),
                      ],
                    ),
                    trailing: Text(
                      DateFormatter.formatTime(attempt.attemptedAt),
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                );
              }).toList(),
          ],
        ),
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

  String _getFullImageUrl(String? imageUrl) {
    if (imageUrl == null || imageUrl.isEmpty) return '';
    
    // If already a full URL, check if it uses localhost and replace with correct host
    if (imageUrl.startsWith('http://') || imageUrl.startsWith('https://')) {
      // Replace localhost with the correct host from AppConfig for Android emulator
      // Extract the base URL host (e.g., http://192.168.1.17:8000)
      final baseUrl = AppConfig.baseUrl;
      final baseUri = Uri.parse(baseUrl);
      final baseHost = '${baseUri.scheme}://${baseUri.host}:${baseUri.port}';
      
      // Replace localhost:8000 or 127.0.0.1:8000 with the correct host
      final fixedUrl = imageUrl
          .replaceAll('http://localhost:8000', baseHost)
          .replaceAll('https://localhost:8000', baseHost)
          .replaceAll('http://127.0.0.1:8000', baseHost)
          .replaceAll('https://127.0.0.1:8000', baseHost);
      
      // Also fix duplicate /api/v1/files paths if present
      return fixedUrl.replaceAll('/api/v1/files/api/v1/files', '/api/v1/files');
    }
    
    // Otherwise, construct full URL from base URL
    // Check if it's a question image or solution file
    if (imageUrl.contains('questions') || imageUrl.contains('solutions')) {
      // Extract just the filename if it already has a path
      final filename = imageUrl.contains('/') 
          ? imageUrl.split('/').last 
          : imageUrl;
      
      // Determine if it's a question or solution based on the path or default to question
      if (imageUrl.contains('solutions')) {
        return '${AppConfig.solutionFilesBaseUrl}$filename';
      } else {
        return '${AppConfig.questionImagesBaseUrl}$filename';
      }
    }
    
    // Default to question images
    return '${AppConfig.questionImagesBaseUrl}$imageUrl';
  }

  Future<bool?> _showDeleteConfirmation(BuildContext context) {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Error Log'),
        content: const Text(
          'Are you sure you want to delete this error log? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(
              foregroundColor: Colors.red,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}
