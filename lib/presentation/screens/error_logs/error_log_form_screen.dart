import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';

import '../../../core/utils/constants.dart';
import '../../viewmodels/error_log_detail_viewmodel.dart';
import '../../../data/models/error_log_model.dart';
import '../../../data/repositories/error_log_repository.dart';
import '../../../data/repositories/file_upload_repository.dart';
import '../../../core/services/image_service.dart';
import '../../../core/config/app_config.dart';

/// Error Log Form Screen
/// 
/// Purpose: Create or edit error log entry through guided steps
/// 
/// Features:
/// - Multi-step form (4 steps)
/// - Step 1: Question Capture (camera, gallery, text)
/// - Step 2: Subject & Chapter
/// - Step 3: Mistake Details
/// - Step 4: Solution (optional)
/// - Progress indicator
/// - Auto-save draft
/// - Image cropping and enhancement
/// - Voice-to-text support
/// - Prefill data when editing
class ErrorLogFormScreen extends ConsumerStatefulWidget {
  final String? errorLogId;

  const ErrorLogFormScreen({
    super.key,
    this.errorLogId,
  });

  @override
  ConsumerState<ErrorLogFormScreen> createState() => _ErrorLogFormScreenState();
}

class _ErrorLogFormScreenState extends ConsumerState<ErrorLogFormScreen> {
  int _currentStep = 0;
  final _totalSteps = 4;

  // Form controllers
  final _questionTextController = TextEditingController();
  final _chapterController = TextEditingController();
  final _correctOptionController = TextEditingController();
  final _mistakeDescriptionController = TextEditingController();
  final _solutionExplanationController = TextEditingController();

  // Form state
  Subject? _selectedSubject;
  MistakeCategory? _selectedMistakeCategory;
  String? _questionImageUrl;
  String? _solutionFileUrl;
  bool _isMarkedForRevision = false;
  bool _isLoading = false;
  bool _dataLoaded = false;
  String? _draftId; // Track draft ID for updates

  @override
  void initState() {
    super.initState();
    // Load error log data if editing, or load draft if creating new
    if (widget.errorLogId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _loadErrorLogData();
      });
    } else {
      // Load draft if creating new error log
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _loadDraft();
      });
    }
  }

  @override
  void dispose() {
    _questionTextController.dispose();
    _chapterController.dispose();
    _correctOptionController.dispose();
    _mistakeDescriptionController.dispose();
    _solutionExplanationController.dispose();
    super.dispose();
  }

  Future<void> _loadErrorLogData() async {
    if (widget.errorLogId == null) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final repository = ref.read(errorLogRepositoryProvider);
      final errorLog = await repository.getErrorLog(widget.errorLogId!);

      if (errorLog != null && mounted) {
        setState(() {
          // Prefill form fields
          _questionTextController.text = errorLog.questionText ?? '';
          _chapterController.text = errorLog.chapter;
          _correctOptionController.text = errorLog.correctOption;
          _mistakeDescriptionController.text = errorLog.mistakeDescription;
          _solutionExplanationController.text = errorLog.solutionExplanation ?? '';
          
          _selectedSubject = errorLog.subject;
          _selectedMistakeCategory = errorLog.mistakeCategory;
          _questionImageUrl = errorLog.questionImageUrl;
          _solutionFileUrl = errorLog.solutionFileUrl;
          _isMarkedForRevision = errorLog.isMarkedForRevision;
          
          _dataLoaded = true;
          _isLoading = false;
        });
      } else if (mounted) {
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to load error log data')),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading data: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(
          title: Text(
            widget.errorLogId == null ? 'Create Error Log' : 'Edit Error Log',
          ),
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.errorLogId == null ? 'Create Error Log' : 'Edit Error Log',
        ),
      ),
      body: Column(
        children: [
          // Progress Indicator
          LinearProgressIndicator(
            value: (_currentStep + 1) / _totalSteps,
            backgroundColor: Colors.grey[300],
            minHeight: 4,
          ),
          const SizedBox(height: UIConstants.paddingMedium),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: UIConstants.paddingMedium,
            ),
            child: Text(
              'Step ${_currentStep + 1} of $_totalSteps',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
          Expanded(
            child: Stepper(
              currentStep: _currentStep,
              onStepContinue: () {
                if (_currentStep < _totalSteps - 1) {
                  // Auto-save draft before moving to next step
                  _saveDraft();
                  setState(() {
                    _currentStep++;
                  });
                } else {
                  // Save error log
                  _saveErrorLog();
                }
              },
              onStepCancel: () {
                if (_currentStep > 0) {
                  setState(() {
                    _currentStep--;
                  });
                } else {
                  Navigator.of(context).pop();
                }
              },
              steps: [
                Step(
                  title: const Text('Question Capture'),
                  content: _QuestionCaptureStep(
                    questionTextController: _questionTextController,
                    questionImageUrl: _questionImageUrl,
                    onImageUrlChanged: (url) {
                      setState(() {
                        _questionImageUrl = url;
                      });
                    },
                  ),
                  isActive: _currentStep >= 0,
                  state: _currentStep > 0
                      ? StepState.complete
                      : StepState.indexed,
                ),
                Step(
                  title: const Text('Subject & Chapter'),
                  content: _SubjectChapterStep(
                    chapterController: _chapterController,
                    selectedSubject: _selectedSubject,
                    onSubjectChanged: (subject) {
                      setState(() {
                        _selectedSubject = subject;
                      });
                    },
                  ),
                  isActive: _currentStep >= 1,
                  state: _currentStep > 1
                      ? StepState.complete
                      : StepState.indexed,
                ),
                Step(
                  title: const Text('Mistake Details'),
                  content: _MistakeDetailsStep(
                    correctOptionController: _correctOptionController,
                    mistakeDescriptionController: _mistakeDescriptionController,
                    selectedMistakeCategory: _selectedMistakeCategory,
                    onMistakeCategoryChanged: (category) {
                      setState(() {
                        _selectedMistakeCategory = category;
                      });
                    },
                  ),
                  isActive: _currentStep >= 2,
                  state: _currentStep > 2
                      ? StepState.complete
                      : StepState.indexed,
                ),
                Step(
                  title: const Text('Solution (Optional)'),
                  content: _SolutionStep(
                    solutionExplanationController: _solutionExplanationController,
                    solutionFileUrl: _solutionFileUrl,
                    onSolutionFileUrlChanged: (url) {
                      setState(() {
                        _solutionFileUrl = url;
                      });
                    },
                  ),
                  isActive: _currentStep >= 3,
                  state: _currentStep > 3
                      ? StepState.complete
                      : StepState.indexed,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Load draft if creating new error log
  Future<void> _loadDraft() async {
    if (widget.errorLogId != null) return; // Don't load draft when editing

    try {
      final repository = ref.read(errorLogRepositoryProvider);
      final drafts = await repository.getDrafts();
      
      // Get the most recent draft (if any)
      if (drafts.isNotEmpty) {
        // Sort by updatedAt descending and get the first one
        drafts.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
        final latestDraft = drafts.first;
        
        // Check if draft is recent (within last 24 hours)
        final now = DateTime.now();
        final draftAge = now.difference(latestDraft.updatedAt);
        if (draftAge.inHours < 24) {
          // Load draft data
          if (mounted) {
            setState(() {
              _questionTextController.text = latestDraft.questionText ?? '';
              _chapterController.text = latestDraft.chapter;
              _correctOptionController.text = latestDraft.correctOption;
              _mistakeDescriptionController.text = latestDraft.mistakeDescription;
              _solutionExplanationController.text = latestDraft.solutionExplanation ?? '';
              
              _selectedSubject = latestDraft.subject;
              _selectedMistakeCategory = latestDraft.mistakeCategory;
              _questionImageUrl = latestDraft.questionImageUrl;
              _solutionFileUrl = latestDraft.solutionFileUrl;
              _isMarkedForRevision = latestDraft.isMarkedForRevision;
              _draftId = latestDraft.id;
            });
            
            // Show draft loaded message
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Draft loaded'),
                duration: Duration(seconds: 2),
              ),
            );
          }
        }
      }
    } catch (e) {
      // Silently fail - draft loading is not critical
    }
  }

  /// Build draft model from current form state
  ErrorLogModel _buildDraft() {
    return ErrorLogModel(
      id: _draftId ?? DateTime.now().millisecondsSinceEpoch.toString(),
      questionText: _questionTextController.text.trim().isEmpty
          ? null
          : _questionTextController.text.trim(),
      questionImageUrl: _questionImageUrl,
      subject: _selectedSubject ?? Subject.biology,
      chapter: _chapterController.text.trim().isEmpty
          ? ''
          : _chapterController.text.trim(),
      mistakeCategory: _selectedMistakeCategory ?? MistakeCategory.conceptualError,
      correctOption: _correctOptionController.text.trim().isEmpty
          ? ''
          : _correctOptionController.text.trim(),
      mistakeDescription: _mistakeDescriptionController.text.trim().isEmpty
          ? ''
          : _mistakeDescriptionController.text.trim(),
      solutionExplanation: _solutionExplanationController.text.trim().isEmpty
          ? null
          : _solutionExplanationController.text.trim(),
      solutionFileUrl: _solutionFileUrl,
      isMarkedForRevision: _isMarkedForRevision,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
  }

  /// Auto-save draft after each step
  Future<void> _saveDraft() async {
    try {
      // Only save if we have some meaningful data
      if (_chapterController.text.trim().isEmpty &&
          _questionTextController.text.trim().isEmpty &&
          _questionImageUrl == null) {
        return; // Don't save empty drafts
      }

      final draft = _buildDraft();
      final repository = ref.read(errorLogRepositoryProvider);
      await repository.saveDraft(draft);
      
      // Update draft ID for future saves
      _draftId = draft.id;
    } catch (e) {
      // Silently fail - draft saving is not critical
    }
  }

  /// Clear draft after successful save
  Future<void> _clearDraft() async {
    if (_draftId != null) {
      try {
        // Clear the draft ID - the draft will be overwritten on next save anyway
        _draftId = null;
      } catch (e) {
        // Silently fail
      }
    }
  }

  Future<void> _saveErrorLog() async {
    // Validate required fields
    if (_selectedSubject == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a subject')),
      );
      setState(() {
        _currentStep = 1; // Go to subject step
      });
      return;
    }

    if (_chapterController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a chapter name')),
      );
      setState(() {
        _currentStep = 1; // Go to subject step
      });
      return;
    }

    if (_selectedMistakeCategory == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a mistake category')),
      );
      setState(() {
        _currentStep = 2; // Go to mistake details step
      });
      return;
    }

    if (_correctOptionController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter the correct option')),
      );
      setState(() {
        _currentStep = 2; // Go to mistake details step
      });
      return;
    }

    if (_mistakeDescriptionController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a mistake description')),
      );
      setState(() {
        _currentStep = 2; // Go to mistake details step
      });
      return;
    }

    if (_questionTextController.text.trim().isEmpty &&
        _questionImageUrl == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please provide either question text or image'),
        ),
      );
      setState(() {
        _currentStep = 0; // Go to question step
      });
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final repository = ref.read(errorLogRepositoryProvider);

      if (widget.errorLogId == null) {
        // Create new error log
        await repository.createErrorLog(
          subject: _selectedSubject!.value,
          chapter: _chapterController.text.trim(),
          mistakeCategory: _selectedMistakeCategory!.value,
          correctOption: _correctOptionController.text.trim(),
          mistakeDescription: _mistakeDescriptionController.text.trim(),
          questionText: _questionTextController.text.trim().isEmpty
              ? null
              : _questionTextController.text.trim(),
          solutionExplanation: _solutionExplanationController.text.trim().isEmpty
              ? null
              : _solutionExplanationController.text.trim(),
          questionImageUrl: _questionImageUrl,
          solutionFileUrl: _solutionFileUrl,
        );
      } else {
        // Update existing error log
        // Build update map, only including non-null and non-empty values
        final updateMap = <String, dynamic>{};

        // Required fields - ensure they are non-null strings
        final chapter = _chapterController.text.trim();
        final correctOption = _correctOptionController.text.trim();
        final mistakeDescription = _mistakeDescriptionController.text.trim();

        if (chapter.isEmpty) {
          throw Exception('Chapter cannot be empty');
        }
        if (correctOption.isEmpty) {
          throw Exception('Correct option cannot be empty');
        }
        if (mistakeDescription.isEmpty) {
          throw Exception('Mistake description cannot be empty');
        }

        // Add required fields
        updateMap['subject'] = _selectedSubject!.value;
        updateMap['chapter'] = chapter;
        updateMap['mistakeCategory'] = _selectedMistakeCategory!.value;
        updateMap['correctOption'] = correctOption;
        updateMap['mistakeDescription'] = mistakeDescription;
        updateMap['isMarkedForRevision'] = _isMarkedForRevision;

        // Optional fields - only add if they have non-empty values
        final questionText = _questionTextController.text.trim();
        if (questionText.isNotEmpty) {
          updateMap['questionText'] = questionText;
        }

        final solutionExplanation = _solutionExplanationController.text.trim();
        if (solutionExplanation.isNotEmpty) {
          updateMap['solutionExplanation'] = solutionExplanation;
        }

        // Only include URLs if they are not null and not empty strings
        final questionImageUrl = _questionImageUrl?.trim();
        if (questionImageUrl != null && questionImageUrl.isNotEmpty) {
          updateMap['questionImageUrl'] = questionImageUrl;
        }

        final solutionFileUrl = _solutionFileUrl?.trim();
        if (solutionFileUrl != null && solutionFileUrl.isNotEmpty) {
          updateMap['solutionFileUrl'] = solutionFileUrl;
        }

        await repository.updateErrorLogJson(
          widget.errorLogId!,
          updateMap,
        );
      }

      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        
        // Clear draft after successful save
        if (widget.errorLogId == null) {
          await _clearDraft();
        }
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.errorLogId == null
                  ? 'Error log created successfully'
                  : 'Error log updated successfully',
            ),
          ),
        );
        Navigator.of(context).pop(true); // Return true to indicate success
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        
        // Show more detailed error message
        final errorMessage = e.toString();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to save: ${errorMessage.length > 100 ? errorMessage.substring(0, 100) + "..." : errorMessage}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    }
  }
}

/// Step 1: Question Capture
class _QuestionCaptureStep extends ConsumerStatefulWidget {
  final TextEditingController questionTextController;
  final String? questionImageUrl;
  final ValueChanged<String?> onImageUrlChanged;

  const _QuestionCaptureStep({
    required this.questionTextController,
    this.questionImageUrl,
    required this.onImageUrlChanged,
  });

  @override
  ConsumerState<_QuestionCaptureStep> createState() => _QuestionCaptureStepState();
}

class _QuestionCaptureStepState extends ConsumerState<_QuestionCaptureStep> {
  bool _isUploading = false;
  String? _localImagePath; // For displaying local image before upload

  Future<void> _pickAndUploadImage(ImageSource source) async {
    try {
      setState(() {
        _isUploading = true;
        _localImagePath = null;
      });

      // Get services
      final imageService = ref.read(imageServiceProvider);
      final fileUploadRepo = ref.read(fileUploadRepositoryProvider);

      // Pick and process image (includes cropping)
      final imagePath = await imageService.pickAndProcessImage(
        source: source,
      );

      if (imagePath == null) {
        // User cancelled
        setState(() {
          _isUploading = false;
        });
        return;
      }

      // Show local image preview while uploading
      setState(() {
        _localImagePath = imagePath;
      });

      // Upload to server
      final uploadResponse = await fileUploadRepo.uploadQuestionImage(imagePath);

      // Update parent with the uploaded image URL
      widget.onImageUrlChanged(uploadResponse.fileUrl);

      // Clean up local file
      await imageService.deleteImageFile(imagePath);

      if (mounted) {
        setState(() {
          _isUploading = false;
          _localImagePath = null;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Image uploaded successfully'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isUploading = false;
          _localImagePath = null;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    }
  }

  void _removeImage() {
    widget.onImageUrlChanged(null);
    setState(() {
      _localImagePath = null;
    });
  }

  String _getFixedImageUrl(String imageUrl) {
    if (imageUrl.isEmpty) return '';
    
    // If already a full URL, check if it uses localhost and replace with correct host
    if (imageUrl.startsWith('http://') || imageUrl.startsWith('https://')) {
      // Replace localhost with the correct host from AppConfig for Android emulator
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

  @override
  Widget build(BuildContext context) {
    final hasImage = widget.questionImageUrl != null || _localImagePath != null;
    final imageToShow = _localImagePath ?? widget.questionImageUrl;

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: _isUploading
                    ? null
                    : () => _pickAndUploadImage(ImageSource.camera),
                icon: _isUploading
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.camera_alt),
                label: Text(_isUploading ? 'Uploading...' : 'Camera'),
              ),
            ),
            const SizedBox(width: UIConstants.paddingMedium),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: _isUploading
                    ? null
                    : () => _pickAndUploadImage(ImageSource.gallery),
                icon: _isUploading
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.photo_library),
                label: Text(_isUploading ? 'Uploading...' : 'Gallery'),
              ),
            ),
          ],
        ),
        if (hasImage && imageToShow != null) ...[
          const SizedBox(height: UIConstants.paddingMedium),
          Stack(
            children: [
              Container(
                height: 200,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey),
                  borderRadius: BorderRadius.circular(UIConstants.radiusMedium),
                ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(UIConstants.radiusMedium),
                    child: _localImagePath != null
                        ? Image.file(
                            // Local file before upload
                            File(_localImagePath!),
                            fit: BoxFit.contain,
                            errorBuilder: (context, error, stackTrace) {
                              return const Center(
                                child: Icon(Icons.broken_image, size: 48),
                              );
                            },
                          )
                        : CachedNetworkImage(
                            // Network image after upload
                            imageUrl: _getFixedImageUrl(imageToShow!),
                            fit: BoxFit.contain,
                            placeholder: (context, url) => const Center(
                              child: CircularProgressIndicator(),
                            ),
                            errorWidget: (context, url, error) {
                              return const Center(
                                child: Icon(Icons.broken_image, size: 48),
                              );
                            },
                          ),
                  ),
              ),
              if (_isUploading)
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.5),
                      borderRadius: BorderRadius.circular(UIConstants.radiusMedium),
                    ),
                    child: const Center(
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    ),
                  ),
                ),
              Positioned(
                top: 8,
                right: 8,
                child: IconButton(
                  icon: const Icon(Icons.close, color: Colors.white),
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.black.withOpacity(0.6),
                  ),
                  onPressed: _isUploading ? null : _removeImage,
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: UIConstants.paddingMedium),
        TextField(
          controller: widget.questionTextController,
          decoration: const InputDecoration(
            labelText: 'Or enter question text',
            hintText: 'Type the question here...',
          ),
          maxLines: 5,
        ),
      ],
    );
  }
}

/// Step 2: Subject & Chapter
class _SubjectChapterStep extends ConsumerStatefulWidget {
  final TextEditingController chapterController;
  final Subject? selectedSubject;
  final ValueChanged<Subject> onSubjectChanged;

  const _SubjectChapterStep({
    required this.chapterController,
    this.selectedSubject,
    required this.onSubjectChanged,
  });

  @override
  ConsumerState<_SubjectChapterStep> createState() => _SubjectChapterStepState();
}

class _SubjectChapterStepState extends ConsumerState<_SubjectChapterStep> {
  List<String> _suggestions = [];
  bool _isLoadingSuggestions = false;
  Timer? _debounceTimer;

  @override
  void initState() {
    super.initState();
    // Listen to chapter text changes for autocomplete
    widget.chapterController.addListener(_onChapterTextChanged);
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    widget.chapterController.removeListener(_onChapterTextChanged);
    super.dispose();
  }

  void _onChapterTextChanged() {
    // Debounce API calls
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 300), () {
      _fetchSuggestions();
    });
  }

  Future<void> _fetchSuggestions() async {
    final query = widget.chapterController.text.trim();
    
    // Don't fetch if query is too short or no subject selected
    if (query.length < 2 || widget.selectedSubject == null) {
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
      final suggestions = await repository.getChapterSuggestions(
        subject: widget.selectedSubject!.value,
        search: query,
        limit: 10,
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

  void _selectSuggestion(String suggestion) {
    widget.chapterController.text = suggestion;
    setState(() {
      _suggestions = [];
    });
    // Remove focus to hide keyboard
    FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Subject Selector
        Text(
          'Select Subject',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: UIConstants.paddingMedium),
        Wrap(
          spacing: UIConstants.paddingMedium,
          children: Subject.values.map((subject) {
            return ChoiceChip(
              label: Text(subject.displayName),
              selected: widget.selectedSubject == subject,
              onSelected: (selected) {
                if (selected) {
                  widget.onSubjectChanged(subject);
                  // Fetch suggestions when subject changes
                  _fetchSuggestions();
                }
              },
            );
          }).toList(),
        ),
        const SizedBox(height: UIConstants.paddingLarge),
        // Chapter field with autocomplete
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: widget.chapterController,
              decoration: InputDecoration(
                labelText: 'Chapter',
                hintText: 'Enter chapter name',
                prefixIcon: const Icon(Icons.menu_book_outlined),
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
              textInputAction: TextInputAction.next,
            ),
            // Suggestions dropdown
            if (_suggestions.isNotEmpty)
              Container(
                margin: const EdgeInsets.only(top: 4),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(UIConstants.radiusMedium),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                constraints: const BoxConstraints(maxHeight: 200),
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: _suggestions.length,
                  itemBuilder: (context, index) {
                    final suggestion = _suggestions[index];
                    return ListTile(
                      dense: true,
                      title: Text(suggestion),
                      leading: const Icon(Icons.arrow_forward_ios, size: 16),
                      onTap: () => _selectSuggestion(suggestion),
                    );
                  },
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// Step 3: Mistake Details
class _MistakeDetailsStep extends StatelessWidget {
  final TextEditingController correctOptionController;
  final TextEditingController mistakeDescriptionController;
  final MistakeCategory? selectedMistakeCategory;
  final ValueChanged<MistakeCategory> onMistakeCategoryChanged;

  const _MistakeDetailsStep({
    required this.correctOptionController,
    required this.mistakeDescriptionController,
    this.selectedMistakeCategory,
    required this.onMistakeCategoryChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Mistake Category',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: UIConstants.paddingMedium),
        ...MistakeCategory.values.map((category) {
          return Card(
            margin: const EdgeInsets.only(bottom: UIConstants.paddingSmall),
            child: RadioListTile<MistakeCategory>(
              title: Text(category.displayName),
              subtitle: Text(category.description),
              value: category,
              groupValue: selectedMistakeCategory,
              onChanged: (value) {
                if (value != null) {
                  onMistakeCategoryChanged(value);
                }
              },
            ),
          );
        }),
        const SizedBox(height: UIConstants.paddingMedium),
        TextField(
          controller: correctOptionController,
          decoration: const InputDecoration(
            labelText: 'Correct Option',
            hintText: 'A, B, C, or D',
          ),
        ),
        const SizedBox(height: UIConstants.paddingMedium),
        TextField(
          controller: mistakeDescriptionController,
          decoration: const InputDecoration(
            labelText: 'Mistake Description',
            hintText: 'Describe what went wrong...',
            // Removed custom mic icon - using built-in keyboard voice input
          ),
          maxLines: 4,
          textInputAction: TextInputAction.newline,
          keyboardType: TextInputType.multiline,
          // The keyboard will automatically show microphone button if:
          // - Device supports voice input
          // - User has enabled voice input in keyboard settings
          // - Language supports voice recognition
        ),
      ],
    );
  }
}

/// Step 4: Solution
class _SolutionStep extends ConsumerStatefulWidget {
  final TextEditingController solutionExplanationController;
  final String? solutionFileUrl;
  final ValueChanged<String?> onSolutionFileUrlChanged;

  const _SolutionStep({
    required this.solutionExplanationController,
    this.solutionFileUrl,
    required this.onSolutionFileUrlChanged,
  });

  @override
  ConsumerState<_SolutionStep> createState() => _SolutionStepState();
}

class _SolutionStepState extends ConsumerState<_SolutionStep> {
  bool _isUploading = false;
  String? _localFilePath; // For displaying local file before upload

  Future<void> _pickAndUploadSolutionFile() async {
    try {
      setState(() {
        _isUploading = true;
        _localFilePath = null;
      });

      // Show dialog to choose between image and PDF
      final fileTypeChoice = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Select File Type'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.image),
                title: const Text('Image'),
                onTap: () => Navigator.pop(context, 'image'),
              ),
              ListTile(
                leading: const Icon(Icons.picture_as_pdf),
                title: const Text('PDF'),
                onTap: () => Navigator.pop(context, 'pdf'),
              ),
            ],
          ),
        ),
      );

      if (fileTypeChoice == null) {
        setState(() {
          _isUploading = false;
        });
        return;
      }

      String? filePath;

      if (fileTypeChoice == 'image') {
        // Use image picker for images
        final imageService = ref.read(imageServiceProvider);
        final pickedImage = await imageService.pickImageFromGallery();
        if (pickedImage != null) {
          // Optionally crop the image (if cropping fails, use original)
          try {
            final croppedPath = await imageService.cropImage(pickedImage.path);
            filePath = croppedPath ?? pickedImage.path;
          } catch (e) {
            // If cropping fails, use original image
            filePath = pickedImage.path;
          }
        }
      } else {
        // Use file picker for PDFs
        final result = await FilePicker.platform.pickFiles(
          type: FileType.custom,
          allowedExtensions: ['pdf'],
        );

        if (result != null && result.files.single.path != null) {
          filePath = result.files.single.path!;
        }
      }

      if (filePath == null) {
        // User cancelled
        setState(() {
          _isUploading = false;
        });
        return;
      }

      // Show local file preview while uploading
      setState(() {
        _localFilePath = filePath;
      });

      // Upload to server
      final fileUploadRepo = ref.read(fileUploadRepositoryProvider);
      final uploadResponse = await fileUploadRepo.uploadSolutionFile(filePath);

      // Update parent with the uploaded file URL
      widget.onSolutionFileUrlChanged(uploadResponse.fileUrl);

      if (mounted) {
        setState(() {
          _isUploading = false;
          _localFilePath = null;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Solution file uploaded successfully'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isUploading = false;
          _localFilePath = null;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    }
  }

  void _removeSolutionFile() {
    widget.onSolutionFileUrlChanged(null);
    setState(() {
      _localFilePath = null;
    });
  }

  String _getFixedImageUrl(String imageUrl) {
    if (imageUrl.isEmpty) return '';
    
    // If already a full URL, check if it uses localhost and replace with correct host
    if (imageUrl.startsWith('http://') || imageUrl.startsWith('https://')) {
      // Replace localhost with the correct host from AppConfig for Android emulator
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
    return '${AppConfig.solutionFilesBaseUrl}$imageUrl';
  }

  bool _isImageFile(String url) {
    final lowerUrl = url.toLowerCase();
    return lowerUrl.endsWith('.jpg') ||
        lowerUrl.endsWith('.jpeg') ||
        lowerUrl.endsWith('.png') ||
        lowerUrl.endsWith('.webp') ||
        lowerUrl.endsWith('.gif');
  }

  Widget _buildSolutionFilePreview(BuildContext context, String fileUrl) {
    final fixedUrl = _getFixedImageUrl(fileUrl);
    final isImage = _isImageFile(fileUrl);
    final fileName = fileUrl.split('/').last;

    if (isImage) {
      // Show image preview
      return Container(
        height: 200,
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey),
          borderRadius: BorderRadius.circular(UIConstants.radiusMedium),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(UIConstants.radiusMedium),
          child: CachedNetworkImage(
            imageUrl: fixedUrl,
            fit: BoxFit.contain,
            placeholder: (context, url) => const Center(
              child: CircularProgressIndicator(),
            ),
            errorWidget: (context, url, error) {
              return const Center(
                child: Icon(Icons.broken_image, size: 48),
              );
            },
          ),
        ),
      );
    } else {
      // Show file info for PDF or other files
      return Container(
        padding: const EdgeInsets.all(UIConstants.paddingMedium),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey),
          borderRadius: BorderRadius.circular(UIConstants.radiusMedium),
        ),
        child: Row(
          children: [
            const Icon(Icons.insert_drive_file, size: 32),
            const SizedBox(width: UIConstants.paddingSmall),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    fileName,
                    style: Theme.of(context).textTheme.bodyMedium,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    'Solution file',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasFile = widget.solutionFileUrl != null || _localFilePath != null;
    final fileToShow = _localFilePath ?? widget.solutionFileUrl;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: widget.solutionExplanationController,
          decoration: const InputDecoration(
            labelText: 'Solution Explanation (Optional)',
            hintText: 'Explain the solution...',
            // Removed custom mic icon - using built-in keyboard voice input
          ),
          maxLines: 5,
          textInputAction: TextInputAction.newline,
          keyboardType: TextInputType.multiline,
          // The keyboard will automatically show microphone button if:
          // - Device supports voice input
          // - User has enabled voice input in keyboard settings
          // - Language supports voice recognition
        ),
        const SizedBox(height: UIConstants.paddingMedium),
        ElevatedButton.icon(
          onPressed: _isUploading ? null : _pickAndUploadSolutionFile,
          icon: _isUploading
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.upload_file),
          label: Text(_isUploading ? 'Uploading...' : 'Upload Solution File (Optional)'),
        ),
        if (hasFile && fileToShow != null) ...[
          const SizedBox(height: UIConstants.paddingMedium),
          Stack(
            children: [
              _localFilePath != null
                  ? _buildLocalFilePreview(context, _localFilePath!)
                  : _buildSolutionFilePreview(context, fileToShow),
              if (_isUploading)
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.5),
                      borderRadius: BorderRadius.circular(UIConstants.radiusMedium),
                    ),
                    child: const Center(
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    ),
                  ),
                ),
              Positioned(
                top: 8,
                right: 8,
                child: IconButton(
                  icon: const Icon(Icons.close, color: Colors.white),
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.black.withOpacity(0.6),
                  ),
                  onPressed: _isUploading ? null : _removeSolutionFile,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildLocalFilePreview(BuildContext context, String filePath) {
    final file = File(filePath);
    final fileName = file.path.split('/').last;
    final isImage = fileName.toLowerCase().endsWith('.jpg') ||
        fileName.toLowerCase().endsWith('.jpeg') ||
        fileName.toLowerCase().endsWith('.png') ||
        fileName.toLowerCase().endsWith('.webp');

    if (isImage) {
      return Container(
        height: 200,
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey),
          borderRadius: BorderRadius.circular(UIConstants.radiusMedium),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(UIConstants.radiusMedium),
          child: Image.file(
            file,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) {
              return const Center(
                child: Icon(Icons.broken_image, size: 48),
              );
            },
          ),
        ),
      );
    } else {
      return Container(
        padding: const EdgeInsets.all(UIConstants.paddingMedium),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey),
          borderRadius: BorderRadius.circular(UIConstants.radiusMedium),
        ),
        child: Row(
          children: [
            const Icon(Icons.insert_drive_file, size: 32),
            const SizedBox(width: UIConstants.paddingSmall),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    fileName,
                    style: Theme.of(context).textTheme.bodyMedium,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    'Solution file',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }
  }
}
