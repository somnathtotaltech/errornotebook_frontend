import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../../viewmodels/error_log_viewmodel.dart';
import '../../../core/utils/constants.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/config/app_config.dart';
import '../../../data/models/error_log_model.dart';
import '../../../data/repositories/error_log_repository.dart';
import '../../widgets/bottom_navigation_bar.dart' as nav;

/// Error Log List Screen
/// 
/// Purpose: View all error logs with filtering
/// 
/// Features:
/// - List view with pagination
/// - Filter panel (bottom sheet)
/// - Search functionality
/// - Swipe actions (delete, mark for revision)
/// - Pull-to-refresh
/// - Infinite scroll
/// - Offline indicator
class ErrorLogListScreen extends ConsumerStatefulWidget {
  const ErrorLogListScreen({super.key});

  @override
  ConsumerState<ErrorLogListScreen> createState() =>
      _ErrorLogListScreenState();
}

class _ErrorLogListScreenState extends ConsumerState<ErrorLogListScreen> {
  final _scrollController = ScrollController();
  final _searchController = TextEditingController();
  final _searchFocusNode = FocusNode();
  bool _isSearchExpanded = false;
  bool _isSelectionMode = false;
  final Set<String> _selectedErrorLogIds = {};

  @override
  void initState() {
    super.initState();
    // Load error logs when screen initializes
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(errorLogListViewModelProvider.notifier).loadErrorLogs();
    });

    // Setup infinite scroll
    _scrollController.addListener(_onScroll);

    // Setup search debounce
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent * 0.8) {
      // Load more when 80% scrolled
      ref.read(errorLogListViewModelProvider.notifier).loadMore();
    }
  }

  void _onSearchChanged() {
    // Debounce search - reload after user stops typing
    Future.delayed(const Duration(milliseconds: 500), () {
      if (_searchController.text == _searchController.text) {
        ref.read(errorLogListViewModelProvider.notifier).applyFilters(
              searchQuery: _searchController.text.isEmpty
                  ? null
                  : _searchController.text,
            );
      }
    });
  }

  Future<void> _refresh() async {
    await ref.read(errorLogListViewModelProvider.notifier).refresh();
  }

  void _toggleSelectionMode() {
    setState(() {
      _isSelectionMode = !_isSelectionMode;
      if (!_isSelectionMode) {
        _selectedErrorLogIds.clear();
      }
    });
  }

  void _toggleSelection(String errorLogId) {
    setState(() {
      if (_selectedErrorLogIds.contains(errorLogId)) {
        _selectedErrorLogIds.remove(errorLogId);
      } else {
        _selectedErrorLogIds.add(errorLogId);
      }
      if (_selectedErrorLogIds.isEmpty) {
        _isSelectionMode = false;
      }
    });
  }

  void _selectAll() {
    final state = ref.read(errorLogListViewModelProvider);
    setState(() {
      _selectedErrorLogIds.clear();
      _selectedErrorLogIds.addAll(
        state.errorLogs.map((log) => log.id).toList(),
      );
    });
  }

  void _clearSelection() {
    setState(() {
      _selectedErrorLogIds.clear();
      _isSelectionMode = false;
    });
  }

  Future<void> _handleBulkDelete() async {
    if (_selectedErrorLogIds.isEmpty) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Error Logs'),
        content: Text(
          'Are you sure you want to delete ${_selectedErrorLogIds.length} error log(s)?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final selectedCount = _selectedErrorLogIds.length;
      final selectedIds = _selectedErrorLogIds.toList();
      final viewModel = ref.read(errorLogListViewModelProvider.notifier);
      final success = await viewModel.bulkDeleteErrorLogs(selectedIds);

      if (mounted) {
        setState(() {
          _selectedErrorLogIds.clear();
          _isSelectionMode = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              success
                  ? '$selectedCount error log(s) deleted'
                  : 'Failed to delete error logs',
            ),
            backgroundColor: success ? Colors.green : Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _handleBulkUpdateCategory() async {
    if (_selectedErrorLogIds.isEmpty) return;

    final selectedCategory = await showDialog<MistakeCategory>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Update Mistake Category'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: MistakeCategory.values.map((category) {
            return RadioListTile<MistakeCategory>(
              title: Text(category.displayName),
              subtitle: Text(category.description),
              value: category,
              groupValue: null,
              onChanged: (value) {
                Navigator.of(context).pop(value);
              },
            );
          }).toList(),
        ),
      ),
    );

    if (selectedCategory != null && mounted) {
      final selectedCount = _selectedErrorLogIds.length;
      final selectedIds = _selectedErrorLogIds.toList();
      final viewModel = ref.read(errorLogListViewModelProvider.notifier);
      final success = await viewModel.bulkUpdateCategory(
        selectedIds,
        selectedCategory,
      );

      if (mounted) {
        setState(() {
          _selectedErrorLogIds.clear();
          _isSelectionMode = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              success
                  ? 'Mistake category updated for $selectedCount error log(s)'
                  : 'Failed to update mistake category',
            ),
            backgroundColor: success ? Colors.green : Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(errorLogListViewModelProvider);
    final viewModel = ref.read(errorLogListViewModelProvider.notifier);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: _isSelectionMode
            ? Text('${_selectedErrorLogIds.length} selected')
            : (_isSearchExpanded
                ? TextField(
                    controller: _searchController,
                    focusNode: _searchFocusNode,
                    autofocus: true,
                    decoration: const InputDecoration(
                      hintText: 'Search error logs...',
                      border: InputBorder.none,
                    ),
                    style: theme.textTheme.titleMedium,
                  )
                : const Text('Error Logs')),
        leading: _isSelectionMode
            ? IconButton(
                icon: const Icon(Icons.close),
                onPressed: _toggleSelectionMode,
              )
            : null,
        actions: _isSelectionMode
            ? [
                if (_selectedErrorLogIds.length < state.errorLogs.length)
                  IconButton(
                    icon: const Icon(Icons.select_all),
                    onPressed: _selectAll,
                    tooltip: 'Select All',
                  ),
                PopupMenuButton(
                  itemBuilder: (context) => [
                    PopupMenuItem(
                      child: const ListTile(
                        leading: Icon(Icons.delete),
                        title: Text('Delete'),
                      ),
                      onTap: () {
                        Future.delayed(Duration.zero, _handleBulkDelete);
                      },
                    ),
                    PopupMenuItem(
                      child: const ListTile(
                        leading: Icon(Icons.category),
                        title: Text('Update Category'),
                      ),
                      onTap: () {
                        Future.delayed(Duration.zero, _handleBulkUpdateCategory);
                      },
                    ),
                  ],
                ),
              ]
            : [
                if (_isSearchExpanded)
                  IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () {
                      setState(() {
                        _isSearchExpanded = false;
                        _searchController.clear();
                      });
                      viewModel.applyFilters(searchQuery: '');
                    },
                  )
                else
                  IconButton(
                    icon: const Icon(Icons.search),
                    onPressed: () {
                      setState(() {
                        _isSearchExpanded = true;
                      });
                    },
                  ),
                IconButton(
                  icon: Stack(
                    children: [
                      const Icon(Icons.filter_list),
                      if (_hasActiveFilters(state))
                        Positioned(
                          right: 0,
                          top: 0,
                          child: Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: Colors.red,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                    ],
                  ),
                  onPressed: () =>
                      _showFilterBottomSheet(context, state, viewModel),
                ),
              ],
      ),
      body: state.error != null && state.errorLogs.isEmpty && !state.isLoading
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
                    state.error ?? 'Failed to load error logs',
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
          : RefreshIndicator(
              onRefresh: _refresh,
              child: state.isLoading && state.errorLogs.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : state.errorLogs.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.error_outline,
                                size: 64,
                                color: theme.colorScheme.onSurface.withOpacity(0.5),
                              ),
                              const SizedBox(height: UIConstants.paddingMedium),
                              Text(
                                'No error logs yet',
                                style: theme.textTheme.titleLarge,
                              ),
                              const SizedBox(height: UIConstants.paddingSmall),
                              Text(
                                'Start logging your mistakes to track your progress',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: theme.colorScheme.onSurface.withOpacity(0.6),
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: UIConstants.paddingLarge),
                              ElevatedButton.icon(
                                onPressed: () {
                                  context.push('/error-logs/create');
                                },
                                icon: const Icon(Icons.add),
                                label: const Text('Create Error Log'),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          controller: _scrollController,
                          padding: const EdgeInsets.all(UIConstants.paddingMedium),
                          itemCount: state.errorLogs.length +
                              (state.isLoadingMore ? 1 : 0),
                          itemBuilder: (context, index) {
                            if (index == state.errorLogs.length) {
                              return const Center(
                                child: Padding(
                                  padding: EdgeInsets.all(UIConstants.paddingMedium),
                                  child: CircularProgressIndicator(),
                                ),
                              );
                            }

                            final errorLog = state.errorLogs[index];
                            return _buildErrorLogCard(
                              context,
                              errorLog,
                              theme,
                              viewModel,
                              _isSelectionMode,
                              _selectedErrorLogIds.contains(errorLog.id),
                              () => _toggleSelection(errorLog.id),
                            );
                          },
                        ),
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          context.push('/error-logs/create');
        },
        child: const Icon(Icons.add),
      ),
      bottomNavigationBar: const nav.BottomNavigationBarWidget(
        currentIndex: 1,
      ),
    );
  }

  Widget _buildErrorLogCard(
    BuildContext context,
    ErrorLogModel errorLog,
    ThemeData theme,
    ErrorLogListViewModel viewModel,
    bool isSelectionMode,
    bool isSelected,
    VoidCallback onToggleSelection,
  ) {
    return Dismissible(
      key: Key(errorLog.id),
      direction: isSelectionMode
          ? DismissDirection.none
          : DismissDirection.horizontal,
      background: Container(
        color: Colors.green,
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.only(left: UIConstants.paddingLarge),
        child: const Icon(Icons.bookmark, color: Colors.white, size: 32),
      ),
      secondaryBackground: Container(
        color: Colors.red,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: UIConstants.paddingLarge),
        child: const Icon(Icons.delete, color: Colors.white, size: 32),
      ),
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.endToStart) {
          // Delete
          return await _showDeleteConfirmation(context);
        } else {
          // Mark for revision
          final success = await viewModel.toggleMarkForRevision(
            errorLog.id,
            errorLog.isMarkedForRevision,
          );
          if (success && context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  errorLog.isMarkedForRevision
                      ? 'Removed from revision'
                      : 'Marked for revision',
                ),
              ),
            );
          }
          return false; // Don't dismiss, just update
        }
      },
      onDismissed: (direction) async {
        if (direction == DismissDirection.endToStart) {
          final success = await viewModel.deleteErrorLog(errorLog.id);
          if (success && context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Error log deleted')),
            );
          } else if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Failed to delete error log'),
                backgroundColor: Colors.red,
              ),
            );
          }
        }
      },
            child: Card(
              margin: const EdgeInsets.only(bottom: UIConstants.paddingMedium),
              color: isSelected
                  ? theme.colorScheme.primaryContainer.withOpacity(0.3)
                  : null,
              child: InkWell(
                onTap: isSelectionMode
                    ? onToggleSelection
                    : () {
                        context.push('/error-logs/${errorLog.id}');
                      },
                onLongPress: () {
                  if (!isSelectionMode) {
                    setState(() {
                      _isSelectionMode = true;
                      _selectedErrorLogIds.add(errorLog.id);
                    });
                  }
                },
          child: Padding(
            padding: const EdgeInsets.all(UIConstants.paddingMedium),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Subject icon
                CircleAvatar(
                  backgroundColor: _getSubjectColor(errorLog.subject)
                      .withOpacity(0.2),
                  child: Icon(
                    Icons.error_outline,
                    color: _getSubjectColor(errorLog.subject),
                  ),
                ),
                const SizedBox(width: UIConstants.paddingMedium),
                // Content
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Chapter and bookmark
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              errorLog.chapter,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (errorLog.isMarkedForRevision)
                            const Icon(
                              Icons.bookmark,
                              color: Colors.orange,
                              size: 20,
                            ),
                        ],
                      ),
                      const SizedBox(height: UIConstants.paddingSmall),
                      // Question preview or image thumbnail
                      if (errorLog.questionText != null &&
                          errorLog.questionText!.isNotEmpty)
                        Text(
                          errorLog.questionText!,
                          style: theme.textTheme.bodySmall,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        )
                      else if (errorLog.questionImageUrl != null &&
                          errorLog.questionImageUrl!.isNotEmpty)
                        SizedBox(
                          height: 60,
                          width: 60,
                          child: ClipRRect(
                            borderRadius:
                                BorderRadius.circular(UIConstants.radiusSmall),
                            child: CachedNetworkImage(
                              imageUrl: _getFullImageUrl(errorLog.questionImageUrl),
                              fit: BoxFit.cover,
                              placeholder: (context, url) => Container(
                                color: theme.colorScheme.surfaceVariant,
                                child: const Center(
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                ),
                              ),
                              errorWidget: (context, url, error) => Container(
                                color: theme.colorScheme.surfaceVariant,
                                child: const Icon(Icons.image_not_supported, size: 20),
                              ),
                            ),
                          ),
                        ),
                      const SizedBox(height: UIConstants.paddingSmall),
                      // Mistake category and attempts
                      Row(
                        children: [
                          Chip(
                            label: Text(
                              errorLog.mistakeCategory.displayName,
                              style: theme.textTheme.labelSmall,
                            ),
                            backgroundColor: theme.colorScheme.primaryContainer,
                            padding: EdgeInsets.zero,
                            materialTapTargetSize:
                                MaterialTapTargetSize.shrinkWrap,
                          ),
                          const SizedBox(width: UIConstants.paddingSmall),
                          Text(
                            '${errorLog.attemptCount} attempts',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: UIConstants.paddingSmall),
                      // Date
                      Text(
                        DateFormatter.formatRelativeTime(errorLog.createdAt),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showFilterBottomSheet(
    BuildContext context,
    ErrorLogListState state,
    ErrorLogListViewModel viewModel,
  ) {
    final selectedSubjects = List<Subject>.from(
      state.selectedSubjects ?? [],
    );
    final selectedChapters = List<String>.from(
      state.selectedChapters ?? [],
    );
    final selectedMistakeCategories = List<MistakeCategory>.from(
      state.selectedMistakeCategories ?? [],
    );
    AttemptCountFilter? attemptCountFilter = state.attemptCountFilter;
    DateTime? startDate = state.startDate;
    DateTime? endDate = state.endDate;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: DraggableScrollableSheet(
            initialChildSize: 0.9,
            minChildSize: 0.5,
            maxChildSize: 0.95,
            expand: false,
            builder: (context, scrollController) => Column(
              children: [
                // Header
                Padding(
                  padding: const EdgeInsets.all(UIConstants.paddingMedium),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Filters',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                ),
                const Divider(),
                // Filter content
                Expanded(
                  child: ListView(
                    controller: scrollController,
                    padding: const EdgeInsets.all(UIConstants.paddingMedium),
                    children: [
                      // Subjects
                      Text(
                        'Subjects',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: UIConstants.paddingSmall),
                      Wrap(
                        spacing: UIConstants.paddingSmall,
                        children: Subject.values.map((subject) {
                          final isSelected = selectedSubjects.contains(subject);
                          return FilterChip(
                            label: Text(subject.displayName),
                            selected: isSelected,
                            onSelected: (selected) {
                              setModalState(() {
                                if (selected) {
                                  selectedSubjects.add(subject);
                                } else {
                                  selectedSubjects.remove(subject);
                                }
                              });
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: UIConstants.paddingLarge),

                      // Chapters
                      Text(
                        'Chapters (Optional)',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: UIConstants.paddingSmall),
                      _ChapterFilterSection(
                        selectedChapters: selectedChapters,
                        selectedSubjects: selectedSubjects,
                        onChaptersChanged: (chapters) {
                          setModalState(() {
                            selectedChapters.clear();
                            selectedChapters.addAll(chapters);
                          });
                        },
                      ),
                      const SizedBox(height: UIConstants.paddingLarge),

                      // Mistake Categories
                      Text(
                        'Mistake Categories',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: UIConstants.paddingSmall),
                      Wrap(
                        spacing: UIConstants.paddingSmall,
                        children: MistakeCategory.values.map((category) {
                          final isSelected =
                              selectedMistakeCategories.contains(category);
                          return FilterChip(
                            label: Text(category.displayName),
                            selected: isSelected,
                            onSelected: (selected) {
                              setModalState(() {
                                if (selected) {
                                  selectedMistakeCategories.add(category);
                                } else {
                                  selectedMistakeCategories.remove(category);
                                }
                              });
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: UIConstants.paddingLarge),

                      // Attempt Count Filter
                      Text(
                        'Attempt Count',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: UIConstants.paddingSmall),
                      ...AttemptCountFilter.values.map((filter) {
                        return RadioListTile<AttemptCountFilter>(
                          title: Text(filter.displayName),
                          value: filter,
                          groupValue: attemptCountFilter,
                          onChanged: (value) {
                            setModalState(() {
                              attemptCountFilter = value;
                            });
                          },
                        );
                      }),
                      const SizedBox(height: UIConstants.paddingLarge),

                      // Date Range
                      Text(
                        'Date Range',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: UIConstants.paddingSmall),
                      ListTile(
                        title: const Text('Start Date'),
                        subtitle: Text(
                          startDate != null
                              ? DateFormatter.formatDate(startDate!)
                              : 'Not set',
                        ),
                        trailing: const Icon(Icons.calendar_today),
                        onTap: () async {
                          final date = await showDatePicker(
                            context: context,
                            initialDate: startDate ?? DateTime.now(),
                            firstDate: DateTime(2020),
                            lastDate: DateTime.now(),
                          );
                          if (date != null) {
                            setModalState(() {
                              startDate = date;
                            });
                          }
                        },
                      ),
                      ListTile(
                        title: const Text('End Date'),
                        subtitle: Text(
                          endDate != null
                              ? DateFormatter.formatDate(endDate!)
                              : 'Not set',
                        ),
                        trailing: const Icon(Icons.calendar_today),
                        onTap: () async {
                          final date = await showDatePicker(
                            context: context,
                            initialDate: endDate ?? DateTime.now(),
                            firstDate: startDate ?? DateTime(2020),
                            lastDate: DateTime.now(),
                          );
                          if (date != null) {
                            setModalState(() {
                              endDate = date;
                            });
                          }
                        },
                      ),
                    ],
                  ),
                ),
                // Action buttons
                Padding(
                  padding: const EdgeInsets.all(UIConstants.paddingMedium),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            setModalState(() {
                              selectedSubjects.clear();
                              selectedChapters.clear();
                              selectedMistakeCategories.clear();
                              attemptCountFilter = null;
                              startDate = null;
                              endDate = null;
                            });
                            viewModel.clearFilters();
                            Navigator.of(context).pop();
                          },
                          child: const Text('Clear All'),
                        ),
                      ),
                      const SizedBox(width: UIConstants.paddingMedium),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () {
                            viewModel.applyFilters(
                              subjects: selectedSubjects.isEmpty
                                  ? null
                                  : selectedSubjects,
                              chapters: selectedChapters.isEmpty
                                  ? null
                                  : selectedChapters,
                              mistakeCategories:
                                  selectedMistakeCategories.isEmpty
                                      ? null
                                      : selectedMistakeCategories,
                              attemptCountFilter: attemptCountFilter,
                              startDate: startDate,
                              endDate: endDate,
                            );
                            Navigator.of(context).pop();
                          },
                          child: const Text('Apply'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  bool _hasActiveFilters(ErrorLogListState state) {
    return (state.selectedSubjects?.isNotEmpty == true) ||
        (state.selectedChapters?.isNotEmpty == true) ||
        (state.selectedMistakeCategories?.isNotEmpty == true) ||
        state.attemptCountFilter != null ||
        state.startDate != null ||
        state.endDate != null ||
        (state.searchQuery?.isNotEmpty == true);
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
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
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
    
    // Otherwise, construct full URL
    return '${AppConfig.questionImagesBaseUrl}$imageUrl';
  }
}

/// Chapter Filter Section Widget
class _ChapterFilterSection extends ConsumerStatefulWidget {
  final List<String> selectedChapters;
  final List<Subject> selectedSubjects;
  final ValueChanged<List<String>> onChaptersChanged;

  const _ChapterFilterSection({
    required this.selectedChapters,
    required this.selectedSubjects,
    required this.onChaptersChanged,
  });

  @override
  ConsumerState<_ChapterFilterSection> createState() =>
      _ChapterFilterSectionState();
}

class _ChapterFilterSectionState
    extends ConsumerState<_ChapterFilterSection> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  List<String> _suggestions = [];
  bool _isLoadingSuggestions = false;
  Timer? _debounceTimer;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 300), () {
      _fetchSuggestions();
    });
  }

  Future<void> _fetchSuggestions() async {
    final query = _searchController.text.trim();

    if (query.length < 2 || widget.selectedSubjects.isEmpty) {
      setState(() {
        _suggestions = [];
      });
      return;
    }

    setState(() {
      _isLoadingSuggestions = true;
    });

    try {
      final repository = ref.read(errorLogRepositoryProvider);
      // Fetch suggestions for first selected subject
      final subject = widget.selectedSubjects.first;
      final suggestions = await repository.getChapterSuggestions(
        subject: subject.value,
        search: query,
        limit: 20,
      );

      if (mounted) {
        setState(() {
          _suggestions = suggestions;
          _isLoadingSuggestions = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _suggestions = [];
          _isLoadingSuggestions = false;
        });
      }
    }
  }

  void _selectChapter(String chapter) {
    if (!widget.selectedChapters.contains(chapter)) {
      final updated = List<String>.from(widget.selectedChapters)..add(chapter);
      widget.onChaptersChanged(updated);
      _searchController.clear();
      setState(() {
        _suggestions = [];
      });
      _searchFocusNode.unfocus();
    }
  }

  void _removeChapter(String chapter) {
    final updated = List<String>.from(widget.selectedChapters)..remove(chapter);
    widget.onChaptersChanged(updated);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _searchController,
          focusNode: _searchFocusNode,
          decoration: InputDecoration(
            labelText: 'Search chapters',
            hintText: 'Type to search...',
            suffixIcon: _isLoadingSuggestions
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: Padding(
                      padding: EdgeInsets.all(12.0),
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : null,
          ),
          enabled: widget.selectedSubjects.isNotEmpty,
        ),
        if (_suggestions.isNotEmpty) ...[
          const SizedBox(height: UIConstants.paddingSmall),
          Container(
            constraints: const BoxConstraints(maxHeight: 200),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey),
              borderRadius: BorderRadius.circular(UIConstants.radiusMedium),
            ),
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: _suggestions.length,
              itemBuilder: (context, index) {
                final suggestion = _suggestions[index];
                return ListTile(
                  dense: true,
                  title: Text(suggestion),
                  onTap: () => _selectChapter(suggestion),
                );
              },
            ),
          ),
        ],
        if (widget.selectedChapters.isNotEmpty) ...[
          const SizedBox(height: UIConstants.paddingSmall),
          Wrap(
            spacing: UIConstants.paddingSmall,
            runSpacing: UIConstants.paddingSmall,
            children: widget.selectedChapters.map((chapter) {
              return Chip(
                label: Text(chapter),
                onDeleted: () => _removeChapter(chapter),
              );
            }).toList(),
          ),
        ],
      ],
    );
  }
}
