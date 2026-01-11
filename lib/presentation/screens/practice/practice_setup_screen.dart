import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/utils/constants.dart';
import '../../../data/models/practice_session_model.dart';
import '../../../data/repositories/error_log_repository.dart';
import '../../viewmodels/practice_session_viewmodel.dart';
import '../../widgets/bottom_navigation_bar.dart' as nav;

/// Practice Session Setup Screen
/// 
/// Purpose: Configure practice session filters
/// 
/// Features:
/// - Session type selector (Practice/Revision toggle)
/// - Subject multi-select chips
/// - Chapter multi-select with search
/// - Mistake category multi-select
/// - Attempt count filter (radio buttons)
/// - Number of questions slider (5-50)
/// - Available questions count display
/// - "Start Session" button (disabled if insufficient questions)
class PracticeSetupScreen extends ConsumerStatefulWidget {
  const PracticeSetupScreen({super.key});

  @override
  ConsumerState<PracticeSetupScreen> createState() =>
      _PracticeSetupScreenState();
}

class _PracticeSetupScreenState
    extends ConsumerState<PracticeSetupScreen> {
  // Session type
  SessionType _sessionType = SessionType.practice;

  // Filters
  final Set<Subject> _selectedSubjects = {};
  final Set<String> _selectedChapters = {};
  final Set<MistakeCategory> _selectedMistakeCategories = {};
  AttemptCountFilter? _attemptCountFilter;
  int _numberOfQuestions = 20;

  // Chapter search
  final TextEditingController _chapterSearchController =
      TextEditingController();
  final FocusNode _chapterSearchFocusNode = FocusNode();
  List<String> _chapterSuggestions = [];
  bool _isLoadingSuggestions = false;
  Timer? _debounceTimer;

  // Available questions count
  int? _availableQuestionsCount;
  bool _isCheckingAvailability = false;

  @override
  void initState() {
    super.initState();
    _chapterSearchController.addListener(_onChapterSearchChanged);
    // Check availability when filters change
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAvailableQuestions();
    });
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _chapterSearchController.dispose();
    _chapterSearchFocusNode.dispose();
    super.dispose();
  }

  void _onChapterSearchChanged() {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 300), () {
      _fetchChapterSuggestions();
    });
  }

  Future<void> _fetchChapterSuggestions() async {
    final query = _chapterSearchController.text.trim();

    if (query.length < 2 || _selectedSubjects.isEmpty) {
      setState(() {
        _chapterSuggestions = [];
      });
      return;
    }

    setState(() {
      _isLoadingSuggestions = true;
    });

    try {
      final repository = ref.read(errorLogRepositoryProvider);
      // Fetch suggestions for first selected subject
      final subject = _selectedSubjects.first;
      final suggestions = await repository.getChapterSuggestions(
        subject: subject.value,
        search: query,
        limit: 20,
      );

      if (mounted) {
        setState(() {
          _chapterSuggestions = suggestions;
          _isLoadingSuggestions = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _chapterSuggestions = [];
          _isLoadingSuggestions = false;
        });
      }
    }
  }

  void _selectChapter(String chapter) {
    setState(() {
      _selectedChapters.add(chapter);
      _chapterSearchController.clear();
      _chapterSuggestions = [];
    });
    _chapterSearchFocusNode.unfocus();
    _checkAvailableQuestions();
  }

  void _removeChapter(String chapter) {
    setState(() {
      _selectedChapters.remove(chapter);
    });
    _checkAvailableQuestions();
  }

  Future<void> _checkAvailableQuestions() async {
    // Check if we have any filters selected
    final hasFilters = _selectedSubjects.isNotEmpty ||
        _selectedChapters.isNotEmpty ||
        _selectedMistakeCategories.isNotEmpty;

    if (!hasFilters) {
      setState(() {
        _availableQuestionsCount = null;
        _isCheckingAvailability = false;
        // Reset to default if no filters
        if (_numberOfQuestions > 50) {
          _numberOfQuestions = 20;
        }
      });
      return;
    }

    // Don't check availability automatically - it will be checked when user tries to start
    // The available count will be extracted from error messages
    setState(() {
      _availableQuestionsCount = null;
      _isCheckingAvailability = false;
    });
  }

  bool get _canStartSession {
    // At least one filter must be selected
    final hasFilters = _selectedSubjects.isNotEmpty ||
        _selectedChapters.isNotEmpty ||
        _selectedMistakeCategories.isNotEmpty;

    if (!hasFilters) return false;

    // If we know the available count, validate against it
    if (_availableQuestionsCount != null) {
      return _numberOfQuestions <= _availableQuestionsCount! &&
          _numberOfQuestions >= 5;
    }

    // If we don't know the count yet, allow if not checking
    return !_isCheckingAvailability && _numberOfQuestions >= 5;
  }

  String? get _validationError {
    if (_selectedSubjects.isEmpty &&
        _selectedChapters.isEmpty &&
        _selectedMistakeCategories.isEmpty) {
      return 'Please select at least one filter (Subject, Chapter, or Mistake Category)';
    }

    if (_availableQuestionsCount != null &&
        _numberOfQuestions > _availableQuestionsCount!) {
      return 'Requested ${_numberOfQuestions} questions, but only $_availableQuestionsCount available';
    }

    if (_numberOfQuestions < 5) {
      return 'Minimum 5 questions required';
    }

    return null;
  }

  Future<void> _startSession() async {
    if (!_canStartSession) return;

    final filters = SessionFilters(
      numberOfQuestions: _numberOfQuestions,
      subjects: _selectedSubjects.isEmpty
          ? null
          : _selectedSubjects.map((s) => s.value).toList(),
      chapters:
          _selectedChapters.isEmpty ? null : _selectedChapters.toList(),
      mistakeCategories: _selectedMistakeCategories.isEmpty
          ? null
          : _selectedMistakeCategories.map((c) => c.value).toList(),
      attemptCountFilter: _attemptCountFilter,
    );

    final viewModel = ref.read(practiceSessionViewModelProvider.notifier);
    
    // Clear any existing session before creating new one
    viewModel.clearCurrentSession();
    
    final session = await viewModel.createSession(
      sessionType: _sessionType,
      filters: filters,
    );

    if (session != null && mounted) {
      // Navigate to practice session screen
      print('✅ Session created successfully: ${session.id}');
      print('📍 Navigating to: /practice/session/${session.id}');
      
      // Verify session is in viewModel state
      final viewModelState = ref.read(practiceSessionViewModelProvider);
      print('📊 ViewModel session ID: ${viewModelState.currentSession?.id}');
      print('📊 Expected session ID: ${session.id}');
      print('📊 Match: ${viewModelState.currentSession?.id == session.id}');
      
      // Ensure session is set in viewModel - wait if needed
      int retries = 0;
      while (viewModelState.currentSession?.id != session.id && retries < 5 && mounted) {
        print('⚠️ Session not yet in viewModel state, waiting... (retry $retries)');
        await Future.delayed(const Duration(milliseconds: 100));
        final updatedState = ref.read(practiceSessionViewModelProvider);
        if (updatedState.currentSession?.id == session.id) {
          print('✅ Session now in viewModel state');
          break;
        }
        retries++;
      }
      
      // Navigate to practice session screen
      if (mounted) {
        final routePath = '/practice/session/${session.id}';
        print('📍 Final navigation to route: $routePath');
        print('📊 Final viewModel session: ${ref.read(practiceSessionViewModelProvider).currentSession?.id}');
        
        // Navigate using GoRouter
        context.go(routePath);
        print('✅ Navigation command executed');
      }
    } else if (mounted) {
      print('❌ Session creation returned null');
      print('📊 ViewModel state: ${ref.read(practiceSessionViewModelProvider).error}');
      // Show error with better handling
      final error = ref.read(practiceSessionViewModelProvider).error;
      final errorMessage = error ?? 'Failed to create practice session';
      
      // Check if it's an insufficient questions error
      final isInsufficientQuestions = errorMessage.toLowerCase().contains('insufficient') ||
          errorMessage.toLowerCase().contains('only') && errorMessage.toLowerCase().contains('available');
      
      if (isInsufficientQuestions && mounted) {
        // Extract available count from error message if possible
        final match = RegExp(r'Only (\d+) questions? available').firstMatch(errorMessage);
        final availableCount = match != null ? int.tryParse(match.group(1)!) : null;
        
        // Show dialog with option to adjust
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Insufficient Questions'),
            content: Text(
              availableCount != null
                  ? 'Only $availableCount questions available matching your criteria. Would you like to adjust the number of questions to $availableCount?'
                  : errorMessage,
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancel'),
              ),
              if (availableCount != null)
                ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                    setState(() {
                      _numberOfQuestions = availableCount;
                    });
                    // Retry with adjusted count
                    _startSession();
                  },
                  child: const Text('Adjust & Retry'),
                ),
            ],
          ),
        );
      } else {
        // Show regular error snackbar
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final viewModelState = ref.watch(practiceSessionViewModelProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Practice Setup'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(UIConstants.paddingMedium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Session Type Selector
            Card(
              child: Padding(
                padding: const EdgeInsets.all(UIConstants.paddingMedium),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Session Type',
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: UIConstants.paddingMedium),
                    SegmentedButton<SessionType>(
                      segments: SessionType.values
                          .map((type) => ButtonSegment<SessionType>(
                                value: type,
                                label: Text(type.displayName),
                              ))
                          .toList(),
                      selected: {_sessionType},
                      onSelectionChanged: (Set<SessionType> selection) {
                        setState(() {
                          _sessionType = selection.first;
                        });
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: UIConstants.paddingMedium),

            // Subject Selector
            Card(
              child: Padding(
                padding: const EdgeInsets.all(UIConstants.paddingMedium),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Subjects',
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: UIConstants.paddingSmall),
                    Wrap(
                      spacing: UIConstants.paddingSmall,
                      runSpacing: UIConstants.paddingSmall,
                      children: Subject.values.map((subject) {
                        final isSelected = _selectedSubjects.contains(subject);
                        return FilterChip(
                          label: Text(subject.displayName),
                          selected: isSelected,
                          onSelected: (selected) {
                            setState(() {
                              if (selected) {
                                _selectedSubjects.add(subject);
                              } else {
                                _selectedSubjects.remove(subject);
                              }
                            });
                            _checkAvailableQuestions();
                          },
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: UIConstants.paddingMedium),

            // Chapter Selector
            Card(
              child: Padding(
                padding: const EdgeInsets.all(UIConstants.paddingMedium),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Chapters (Optional)',
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: UIConstants.paddingSmall),
                    TextField(
                      controller: _chapterSearchController,
                      focusNode: _chapterSearchFocusNode,
                      decoration: InputDecoration(
                        labelText: 'Search chapters',
                        hintText: 'Type to search...',
                        suffixIcon: _isLoadingSuggestions
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: Padding(
                                  padding: EdgeInsets.all(12.0),
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                              )
                            : null,
                      ),
                    ),
                    if (_chapterSuggestions.isNotEmpty) ...[
                      const SizedBox(height: UIConstants.paddingSmall),
                      Container(
                        constraints: const BoxConstraints(maxHeight: 200),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey),
                          borderRadius: BorderRadius.circular(
                            UIConstants.radiusMedium,
                          ),
                        ),
                        child: ListView.builder(
                          shrinkWrap: true,
                          itemCount: _chapterSuggestions.length,
                          itemBuilder: (context, index) {
                            final suggestion = _chapterSuggestions[index];
                            return ListTile(
                              title: Text(suggestion),
                              onTap: () => _selectChapter(suggestion),
                            );
                          },
                        ),
                      ),
                    ],
                    if (_selectedChapters.isNotEmpty) ...[
                      const SizedBox(height: UIConstants.paddingSmall),
                      Wrap(
                        spacing: UIConstants.paddingSmall,
                        runSpacing: UIConstants.paddingSmall,
                        children: _selectedChapters.map((chapter) {
                          return Chip(
                            label: Text(chapter),
                            onDeleted: () => _removeChapter(chapter),
                          );
                        }).toList(),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: UIConstants.paddingMedium),

            // Mistake Category Selector
            Card(
              child: Padding(
                padding: const EdgeInsets.all(UIConstants.paddingMedium),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Mistake Categories (Optional)',
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: UIConstants.paddingSmall),
                    Wrap(
                      spacing: UIConstants.paddingSmall,
                      runSpacing: UIConstants.paddingSmall,
                      children: MistakeCategory.values.map((category) {
                        final isSelected =
                            _selectedMistakeCategories.contains(category);
                        return FilterChip(
                          label: Text(category.displayName),
                          selected: isSelected,
                          onSelected: (selected) {
                            setState(() {
                              if (selected) {
                                _selectedMistakeCategories.add(category);
                              } else {
                                _selectedMistakeCategories.remove(category);
                              }
                            });
                            _checkAvailableQuestions();
                          },
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: UIConstants.paddingMedium),

            // Attempt Count Filter
            Card(
              child: Padding(
                padding: const EdgeInsets.all(UIConstants.paddingMedium),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Attempt Count Filter (Optional)',
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: UIConstants.paddingSmall),
                    ...AttemptCountFilter.values.map((filter) {
                      return RadioListTile<AttemptCountFilter>(
                        title: Text(filter.displayName),
                        value: filter,
                        groupValue: _attemptCountFilter,
                        onChanged: (value) {
                          setState(() {
                            _attemptCountFilter = value;
                          });
                          _checkAvailableQuestions();
                        },
                      );
                    }),
                    if (_attemptCountFilter != null)
                      TextButton(
                        onPressed: () {
                          setState(() {
                            _attemptCountFilter = null;
                          });
                          _checkAvailableQuestions();
                        },
                        child: const Text('Clear'),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: UIConstants.paddingMedium),

            // Number of Questions Slider
            Card(
              child: Padding(
                padding: const EdgeInsets.all(UIConstants.paddingMedium),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Number of Questions',
                          style: theme.textTheme.titleMedium,
                        ),
                        Text(
                          '$_numberOfQuestions',
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    Slider(
                      value: _numberOfQuestions.toDouble(),
                      min: 5,
                      max: _availableQuestionsCount != null
                          ? _availableQuestionsCount!.toDouble().clamp(5, 50)
                          : 50.0,
                      divisions: ((_availableQuestionsCount != null
                                  ? _availableQuestionsCount!.clamp(5, 50)
                                  : 50) -
                              5)
                          .clamp(0, 45),
                      label: '$_numberOfQuestions',
                      onChanged: (value) {
                        final newValue = value.toInt();
                        // Ensure value doesn't exceed available count
                        final maxValue = _availableQuestionsCount != null
                            ? _availableQuestionsCount!.clamp(5, 50)
                            : 50;
                        setState(() {
                          _numberOfQuestions = newValue.clamp(5, maxValue);
                        });
                      },
                    ),
                    if (_availableQuestionsCount != null)
                      Padding(
                        padding: const EdgeInsets.only(top: UIConstants.paddingSmall),
                        child: Text(
                          'Maximum ${_availableQuestionsCount} questions available',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: _numberOfQuestions > _availableQuestionsCount!
                                ? theme.colorScheme.error
                                : theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      )
                    else if (_isCheckingAvailability)
                      Padding(
                        padding: const EdgeInsets.only(top: UIConstants.paddingSmall),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  theme.colorScheme.primary,
                                ),
                              ),
                            ),
                            const SizedBox(width: UIConstants.paddingSmall),
                            Text(
                              'Checking available questions...',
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
            const SizedBox(height: UIConstants.paddingMedium),

            // Validation Error Message
            if (_validationError != null)
              Card(
                color: theme.colorScheme.errorContainer,
                child: Padding(
                  padding: const EdgeInsets.all(UIConstants.paddingMedium),
                  child: Row(
                    children: [
                      Icon(
                        Icons.error_outline,
                        color: theme.colorScheme.onErrorContainer,
                      ),
                      const SizedBox(width: UIConstants.paddingSmall),
                      Expanded(
                        child: Text(
                          _validationError!,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onErrorContainer,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            if (_validationError != null)
              const SizedBox(height: UIConstants.paddingSmall),

            // Start Session Button
            ElevatedButton(
              onPressed: viewModelState.isLoading || !_canStartSession
                  ? null
                  : _startSession,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  vertical: UIConstants.paddingMedium,
                ),
              ),
              child: viewModelState.isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Start Session'),
            ),
            const SizedBox(height: UIConstants.paddingMedium),
          ],
        ),
      ),
      bottomNavigationBar: const nav.BottomNavigationBarWidget(
        currentIndex: 2,
      ),
    );
  }
}
