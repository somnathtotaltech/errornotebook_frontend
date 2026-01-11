import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../../../core/utils/constants.dart';
import '../../../core/config/app_config.dart';
import '../../../data/models/practice_session_model.dart';
import '../../../data/datasources/remote/practice_session_api_service.dart';
import '../../viewmodels/practice_session_viewmodel.dart';
import '../../widgets/image_viewer.dart';

/// Practice Session Screen
/// 
/// Purpose: Solve questions one at a time
/// 
/// Features:
/// - Question display (text + image with zoom)
/// - Answer options (A, B, C, D)
/// - Swipe gestures for navigation
/// - Timer (optional)
/// - Notes section
/// - Progress indicator
/// - Solution reveal after submission
/// - Auto-save progress
class PracticeSessionScreen extends ConsumerStatefulWidget {
  final String sessionId;

  const PracticeSessionScreen({
    super.key,
    required this.sessionId,
  });

  @override
  ConsumerState<PracticeSessionScreen> createState() =>
      _PracticeSessionScreenState();
}

class _PracticeSessionScreenState
    extends ConsumerState<PracticeSessionScreen> {
  final PageController _pageController = PageController();
  final TextEditingController _notesController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  bool _showTimer = false;
  bool _showSolution = false;
  bool _showNotes = false;
  String? _selectedAnswer;
  AttemptResponse? _lastAttempt;
  Timer? _timer;
  Duration _elapsedTime = Duration.zero;
  DateTime? _questionStartTime;

  @override
  void initState() {
    super.initState();
    // Delay to ensure ref is available
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeSession();
    });
  }

  Future<void> _initializeSession() async {
    print('🔄 PracticeSessionScreen initializing for session: ${widget.sessionId}');
    // Check if session is already loaded in viewModel
    final currentState = ref.read(practiceSessionViewModelProvider);
    print('📊 Current viewModel state - session ID: ${currentState.currentSession?.id}, loading: ${currentState.isLoading}, error: ${currentState.error}');
    
    if (currentState.currentSession?.id == widget.sessionId) {
      print('✅ Session already in viewModel, skipping reload');
      // Session is already loaded, just set up the UI
      final session = currentState.currentSession!;
      if (mounted) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_pageController.hasClients && session.currentQuestionIndex > 0) {
            _pageController.jumpToPage(session.currentQuestionIndex);
          }
        });
        _startQuestionTimer();
      }
    } else {
      print('📥 Session not found in viewModel, loading from API...');
      // Load the session
      await _loadSession();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    _notesController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadSession() async {
    print('📥 _loadSession called for: ${widget.sessionId}');
    final viewModel = ref.read(practiceSessionViewModelProvider.notifier);
    final currentState = ref.read(practiceSessionViewModelProvider);
    
    // If we already have the session with the correct ID, don't reload
    if (currentState.currentSession?.id == widget.sessionId) {
      print('✅ Session already loaded in viewModel: ${widget.sessionId}');
      final session = currentState.currentSession!;
      if (mounted) {
        // Navigate to current question index after PageView is built
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_pageController.hasClients && session.currentQuestionIndex > 0) {
            _pageController.jumpToPage(session.currentQuestionIndex);
          }
        });
        _startQuestionTimer();
      }
      return;
    }
    
    // Otherwise, load the session from API
    print('📥 Loading session from API: ${widget.sessionId}');
    await viewModel.loadSession(widget.sessionId);

    final session = ref.read(practiceSessionViewModelProvider).currentSession;
    print('📊 After loadSession - session: ${session?.id}, error: ${ref.read(practiceSessionViewModelProvider).error}');
    
    if (session != null && mounted) {
      print('✅ Session loaded successfully: ${session.id}');
      // Navigate to current question index after PageView is built
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_pageController.hasClients && session.currentQuestionIndex > 0) {
          _pageController.jumpToPage(session.currentQuestionIndex);
        }
      });
      _startQuestionTimer();
    } else {
      print('❌ Failed to load session: ${widget.sessionId}');
      print('📊 Error: ${ref.read(practiceSessionViewModelProvider).error}');
    }
  }

  void _startQuestionTimer() {
    _questionStartTime = DateTime.now();
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() {
          _elapsedTime = DateTime.now().difference(_questionStartTime!);
        });
      }
    });
  }

  void _stopTimer() {
    _timer?.cancel();
    _elapsedTime = Duration.zero;
  }

  SessionQuestion? get _currentQuestion {
    final session = ref.read(practiceSessionViewModelProvider).currentSession;
    if (session == null) return null;
    final index = _pageController.hasClients
        ? _pageController.page?.round() ?? session.currentQuestionIndex
        : session.currentQuestionIndex;
    if (index >= 0 && index < session.questions.length) {
      return session.questions[index];
    }
    return null;
  }

  SessionAttempt? _getAttemptForQuestion(SessionQuestion question) {
    final session = ref.read(practiceSessionViewModelProvider).currentSession;
    if (session == null) return null;
    try {
      return session.attempts.firstWhere(
        (attempt) => attempt.questionId == question.questionId,
      );
    } catch (e) {
      return null;
    }
  }

  Future<void> _onPageChanged(int index) async {
    final viewModel = ref.read(practiceSessionViewModelProvider.notifier);
    await viewModel.updateProgress(index);

    // Reset UI state for new question
    setState(() {
      _selectedAnswer = null;
      _showSolution = false;
      _lastAttempt = null;
      _notesController.clear();
    });

    _startQuestionTimer();
  }

  Future<void> _submitAnswer(AttemptStatus status) async {
    final question = _currentQuestion;
    if (question == null) return;

    final viewModel = ref.read(practiceSessionViewModelProvider.notifier);
    final timeSpent = _elapsedTime.inSeconds;

    final attempt = await viewModel.submitAttempt(
      questionId: question.questionId,
      selectedAnswer: _selectedAnswer,
      status: status,
      notes: _notesController.text.trim().isEmpty
          ? null
          : _notesController.text.trim(),
      timeSpent: timeSpent > 0 ? timeSpent : null,
    );

    if (attempt != null && mounted) {
      setState(() {
        _lastAttempt = attempt;
        _showSolution = true;
      });
      _stopTimer();
    }
  }

  Future<void> _handleExit() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Exit Session'),
        content: const Text(
          'Are you sure you want to exit? Your progress will be saved.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Exit'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      context.go('/practice/setup');
    }
  }

  Future<void> _completeSession() async {
    final viewModel = ref.read(practiceSessionViewModelProvider.notifier);
    final completed = await viewModel.completeSession();

    if (completed != null && mounted) {
      context.go('/practice/session/${widget.sessionId}/summary');
    }
  }

  void _navigateToQuestion(int index) {
    if (_pageController.hasClients) {
      _pageController.animateToPage(
        index,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  /// Fix question image URL to handle localhost and duplicate paths
  /// 
  /// Handles:
  /// - Replacing localhost/127.0.0.1 with correct host from AppConfig
  /// - Fixing duplicate /api/v1/files paths
  /// - Constructing full URL from relative paths
  String _getFixedImageUrl(String? imageUrl) {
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
      
      // Fix duplicate /api/v1/files paths if present
      return fixedUrl.replaceAll('/api/v1/files/api/v1/files', '/api/v1/files');
    }
    
    // If it's a relative path starting with /api/v1/files, construct full URL
    if (imageUrl.startsWith('/api/v1/files/')) {
      final baseUrl = AppConfig.baseUrl;
      final baseUri = Uri.parse(baseUrl);
      final baseHost = '${baseUri.scheme}://${baseUri.host}:${baseUri.port}';
      return '$baseHost$imageUrl';
    }
    
    // Otherwise, construct full URL from base URL (assume it's just a filename)
    return '${AppConfig.questionImagesBaseUrl}$imageUrl';
  }

  @override
  Widget build(BuildContext context) {
    final viewModelState = ref.watch(practiceSessionViewModelProvider);
    final session = viewModelState.currentSession;

    print('🏗️ PracticeSessionScreen build - session: ${session?.id}, loading: ${viewModelState.isLoading}, error: ${viewModelState.error}');
    print('🏗️ Expected session ID: ${widget.sessionId}');
    print('🏗️ Session match: ${session?.id == widget.sessionId}');

    // If session is null or doesn't match, show loading/error state
    if (session == null || session.id != widget.sessionId) {
      print('⚠️ Session is null or doesn\'t match in build');
      // If we're loading and the session ID matches what we expect, show loading
      if (viewModelState.isLoading) {
        print('⏳ Showing loading state');
        return Scaffold(
          appBar: AppBar(title: const Text('Practice Session')),
          body: const Center(
            child: CircularProgressIndicator(),
          ),
        );
      }
      
      // Otherwise show error
      print('❌ Showing error state');
      return Scaffold(
        appBar: AppBar(title: const Text('Practice Session')),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 48),
              const SizedBox(height: 16),
              Text(viewModelState.error ?? 'Failed to load session'),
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

    print('✅ Session found and matches, showing session screen');

    final currentIndex = _pageController.hasClients
        ? _pageController.page?.round() ?? session.currentQuestionIndex
        : session.currentQuestionIndex;

    return Scaffold(
      appBar: AppBar(
        title: Text('Question ${currentIndex + 1} of ${session.totalQuestions}'),
        actions: [
          if (_showTimer)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Center(
                child: Text(
                  '${_elapsedTime.inMinutes}:${(_elapsedTime.inSeconds % 60).toString().padLeft(2, '0')}',
                  style: const TextStyle(fontSize: 16),
                ),
              ),
            ),
          IconButton(
            icon: Icon(_showTimer ? Icons.timer_off : Icons.timer),
            onPressed: () {
              setState(() {
                _showTimer = !_showTimer;
                if (_showTimer) {
                  _startQuestionTimer();
                } else {
                  _stopTimer();
                }
              });
            },
            tooltip: _showTimer ? 'Hide Timer' : 'Show Timer',
          ),
          IconButton(
            icon: const Icon(Icons.close),
            onPressed: _handleExit,
            tooltip: 'Exit Session',
          ),
        ],
      ),
      body: Column(
        children: [
          // Progress Indicator
          LinearProgressIndicator(
            value: session.progressPercentage,
            minHeight: 4,
          ),
          // Question Content
          Expanded(
            child: PageView.builder(
              controller: _pageController,
              itemCount: session.questions.length,
              onPageChanged: _onPageChanged,
              itemBuilder: (context, index) {
                final q = session.questions[index];
                final qAttempt = _getAttemptForQuestion(q);
                return _buildQuestionContent(q, qAttempt);
              },
            ),
          ),
          // Navigation and Actions
          _buildBottomActions(session, currentIndex),
        ],
      ),
    );
  }

  Widget _buildQuestionContent(SessionQuestion question, SessionAttempt? attempt) {
    final hasAttempt = attempt != null && attempt.attemptId != null;
    // Show solution if we just submitted an attempt or if there's an existing attempt
    final showSolution = _showSolution || (hasAttempt && _lastAttempt == null);

    return SingleChildScrollView(
      controller: _scrollController,
      padding: const EdgeInsets.all(UIConstants.paddingMedium),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Question Text
          if (question.questionText != null) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(UIConstants.paddingMedium),
                child: Text(
                  question.questionText!,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ),
            ),
            const SizedBox(height: UIConstants.paddingMedium),
          ],

          // Question Image
          if (question.questionImageUrl != null) ...[
            Builder(
              builder: (context) {
                final fixedImageUrl = _getFixedImageUrl(question.questionImageUrl);
                return GestureDetector(
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => ImageViewerWidget(
                          imageUrl: fixedImageUrl,
                        ),
                      ),
                    );
                  },
                  child: Card(
                    clipBehavior: Clip.antiAlias,
                    child: CachedNetworkImage(
                      imageUrl: fixedImageUrl,
                      placeholder: (context, url) => const Center(
                        child: CircularProgressIndicator(),
                      ),
                      errorWidget: (context, url, error) => const Icon(Icons.error),
                      fit: BoxFit.contain,
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: UIConstants.paddingMedium),
          ],

          // Answer Options
          if (!showSolution) ...[
            Text(
              'Select Answer',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: UIConstants.paddingSmall),
            ...['A', 'B', 'C', 'D'].map((option) {
              return Card(
                margin: const EdgeInsets.only(bottom: UIConstants.paddingSmall),
                child: RadioListTile<String>(
                  title: Text('Option $option'),
                  value: option,
                  groupValue: _selectedAnswer,
                  onChanged: (value) {
                    setState(() {
                      _selectedAnswer = value;
                    });
                  },
                ),
              );
            }),
          ],

          // Solution Display
          if (showSolution) ...[
            Builder(
              builder: (context) {
                // Use last attempt if available (just submitted), otherwise use existing attempt
                final isCorrect = _lastAttempt != null
                    ? _lastAttempt!.isCorrect
                    : (attempt?.isCorrect ?? false);
                final correctOption = _lastAttempt != null
                    ? _lastAttempt!.correctOption
                    : question.correctOption;
                final solutionExplanation = _lastAttempt != null
                    ? _lastAttempt!.solutionExplanation
                    : question.solutionExplanation;

                return Card(
                  color: isCorrect
                      ? Colors.green.withOpacity(0.1)
                      : Colors.red.withOpacity(0.1),
                  child: Padding(
                    padding: const EdgeInsets.all(UIConstants.paddingMedium),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              isCorrect
                                  ? Icons.check_circle
                                  : Icons.cancel,
                              color: isCorrect
                                  ? Colors.green
                                  : Colors.red,
                            ),
                            const SizedBox(width: UIConstants.paddingSmall),
                            Text(
                              isCorrect
                                  ? 'Correct!'
                                  : 'Incorrect',
                              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                    color: isCorrect
                                        ? Colors.green
                                        : Colors.red,
                                  ),
                            ),
                          ],
                        ),
                        const SizedBox(height: UIConstants.paddingSmall),
                        Text(
                          'Correct Answer: $correctOption',
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                        if (solutionExplanation != null && solutionExplanation.isNotEmpty) ...[
                          const SizedBox(height: UIConstants.paddingSmall),
                          Text(
                            solutionExplanation,
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: UIConstants.paddingMedium),
          ],

          // Notes Section
          ExpansionTile(
            title: const Text('Notes (Optional)'),
            initiallyExpanded: _showNotes,
            onExpansionChanged: (expanded) {
              setState(() {
                _showNotes = expanded;
              });
            },
            children: [
              Padding(
                padding: const EdgeInsets.all(UIConstants.paddingMedium),
                child: TextField(
                  controller: _notesController,
                  decoration: const InputDecoration(
                    hintText: 'Add notes about this question...',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 4,
                  textInputAction: TextInputAction.newline,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBottomActions(PracticeSessionModel session, int currentIndex) {
    final isLastQuestion = currentIndex >= session.questions.length - 1;
    final question = currentIndex < session.questions.length
        ? session.questions[currentIndex]
        : null;
    final attempt = question != null ? _getAttemptForQuestion(question) : null;
    final hasAttempt = attempt != null && attempt.attemptId != null;

    return Container(
      padding: const EdgeInsets.all(UIConstants.paddingMedium),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 4,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Action Buttons
          if (!_showSolution) ...[
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _selectedAnswer == null
                        ? null
                        : () => _submitAnswer(AttemptStatus.solvedCorrectly),
                    icon: const Icon(Icons.check),
                    label: const Text('Mark as Solved'),
                  ),
                ),
                const SizedBox(width: UIConstants.paddingSmall),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _submitAnswer(AttemptStatus.unableToSolve),
                    icon: const Icon(Icons.help_outline),
                    label: const Text('Unable to Solve'),
                  ),
                ),
              ],
            ),
          ] else ...[
            ElevatedButton(
              onPressed: () {
                setState(() {
                  _showSolution = false;
                });
                if (isLastQuestion) {
                  _completeSession();
                } else {
                  _navigateToQuestion(currentIndex + 1);
                }
              },
              child: Text(isLastQuestion ? 'Complete Session' : 'Continue'),
            ),
          ],
          const SizedBox(height: UIConstants.paddingSmall),
          // Navigation Buttons
          Row(
            children: [
              IconButton(
                onPressed: currentIndex > 0
                    ? () => _navigateToQuestion(currentIndex - 1)
                    : null,
                icon: const Icon(Icons.arrow_back),
                tooltip: 'Previous',
              ),
              Expanded(
                child: Slider(
                  value: currentIndex.toDouble(),
                  min: 0,
                  max: (session.questions.length - 1).toDouble(),
                  divisions: session.questions.length - 1,
                  label: 'Question ${currentIndex + 1}',
                  onChanged: (value) {
                    _navigateToQuestion(value.toInt());
                  },
                ),
              ),
              IconButton(
                onPressed: currentIndex < session.questions.length - 1
                    ? () => _navigateToQuestion(currentIndex + 1)
                    : null,
                icon: const Icon(Icons.arrow_forward),
                tooltip: 'Next',
              ),
            ],
          ),
        ],
      ),
    );
  }
}
