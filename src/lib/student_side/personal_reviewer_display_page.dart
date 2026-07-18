import 'dart:async';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:gemini_demo/models/badge_model.dart' as app_badge;
import 'package:gemini_demo/models/question_model.dart' as quiz_model;
import 'package:gemini_demo/models/quiz_customization_options.dart';
import 'package:gemini_demo/models/reviewer_metadata.dart';
import 'package:gemini_demo/models/unit_model.dart';
import 'package:gemini_demo/providers/points_provider.dart';
import 'package:gemini_demo/services/badge_service.dart';
import 'package:gemini_demo/services/firebase_storage_service.dart';
import 'package:gemini_demo/services/gemini_service.dart';
import 'package:gemini_demo/student_side/edit_exam_page.dart';
import 'package:gemini_demo/student_side/edit_quiz_page.dart';
import 'package:gemini_demo/student_side/edit_summary_page.dart';
import 'package:gemini_demo/student_side/quiz_results_page.dart';
import 'package:gemini_demo/student_side/take_exam_page.dart';
import 'package:gemini_demo/student_side/widgets/quiz_customization_dialog.dart';
import 'package:gemini_demo/student_side/widgets/quill_viewer.dart';
import 'package:gemini_demo/utils/exam_parser.dart';
import 'package:gemini_demo/utils/quiz_parser.dart';
import 'package:gemini_demo/utils/structured_reviewer_parser.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:showcaseview/showcaseview.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';

class PersonalReviewerDisplayPage extends StatefulWidget {
  const PersonalReviewerDisplayPage({super.key});

  @override
  State<PersonalReviewerDisplayPage> createState() =>
      _PersonalReviewerDisplayPageState();
}

class _PersonalReviewerDisplayPageState
    extends State<PersonalReviewerDisplayPage> {
  int _activeStep = 0;
  final GlobalKey<_PersonalReviewerDisplayPageContentState> _contentKey =
      GlobalKey();

  Future<void> _disableOnboardingPermanently(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('showPersonalReviewerOnboarding', false);

    if (mounted) {
      try {
        ShowCaseWidget.of(context).dismiss();
      } catch (_) {}
    }
  }

  void _skipOnboarding(BuildContext context) {
    try {
      ShowCaseWidget.of(context).dismiss();
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return ShowCaseWidget(
      blurValue: 1,
      disableBarrierInteraction: true,
      onStart: (index, key) {
        setState(() {
          _activeStep = index ?? 0;
        });
        _contentKey.currentState?.onShowcaseStart(index, key);
      },
      globalFloatingActionWidget: (showcaseContext) {
        if (_contentKey.currentState != null &&
            _activeStep ==
                _contentKey.currentState!._currentShowcaseKeys.length - 1) {
          return const FloatingActionWidget(child: SizedBox.shrink());
        }

        return FloatingActionWidget(
          left: 20,
          bottom: 20,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextButton(
                onPressed: () => _skipOnboarding(showcaseContext),
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(50, 30),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  alignment: Alignment.centerLeft,
                  foregroundColor: Colors.white.withOpacity(0.75),
                ),
                child: Text(
                  'Skip Tutorial',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    decoration: TextDecoration.underline,
                    decorationColor: Colors.white.withOpacity(0.75),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => _disableOnboardingPermanently(showcaseContext),
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(50, 30),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  alignment: Alignment.centerLeft,
                  foregroundColor: Colors.white.withOpacity(0.5),
                ),
                child: const Text(
                  "Don't show again",
                  style: TextStyle(fontSize: 14),
                ),
              ),
            ],
          ),
        );
      },
      builder:
          (context) => _PersonalReviewerDisplayPageContent(key: _contentKey),
    );
  }
}

class _PersonalReviewerDisplayPageContent extends StatefulWidget {
  const _PersonalReviewerDisplayPageContent({super.key});

  @override
  State<_PersonalReviewerDisplayPageContent> createState() =>
      _PersonalReviewerDisplayPageContentState();
}

class _PersonalReviewerDisplayPageContentState
    extends State<_PersonalReviewerDisplayPageContent>
    with SingleTickerProviderStateMixin {
  ReviewerMetadata? _reviewer;
  List<Unit> _units = [];
  bool _isLoading = true;
  bool _isAiLoading = false;
  String? _errorMessage;
  Uint8List? _pdfBytes;
  String? _pdfViewError;
  final FirebaseStorageService _firebaseStorageService =
      FirebaseStorageService();
  TabController? _tabController;
  final User? _currentUser = FirebaseAuth.instance.currentUser;

  late String _reviewerId;
  late String _userId;
  late String _source;

  final Map<String, String> _checkpointAnswers = {};
  final Map<String, String> _unitScores = {};

  final ScrollController _scrollController = ScrollController();

  late List<GlobalKey> _unitKeys;
  List<GlobalKey> _scrollKeys = [];

  final GlobalKey _tabBarKey = GlobalKey();
  final GlobalKey _summaryActionsKey = GlobalKey();
  final GlobalKey _generateSummaryKey = GlobalKey();
  final GlobalKey _firstUnitKey = GlobalKey();
  final GlobalKey _examActionKey = GlobalKey();
  final GlobalKey _completeReviewerKey = GlobalKey();
  bool _showcaseInitiated = false;
  List<GlobalKey> _currentShowcaseKeys = [];

  final Color _primaryGreen = Colors.green[700]!;
  final Color _secondaryTeal = Colors.teal[600]!;
  final Color _accentTeal = Colors.teal[600]!;
  final Color _lightBackground = const Color(0xFFF1F8E9);
  final Color _quizBackground = const Color(0xFFE0F2F1);

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    _tabController?.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void onShowcaseStart(int? index, GlobalKey? key) {
    if (key == _generateSummaryKey ||
        key == _firstUnitKey ||
        key == _summaryActionsKey ||
        key == _completeReviewerKey) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _tabController?.index != 1) {
          _tabController?.animateTo(1);
        }
      });
    } else if (key == _examActionKey) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _tabController?.index != 2) {
          _tabController?.animateTo(2);
        }
      });
    }
  }

  Future<void> _disableOnboardingPermanently(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('showPersonalReviewerOnboarding', false);

    if (mounted) {
      try {
        ShowCaseWidget.of(context).dismiss();
      } catch (_) {}
    }
  }

  Future<void> _startShowcase() async {
    final prefs = await SharedPreferences.getInstance();
    final bool shouldShow =
        prefs.getBool('showPersonalReviewerOnboarding') ?? true;

    if (!shouldShow) return;

    if (_showcaseInitiated || !mounted) return;
    _showcaseInitiated = true;

    final List<GlobalKey> keys = [_tabBarKey];

    if (_reviewer != null) {
      if (!_reviewer!.hasLearningPath) {
        keys.add(_generateSummaryKey);
        keys.add(_examActionKey);
      } else {
        if (_units.isNotEmpty) {
          keys.add(_summaryActionsKey);
          keys.add(_firstUnitKey);
        }
        keys.add(_examActionKey);
        if (_areAllCheckpointsCompleted() && !(_reviewer?.isMastered ?? true)) {
          keys.add(_completeReviewerKey);
        }
      }
    }

    setState(() {
      _currentShowcaseKeys = keys;
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && keys.isNotEmpty) {
        try {
          ShowCaseWidget.of(context).startShowCase(keys);
        } catch (e) {
          debugPrint("Showcase start error: $e");
        }
      }
    });
  }

  Widget _buildShowcase({
    required GlobalKey key,
    required Widget child,
    required String description,
    String? title,
    ShapeBorder? targetShapeBorder,
    BorderRadius? targetBorderRadius,
    TooltipPosition? tooltipPosition,
  }) {
    final stepIndex = _currentShowcaseKeys.indexOf(key);
    final totalSteps = _currentShowcaseKeys.length;

    if (stepIndex == -1) {
      return child;
    }

    return Showcase.withWidget(
      key: key,
      targetShapeBorder: targetShapeBorder ?? const RoundedRectangleBorder(),
      targetBorderRadius: targetBorderRadius,
      tooltipPosition: tooltipPosition,
      disposeOnTap: false,
      onTargetClick: () {},
      container: Container(
        width: 300,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.2),
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (title != null) ...[
              Text(
                title,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: _primaryGreen,
                ),
              ),
              const SizedBox(height: 8),
            ],
            Text(
              description,
              style: const TextStyle(
                fontSize: 14,
                color: Colors.black87,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (stepIndex > 0)
                  TextButton(
                    onPressed: () {
                      ShowCaseWidget.of(context).previous();
                    },
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.grey[600],
                    ),
                    child: const Text("Previous"),
                  )
                else
                  const SizedBox(width: 60),
                if (stepIndex < totalSteps - 1)
                  ElevatedButton(
                    onPressed: () {
                      ShowCaseWidget.of(context).next();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _primaryGreen,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    child: const Text("Next"),
                  )
                else
                  ElevatedButton(
                    onPressed: () => _disableOnboardingPermanently(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    child: const Text("Done"),
                  ),
              ],
            ),
          ],
        ),
      ),
      child: child,
    );
  }

  void _setupTabController() {
    _tabController = TabController(length: 3, vsync: this);
    _tabController!.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_reviewer == null) {
      final arguments =
          ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
      if (arguments != null &&
          arguments['reviewerId'] != null &&
          arguments['userId'] != null &&
          arguments['source'] != null) {
        _reviewerId = arguments['reviewerId'] as String;
        _userId = arguments['userId'] as String;
        _source = arguments['source'] as String;
        _setupTabController();
        _fetchReviewerAndUnits();
      } else {
        if (mounted) {
          setState(() {
            _isLoading = false;
            _errorMessage = "Reviewer details not provided.";
          });
        }
      }
    }
  }

  DocumentReference _getReviewerRef() {
    return FirebaseFirestore.instance
        .collection('userReviewers')
        .doc(_userId)
        .collection('reviewers')
        .doc(_reviewerId);
  }

  Future<void> _fetchReviewerAndUnits() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final reviewerRef = _getReviewerRef();
      final doc = await reviewerRef.get();

      if (doc.exists && mounted) {
        _reviewer = ReviewerMetadata.fromFirestore(doc);
        if (_reviewer!.hasLearningPath) {
          final unitsSnapshot =
              await reviewerRef.collection('units').orderBy('order').get();
          _units =
              unitsSnapshot.docs
                  .map((unitDoc) => Unit.fromFirestore(unitDoc))
                  .toList();
          _unitKeys = List.generate(_units.length, (_) => GlobalKey());
          _scrollKeys = List.generate(_units.length, (_) => GlobalKey());
        }
        if (_reviewer!.fileType.toLowerCase() == 'pdf' &&
            _reviewer!.storagePath.isNotEmpty) {
          await _loadPdfBytesFromFirebaseStorage(_reviewer!.storagePath);
        }
      } else if (mounted) {
        _errorMessage = "Material not found.";
      }
    } catch (e) {
      if (mounted) _errorMessage = "Error fetching material: $e";
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _loadPdfBytesFromFirebaseStorage(String storagePath) async {
    try {
      final bytes = await _firebaseStorageService.downloadFileBytes(
        storagePath,
      );
      if (bytes != null && mounted) setState(() => _pdfBytes = bytes);
    } catch (e) {
      if (mounted) {
        setState(() => _pdfViewError = "Could not load PDF data: $e");
      }
    }
  }

  Future<void> _submitSingleCheckpoint(Unit unit) async {
    if (_currentUser == null || _reviewer == null) return;

    final questions = QuizParser.parseSimplifiedQuizText(unit.checkpointQuiz);
    if (questions.isEmpty) return;

    int score = 0;
    for (final q in questions) {
      final answerKey = "${unit.id}-${q.id}";
      final userAnswer = _checkpointAnswers[answerKey];
      if (userAnswer != null &&
          userAnswer.trim().toLowerCase() ==
              q.correctAnswer.trim().toLowerCase()) {
        score++;
      }
    }

    final String scoreString = "$score / ${questions.length}";
    setState(() {
      _unitScores[unit.id] = scoreString;
    });

    final bool passed = score == questions.length;

    if (mounted) {
      await showDialog(
        context: context,
        builder:
            (context) => AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: Row(
                children: [
                  Icon(
                    passed ? Icons.emoji_events : Icons.info,
                    color: passed ? Colors.amber : _primaryGreen,
                  ),
                  const SizedBox(width: 8),
                  Text(passed ? "Level Cleared!" : "Checkpoint Result"),
                ],
              ),
              content: Text(
                passed
                    ? "Fantastic! You scored $scoreString. This section is marked complete."
                    : "You scored $scoreString. Try again to perfect it!",
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text("OK"),
                ),
              ],
            ),
      );
    }

    if (passed) {
      final reviewerRef = _getReviewerRef();
      await reviewerRef.update({
        'unitCompletionStatus.${_currentUser!.uid}.${unit.id}': true,
      });

      final updatedDoc = await reviewerRef.get();
      if (mounted) {
        setState(() {
          _reviewer = ReviewerMetadata.fromFirestore(updatedDoc);
        });
      }
    }
  }

  bool _areAllCheckpointsCompleted() {
    if (_currentUser == null || _units.isEmpty || _reviewer == null) {
      return false;
    }
    final userProgress = _reviewer!.unitCompletionStatus[_currentUser!.uid];
    if (userProgress == null || userProgress is! Map) return false;

    return _units.every((unit) => userProgress[unit.id] == true);
  }

  Future<void> _completeReviewer() async {
    if (_reviewer == null || !mounted) return;
    setState(() => _isAiLoading = true);

    try {
      const int pointsEarned = 20;
      final badgeToAward = app_badge.BadgeRegistry.getBadge(
        app_badge.BadgeType.chapterComplete,
      );

      if (_currentUser == null || badgeToAward == null) {
        throw Exception("User or badge data is not available.");
      }

      final userRef = FirebaseFirestore.instance
          .collection('users')
          .doc(_currentUser!.uid);
      final badgeId = badgeToAward.idString;

      final userDoc = await userRef.get();
      final userData = userDoc.data() as Map<String, dynamic>?;
      final List<String> currentBadges = List<String>.from(
        userData?['earned_badges'] ?? [],
      );

      bool isFirstTimeMastery = !currentBadges.contains(badgeId);

      await _getReviewerRef().update({'isMastered': true});

      if (isFirstTimeMastery) {
        await userRef.update({
          'earned_badges': FieldValue.arrayUnion([badgeId]),
          'points': FieldValue.increment(pointsEarned),
        });

        if (mounted) {
          context.read<PointsProvider>().addPoints(pointsEarned);
        }
      }

      final updatedDoc = await _getReviewerRef().get();
      if (mounted) {
        setState(() {
          _reviewer = ReviewerMetadata.fromFirestore(updatedDoc);
        });
      }

      if (mounted) {
        if (isFirstTimeMastery) {
          await showDialog(
            context: context,
            barrierDismissible: false,
            builder:
                (context) => ReviewerMasteredDialog(
                  badge: badgeToAward,
                  pointsEarned: pointsEarned,
                ),
          );
        } else {
          await showDialog(
            context: context,
            builder:
                (context) => AlertDialog(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  title: const Text("Reviewer Mastered!"),
                  content: const Text(
                    "Congratulations on mastering another reviewer! You've earned 20 more points.",
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text("Awesome!"),
                    ),
                  ],
                ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("An error occurred: $e")));
      }
    } finally {
      if (mounted) {
        setState(() => _isAiLoading = false);
      }
    }
  }

  Future<void> _generateStructuredReviewer() async {
    if (_reviewer == null || !mounted) return;
    setState(() => _isAiLoading = true);
    String? sourceText = _reviewer!.extractedText;
    final reviewerRef = _getReviewerRef();
    if ((sourceText == null || sourceText.isEmpty) &&
        _reviewer!.storagePath.isNotEmpty) {
      if (_reviewer!.fileType == 'txt') {
        final bytes = await _firebaseStorageService.downloadFileBytes(
          _reviewer!.storagePath,
        );
        if (bytes != null) sourceText = String.fromCharCodes(bytes);
      } else if (_reviewer!.fileType == 'pdf') {
        final bytes = await _firebaseStorageService.downloadFileBytes(
          _reviewer!.storagePath,
        );
        if (bytes != null) {
          try {
            final doc = PdfDocument(inputBytes: bytes);
            sourceText = PdfTextExtractor(doc).extractText();
            doc.dispose();
          } catch (e) {
            sourceText = null;
          }
        }
      }
      if (sourceText != null && sourceText.trim().isNotEmpty) {
        await reviewerRef.update({'extractedText': sourceText});
        if (mounted) setState(() => _reviewer!.extractedText = sourceText);
      }
    }
    if (sourceText == null || sourceText.trim().isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Could not extract text from the document."),
          ),
        );
        setState(() => _isAiLoading = false);
      }
      return;
    }
    try {
      final String generatedString = await GeminiService.generateContent(
        sourceText: sourceText,
        generationType: 'reviewer',
      );
      final List<Unit> parsedUnits = StructuredReviewerParser.parse(
        generatedString,
      );
      if (parsedUnits.isEmpty) {
        throw Exception("AI did not return content in the expected format.");
      }
      final unitsRef = reviewerRef.collection('units');
      final WriteBatch batch = FirebaseFirestore.instance.batch();
      var existingUnits = await unitsRef.get();
      for (var doc in existingUnits.docs) {
        batch.delete(doc.reference);
      }
      for (final unit in parsedUnits) {
        final newUnitRef = unitsRef.doc();
        batch.set(newUnitRef, unit.toFirestore());
      }
      batch.update(reviewerRef, {'hasLearningPath': true});
      await batch.commit();
      await _fetchReviewerAndUnits();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Error generating content: $e")));
      }
    } finally {
      if (mounted) setState(() => _isAiLoading = false);
    }
  }

  Future<void> _deleteGeneratedContent() async {
    final didConfirm = await _showConfirmationDialog(
      context,
      'Delete Summary',
      'Are you sure you want to delete all generated topics and quizzes? This will also delete the final quiz.',
    );
    if (didConfirm != true) return;
    setState(() => _isAiLoading = true);
    try {
      final reviewerRef = _getReviewerRef();
      final unitsRef = reviewerRef.collection('units');
      final WriteBatch batch = FirebaseFirestore.instance.batch();
      var existingUnits = await unitsRef.get();
      for (var doc in existingUnits.docs) {
        batch.delete(doc.reference);
      }
      batch.update(reviewerRef, {
        'hasLearningPath': false,
        'generatedExam': FieldValue.delete(),
        'quizDifficulty': FieldValue.delete(),
      });
      await batch.commit();
      await _fetchReviewerAndUnits();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Error deleting content: $e")));
      }
    } finally {
      if (mounted) setState(() => _isAiLoading = false);
    }
  }

  Future<bool?> _showConfirmationDialog(
    BuildContext context,
    String title,
    String content,
  ) async {
    return showDialog<bool>(
      context: context,
      builder:
          (BuildContext context) => AlertDialog(
            title: Text(title),
            content: Text(content),
            actions: <Widget>[
              TextButton(
                child: const Text("Cancel"),
                onPressed: () => Navigator.of(context).pop(false),
              ),
              TextButton(
                child: const Text(
                  "Delete",
                  style: TextStyle(color: Colors.red),
                ),
                onPressed: () => Navigator.of(context).pop(true),
              ),
            ],
          ),
    );
  }

  void _scrollToUnit(int index) {
    if (index < 0 || index >= _scrollKeys.length) return;

    final context = _scrollKeys[index].currentContext;
    if (context != null) {
      Scrollable.ensureVisible(
        context,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
        alignment: 0.0,
      );
    }
  }

  void _showQuickAccessMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: Text(
                "Jump to Topic",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
            Expanded(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: _units.length,
                itemBuilder: (context, index) {
                  final unit = _units[index];
                  return ListTile(
                    leading: CircleAvatar(
                      backgroundColor: _primaryGreen.withOpacity(0.1),
                      child: Text(
                        unit.order.toString(),
                        style: TextStyle(
                          color: _primaryGreen,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    title: Text(unit.title),
                    onTap: () {
                      Navigator.pop(context);
                      Future.delayed(const Duration(milliseconds: 300), () {
                        if (mounted) {
                          _scrollToUnit(index);
                        }
                      });
                    },
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _editUnitSummary(Unit unit) async {
    final newContent = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder:
            (context) => EditSummaryPage(
              initialContent: unit.content,
              unitTitle: unit.title,
            ),
      ),
    );

    if (newContent != null && newContent != unit.content) {
      setState(() => _isAiLoading = true);
      try {
        final unitRef = _getReviewerRef().collection('units').doc(unit.id);
        await unitRef.update({'content': newContent});

        final unitIndex = _units.indexWhere((u) => u.id == unit.id);
        if (unitIndex != -1) {
          setState(() {
            _units[unitIndex].content = newContent;
          });
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text("Error updating summary: $e")));
        }
      } finally {
        if (mounted) setState(() => _isAiLoading = false);
      }
    }
  }

  Future<void> _editUnitQuiz(Unit unit) async {
    final newQuizContent = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder:
            (context) => EditQuizPage(
              initialQuizContent: unit.checkpointQuiz,
              unitTitle: unit.title,
            ),
      ),
    );

    if (newQuizContent != null && newQuizContent != unit.checkpointQuiz) {
      setState(() => _isAiLoading = true);
      try {
        final unitRef = _getReviewerRef().collection('units').doc(unit.id);
        await unitRef.update({'checkpointQuiz': newQuizContent});

        final unitIndex = _units.indexWhere((u) => u.id == unit.id);
        if (unitIndex != -1) {
          setState(() {
            _units[unitIndex].checkpointQuiz = newQuizContent;
          });
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text("Error updating quiz: $e")));
        }
      } finally {
        if (mounted) setState(() => _isAiLoading = false);
      }
    }
  }

  Future<void> _editExam() async {
    if (_reviewer?.generatedExam == null || _reviewer!.generatedExam!.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("No quiz to edit.")));
      return;
    }

    final newExamContent = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder:
            (context) => EditExamPage(
              initialExamContent: _reviewer!.generatedExam!,
              reviewerTitle: _reviewer!.title,
            ),
      ),
    );

    if (newExamContent != null && newExamContent != _reviewer!.generatedExam) {
      setState(() => _isAiLoading = true);
      try {
        final reviewerRef = _getReviewerRef();
        await reviewerRef.update({'generatedExam': newExamContent});

        setState(() {
          _reviewer!.generatedExam = newExamContent;
        });
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text("Error updating quiz: $e")));
        }
      } finally {
        if (mounted) setState(() => _isAiLoading = false);
      }
    }
  }

  Widget _buildCustomHeader() {
    String appBarTitleOnBuild = _reviewer?.title ?? 'Material';

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [_primaryGreen, _accentTeal],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(30),
          bottomRight: Radius.circular(30),
        ),
        boxShadow: [
          BoxShadow(
            color: _primaryGreen.withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      color: Colors.white,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      appBarTitleOnBuild,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  _buildShowcase(
                    key: _summaryActionsKey,
                    title: "Summary Actions",
                    description:
                        "Quickly jump to a topic or delete the entire summary.",
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_tabController?.index == 1 &&
                            _reviewer?.hasLearningPath == true &&
                            _units.isNotEmpty)
                          IconButton(
                            icon: const Icon(
                              Icons.list_alt_rounded,
                              color: Colors.white,
                            ),
                            tooltip: 'Quick Access to Topics',
                            onPressed: _showQuickAccessMenu,
                          ),
                        if (_tabController?.index == 1 &&
                            _reviewer?.hasLearningPath == true)
                          IconButton(
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              color: Colors.white,
                            ),
                            tooltip: 'Delete Summary',
                            onPressed: _deleteGeneratedContent,
                          ),
                      ],
                    ),
                  ),
                  if (_tabController?.index == 2 &&
                      _reviewer?.hasLearningPath == true &&
                      _reviewer?.generatedExam != null &&
                      _reviewer!.generatedExam!.isNotEmpty)
                    PopupMenuButton<String>(
                      icon: const Icon(Icons.more_vert, color: Colors.white),
                      onSelected: (value) {
                        if (value == 'edit') {
                          _editExam();
                        } else if (value == 'regenerate') {
                          _regenerateExam();
                        } else if (value == 'delete') {
                          _deleteExam();
                        }
                      },
                      itemBuilder:
                          (BuildContext context) => <PopupMenuEntry<String>>[
                            const PopupMenuItem<String>(
                              value: 'edit',
                              child: Text('Edit Quiz'),
                            ),
                            const PopupMenuItem<String>(
                              value: 'regenerate',
                              child: Text('Regenerate Quiz'),
                            ),
                            const PopupMenuItem<String>(
                              value: 'delete',
                              child: Text(
                                'Delete Quiz',
                                style: TextStyle(color: Colors.red),
                              ),
                            ),
                          ],
                    ),
                ],
              ),
            ),
            if (_tabController != null)
              _buildShowcase(
                key: _tabBarKey,
                title: "Material Sections",
                description:
                    "Switch between the original Document, the AI-generated Summary, and the Final Quiz here.",
                targetBorderRadius: BorderRadius.circular(16),
                child: TabBar(
                  controller: _tabController,
                  indicatorColor: Colors.white,
                  indicatorWeight: 4.0,
                  indicatorSize: TabBarIndicatorSize.label,
                  labelColor: Colors.white,
                  unselectedLabelColor: Colors.white60,
                  labelStyle: const TextStyle(fontWeight: FontWeight.bold),
                  dividerColor: Colors.transparent,
                  tabs: const [
                    Tab(icon: Icon(Icons.article_rounded), text: 'Document'),
                    Tab(icon: Icon(Icons.school_rounded), text: 'Summary'),
                    Tab(icon: Icon(Icons.task_alt_rounded), text: 'Quiz'),
                  ],
                ),
              ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _lightBackground,
      body: FutureBuilder(
        future: _isLoading || _showcaseInitiated ? null : Future.value(true),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.done) {
            _startShowcase();
          }

          if (_isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (_errorMessage != null) {
            return Center(child: Text(_errorMessage!));
          }

          if (_reviewer == null || _tabController == null) {
            return const Center(child: Text("Material could not be loaded."));
          }

          return Stack(
            children: [
              Column(
                children: [
                  _buildCustomHeader(),
                  Expanded(
                    child: TabBarView(
                      controller: _tabController,
                      children: [
                        _buildDocumentView(),
                        _buildLearningPathView(),
                        _buildExamTabView(),
                      ],
                    ),
                  ),
                ],
              ),
              if (_isAiLoading)
                Container(
                  color: Colors.black.withOpacity(0.5),
                  child: const Center(
                    child: Card(
                      child: Padding(
                        padding: EdgeInsets.all(24.0),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CircularProgressIndicator(),
                            SizedBox(height: 16),
                            Text(
                              "Processing...",
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildDocumentView() {
    if (_pdfViewError != null) return Center(child: Text(_pdfViewError!));
    if (_reviewer!.fileType.toLowerCase() == 'pdf') {
      return _pdfBytes != null
          ? SfPdfViewer.memory(_pdfBytes!)
          : const Center(child: CircularProgressIndicator());
    }
    return const Center(child: Text("This file type is not viewable."));
  }

  Widget _buildLearningPathView() {
    if (!_reviewer!.hasLearningPath) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                  ),
                ],
              ),
              child: Icon(
                Icons.auto_awesome_outlined,
                size: 60,
                color: Colors.grey[400],
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              "No Summary Generated Yet",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              "Tap below to let AI generate a study summary.",
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 24),
            _buildShowcase(
              key: _generateSummaryKey,
              title: "Generate AI Summary",
              description:
                  "Tap here to let AI read your document and create a structured summary with checkpoint quizzes.",
              targetBorderRadius: BorderRadius.circular(30),
              child: ElevatedButton.icon(
                icon: const Icon(Icons.auto_awesome_rounded),
                onPressed: _generateStructuredReviewer,
                label: const Text("Generate Now"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _primaryGreen,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 32,
                    vertical: 16,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                  elevation: 4,
                ),
              ),
            ),
          ],
        ),
      );
    }
    if (_units.isEmpty) {
      return const Center(child: Text("Loading topics..."));
    }

    final bool allUnitsCompleted = _areAllCheckpointsCompleted();
    final bool reviewerMastered = _reviewer?.isMastered ?? false;

    return Container(
      color: _lightBackground,
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              controller: _scrollController,
              padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 30.0),
              child: Column(
                children: List.generate(_units.length, (index) {
                  return _buildUnitWidget(
                    _units[index],
                    index == 0 ? _firstUnitKey : _unitKeys[index],
                    index,
                  );
                }),
              ),
            ),
          ),
          if (allUnitsCompleted && !reviewerMastered)
            Container(
              padding: const EdgeInsets.all(16.0),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    offset: const Offset(0, -2),
                    blurRadius: 10,
                  ),
                ],
              ),
              child: _buildShowcase(
                key: _completeReviewerKey,
                title: "Master the Reviewer",
                description:
                    "Once you pass all checkpoints, you can complete the reviewer to earn points and a badge!",
                tooltipPosition: TooltipPosition.top,
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.celebration_rounded),
                  label: const Text("Complete Reviewer & Claim Reward"),
                  onPressed: _completeReviewer,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _primaryGreen,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 54),
                    elevation: 4,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
          if (allUnitsCompleted && reviewerMastered)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [_secondaryTeal, _primaryGreen],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: _primaryGreen.withOpacity(0.2),
                    blurRadius: 8,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.verified_user_rounded,
                    color: Colors.white,
                    size: 28,
                  ),
                  SizedBox(width: 12),
                  Text(
                    "Reviewer Mastered!",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildUnitWidget(Unit unit, GlobalKey showcaseKey, int index) {
    final userProgress =
        _reviewer?.unitCompletionStatus[_currentUser?.uid ?? ''] as Map?;
    final bool isCompleted = userProgress?[unit.id] ?? false;
    final questions = QuizParser.parseSimplifiedQuizText(unit.checkpointQuiz);

    return _buildShowcase(
      key: showcaseKey,
      title: "Summary Topic",
      description:
          "Read the summary, then take the Checkpoint Challenge at the bottom to test your knowledge.",
      targetBorderRadius: BorderRadius.circular(20),
      child: Container(
        key: _scrollKeys[index],
        margin: const EdgeInsets.only(bottom: 24.0),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.1),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
          border:
              isCompleted
                  ? Border.all(
                    color: _primaryGreen.withOpacity(0.3),
                    width: 1.5,
                  )
                  : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(16.0),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(20),
                ),
                border: Border(bottom: BorderSide(color: Colors.grey.shade100)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 45,
                    height: 45,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors:
                            isCompleted
                                ? [_primaryGreen, Colors.greenAccent]
                                : [Colors.teal.shade700, Colors.green.shade700],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: (isCompleted ? _primaryGreen : Colors.teal)
                              .withOpacity(0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Center(
                      child:
                          isCompleted
                              ? const Icon(
                                Icons.check_rounded,
                                color: Colors.white,
                                size: 24,
                              )
                              : Text(
                                "${unit.order}",
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 20,
                                ),
                              ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          unit.title,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 18,
                            color: Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          isCompleted
                              ? "SECTION CLEARED"
                              : "TOPIC ${unit.order}",
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color:
                                isCompleted
                                    ? _primaryGreen
                                    : Colors.grey.shade500,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      Icons.edit_note_rounded,
                      color: Colors.grey.shade400,
                    ),
                    onPressed: () => _editUnitSummary(unit),
                    tooltip: 'Edit Summary',
                  ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
              child: QuillViewer(jsonContent: unit.content),
            ),

            if (questions.isNotEmpty)
              Container(
                margin: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _quizBackground,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.teal.shade100, width: 1),
                ),
                child: Theme(
                  data: Theme.of(
                    context,
                  ).copyWith(dividerColor: Colors.transparent),
                  child: ExpansionTile(
                    backgroundColor: Colors.transparent,
                    collapsedBackgroundColor: Colors.transparent,
                    tilePadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        Icons.quiz_rounded,
                        color: _secondaryTeal,
                        size: 20,
                      ),
                    ),
                    title: Text(
                      "Checkpoint Challenge",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: _secondaryTeal,
                      ),
                    ),
                    subtitle: Text(
                      isCompleted ? "Completed" : "Tap to start challenge",
                      style: TextStyle(
                        fontSize: 12,
                        color:
                            isCompleted ? _primaryGreen : Colors.grey.shade600,
                      ),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: Icon(
                            Icons.edit_rounded,
                            color: _secondaryTeal.withOpacity(0.7),
                          ),
                          onPressed: () => _editUnitQuiz(unit),
                          tooltip: 'Edit Quiz',
                        ),
                        Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: _secondaryTeal.withOpacity(0.7),
                        ),
                      ],
                    ),
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Divider(color: Colors.white),
                            const SizedBox(height: 10),
                            ...questions.map(
                              (q) =>
                                  _buildQuestionWidget(q, unit.id, isCompleted),
                            ),
                            const SizedBox(height: 24),
                            if (isCompleted)
                              Center(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 24,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(color: _primaryGreen),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.check_circle_rounded,
                                        color: _primaryGreen,
                                        size: 20,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        "Score: ${_unitScores[unit.id] ?? 'Perfect'}",
                                        style: TextStyle(
                                          color: _primaryGreen,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                            else
                              ElevatedButton(
                                onPressed: () => _submitSingleCheckpoint(unit),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _secondaryTeal,
                                  foregroundColor: Colors.white,
                                  elevation: 2,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 14,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: const Text(
                                  "Submit Answers",
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuestionWidget(
    quiz_model.Question question,
    String unitId,
    bool isCompleted,
  ) {
    final answerKey = "$unitId-${question.id}";

    return Container(
      margin: const EdgeInsets.only(bottom: 16.0),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.teal.shade50),
      ),
      child: AbsorbPointer(
        absorbing: isCompleted,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              question.questionText,
              style: const TextStyle(
                fontSize: 15.0,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 12.0),
            if (question.type == quiz_model.QuestionType.multipleChoice)
              ...question.options!.map((option) {
                String optionValue = option.substring(0, 1);
                bool isSelected = _checkpointAnswers[answerKey] == optionValue;

                return InkWell(
                  onTap:
                      isCompleted
                          ? null
                          : () {
                            setState(() {
                              _checkpointAnswers[answerKey] = optionValue;
                            });
                          },
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color:
                          isSelected
                              ? _secondaryTeal.withOpacity(0.05)
                              : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color:
                            isSelected ? _secondaryTeal : Colors.grey.shade200,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 20,
                          height: 20,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color:
                                  isSelected
                                      ? _secondaryTeal
                                      : Colors.grey.shade400,
                              width: 2,
                            ),
                          ),
                          child:
                              isSelected
                                  ? Center(
                                    child: Container(
                                      width: 10,
                                      height: 10,
                                      decoration: BoxDecoration(
                                        color: _secondaryTeal,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                  )
                                  : null,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            option.substring(3),
                            style: TextStyle(
                              color:
                                  isSelected ? _secondaryTeal : Colors.black87,
                              fontWeight:
                                  isSelected
                                      ? FontWeight.w500
                                      : FontWeight.normal,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
          ],
        ),
      ),
    );
  }

  Future<void> _handleExamAction() async {
    if (_reviewer?.generatedExam != null &&
        _reviewer!.generatedExam!.isNotEmpty) {
      await _startExistingExam(_reviewer!.generatedExam!);
      return;
    }
    await _showCustomizationAndGenerateExam();
  }

  List<quiz_model.Question> _jumbleQuestions(
    List<quiz_model.Question> questions,
  ) {
    final mcq =
        questions
            .where((q) => q.type == quiz_model.QuestionType.multipleChoice)
            .toList();
    final tf =
        questions
            .where((q) => q.type == quiz_model.QuestionType.trueFalse)
            .toList();
    final ident =
        questions
            .where((q) => q.type == quiz_model.QuestionType.fillInTheBlank)
            .toList();
    final others =
        questions
            .where(
              (q) =>
                  q.type != quiz_model.QuestionType.multipleChoice &&
                  q.type != quiz_model.QuestionType.trueFalse &&
                  q.type != quiz_model.QuestionType.fillInTheBlank,
            )
            .toList();

    mcq.shuffle();
    tf.shuffle();
    ident.shuffle();
    others.shuffle();

    return [...mcq, ...tf, ...ident, ...others];
  }

  Future<void> _startExistingExam(String examString) async {
    setState(() => _isAiLoading = true);
    try {
      var questions = ExamParser.parseExamText(examString);
      if (questions.isEmpty) {
        throw Exception(
          "Failed to parse the saved quiz. It might be corrupted.",
        );
      }

      questions = _jumbleQuestions(questions);

      if (mounted) {
        Navigator.pushNamed(
          context,
          'take_quiz_page',
          arguments: TakeQuizPageArguments(
            questions: questions,
            reviewerId: _reviewerId,
            roomId: _userId,
            reviewerTitle: "${_reviewer!.title} Quiz",
            isCheckpoint: false,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _isAiLoading = false);
    }
  }

  Future<void> _showCustomizationAndGenerateExam() async {
    final sourceText = _reviewer?.extractedText;
    if (sourceText == null || sourceText.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            "Cannot generate quiz: reviewer content is missing. Please generate the summary first.",
          ),
        ),
      );
      return;
    }

    final options = await showDialog<QuizCustomizationOptions>(
      context: context,
      barrierDismissible: false,
      builder: (context) => QuizCustomizationDialog(sourceText: sourceText),
    );

    if (options == null) return;

    await _generateAndSaveExam(options);
  }

  Future<void> _generateAndSaveExam(QuizCustomizationOptions options) async {
    setState(() => _isAiLoading = true);
    final sourceText = _reviewer!.extractedText!;

    try {
      final examString = await GeminiService.generateContent(
        sourceText: sourceText,
        generationType: 'quiz',
        quizOptions: options,
      );

      await _getReviewerRef().update({
        'generatedExam': examString,
        'quizDifficulty': options.difficulty.name,
      });

      if (mounted) {
        setState(() {
          _reviewer!.generatedExam = examString;
        });
      }
      await _startExistingExam(examString);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Failed to generate quiz: $e")));
      }
    } finally {
      if (mounted) {
        setState(() => _isAiLoading = false);
      }
    }
  }

  Future<void> _deleteExam() async {
    final didConfirm = await _showConfirmationDialog(
      context,
      'Delete Quiz',
      'Are you sure you want to delete this quiz? Your existing attempt will also be removed.',
    );
    if (didConfirm != true) return;

    setState(() => _isAiLoading = true);
    try {
      final reviewerRef = _getReviewerRef();
      final batch = FirebaseFirestore.instance.batch();

      batch.update(reviewerRef, {
        'generatedExam': FieldValue.delete(),
        'quizDifficulty': FieldValue.delete(),
      });

      final attemptRef = FirebaseFirestore.instance
          .collection('users')
          .doc(_currentUser?.uid)
          .collection('quizAttempts')
          .doc(_reviewerId);
      batch.delete(attemptRef);

      await batch.commit();

      if (mounted) {
        setState(() {
          _reviewer!.generatedExam = null;
        });
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text("Quiz has been deleted.")));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Error deleting quiz: $e")));
      }
    } finally {
      if (mounted) setState(() => _isAiLoading = false);
    }
  }

  Future<void> _regenerateExam() async {
    final didConfirm = await _showConfirmationDialog(
      context,
      'Regenerate Quiz',
      'Are you sure you want to regenerate the quiz? The current one will be replaced and your high score will be reset.',
    );
    if (didConfirm != true) return;

    setState(() => _isAiLoading = true);
    try {
      final attemptRef = FirebaseFirestore.instance
          .collection('users')
          .doc(_currentUser?.uid)
          .collection('quizAttempts')
          .doc(_reviewerId);
      await attemptRef.delete();
    } catch (e) {
    } finally {
      if (mounted) setState(() => _isAiLoading = false);
    }

    await _showCustomizationAndGenerateExam();
  }

  Widget _buildExamTabView() {
    if (!_reviewer!.hasLearningPath) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: _buildShowcase(
            key: _examActionKey,
            title: "Quiz Locked",
            description:
                "You must generate a summary in the 'Summary' tab before you can access or generate the final quiz.",
            tooltipPosition: TooltipPosition.top,
            child: const Text(
              "A summary must be generated before a quiz can be taken.",
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    return StreamBuilder<DocumentSnapshot>(
      stream: _getReviewerRef().snapshots(),
      builder: (context, reviewerSnapshot) {
        if (!reviewerSnapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final reviewerData =
            reviewerSnapshot.data!.data() as Map<String, dynamic>?;
        final String? difficulty = reviewerData?['quizDifficulty'];
        final String? generatedExam = reviewerData?['generatedExam'];
        final bool hasGeneratedExam =
            generatedExam != null && generatedExam.isNotEmpty;

        return StreamBuilder<DocumentSnapshot>(
          stream:
              FirebaseFirestore.instance
                  .collection('users')
                  .doc(_currentUser?.uid)
                  .collection('quizAttempts')
                  .doc(_reviewerId)
                  .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            final hasAttempt = snapshot.hasData && snapshot.data!.exists;

            int highScore = 0;
            int totalQuestions = 0;
            int lastScore = 0;
            List<quiz_model.Question> lastAttemptQuestions = [];

            if (hasAttempt) {
              final attemptDoc = snapshot.data!.data() as Map<String, dynamic>;
              highScore = attemptDoc['highScore'] ?? 0;
              lastScore = attemptDoc['lastScore'] ?? 0;
              totalQuestions = attemptDoc['totalQuestions'] ?? 0;
              final List<dynamic> answeredQuestionsData =
                  attemptDoc['answeredQuestions'] ?? [];
              lastAttemptQuestions =
                  answeredQuestionsData.map((data) {
                    return quiz_model.Question.fromMap(data);
                  }).toList();
            }

            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 15,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: Icon(
                        Icons.emoji_events_rounded,
                        size: 64,
                        color: _primaryGreen,
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      "Final Quiz Challenge",
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (hasGeneratedExam && difficulty != null) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: _getDifficultyColor(
                            difficulty,
                          ).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: _getDifficultyColor(
                              difficulty,
                            ).withOpacity(0.5),
                          ),
                        ),
                        child: Text(
                          "Difficulty: ${difficulty.toUpperCase()}",
                          style: TextStyle(
                            color: _getDifficultyColor(difficulty),
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    if (hasAttempt) ...[
                      Text(
                        "Your High Score",
                        style: TextStyle(color: Colors.grey.shade600),
                      ),
                      Text(
                        "$highScore / $totalQuestions",
                        style: TextStyle(
                          fontSize: 40,
                          fontWeight: FontWeight.w900,
                          color: _primaryGreen,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        highScore == totalQuestions
                            ? "You have perfected this quiz!"
                            : "Retake the quiz to improve your score and earn more points.",
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 16,
                          color: Colors.grey,
                        ),
                      ),
                    ] else ...[
                      Text(
                        hasGeneratedExam
                            ? "The final quiz is ready. You can start it now."
                            : "Generate a final quiz from your study material.",
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 16,
                          color: Colors.grey,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        "You earn points based on your score. Retake to improve!",
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 14, color: Colors.grey),
                      ),
                    ],
                    const SizedBox(height: 40),
                    _buildShowcase(
                      key: _examActionKey,
                      title:
                          hasAttempt
                              ? "Retake Quiz"
                              : (hasGeneratedExam
                                  ? "Start Final Quiz"
                                  : "Generate Final Quiz"),
                      description:
                          hasAttempt
                              ? "Want to improve your score? You can retake the quiz anytime here."
                              : (hasGeneratedExam
                                  ? "The quiz is ready! Tap here to start testing your knowledge."
                                  : "Once you've studied the summary, tap here to generate a comprehensive final quiz."),
                      tooltipPosition: TooltipPosition.top,
                      child: ElevatedButton.icon(
                        icon: Icon(
                          hasAttempt
                              ? Icons.replay_rounded
                              : Icons.play_arrow_rounded,
                          color: Colors.white,
                        ),
                        label: Text(
                          hasAttempt
                              ? "Retake Quiz"
                              : (hasGeneratedExam
                                  ? "Start Quiz"
                                  : "Generate Quiz"),
                        ),
                        onPressed: _handleExamAction,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _primaryGreen,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 40,
                            vertical: 18,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          textStyle: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (hasAttempt)
                      TextButton.icon(
                        icon: const Icon(Icons.history_rounded),
                        label: const Text("Review Last Attempt"),
                        onPressed: () {
                          Navigator.pushNamed(
                            context,
                            'quiz_results_page',
                            arguments: QuizResultsPageArguments(
                              questions: lastAttemptQuestions,
                              score: lastScore,
                              totalQuestions: totalQuestions,
                              reviewerTitle: _reviewer?.title ?? '',
                            ),
                          );
                        },
                        style: TextButton.styleFrom(
                          foregroundColor: _primaryGreen,
                          textStyle: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Color _getDifficultyColor(String difficulty) {
    switch (difficulty.toLowerCase()) {
      case 'easy':
        return Colors.green;
      case 'medium':
        return Colors.orange;
      case 'hard':
        return Colors.red;
      default:
        return Colors.blue;
    }
  }
}

class ReviewerMasteredDialog extends StatelessWidget {
  final app_badge.Badge badge;
  final int pointsEarned;

  const ReviewerMasteredDialog({
    super.key,
    required this.badge,
    required this.pointsEarned,
  });

  @override
  Widget build(BuildContext context) {
    final Color primaryGreen = Colors.green[700]!;
    final Color accentTeal = Colors.teal[600]!;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.2),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 160,
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [primaryGreen, accentTeal],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned(
                    top: -20,
                    right: -20,
                    child: Icon(
                      Icons.star_rounded,
                      size: 100,
                      color: Colors.white.withOpacity(0.1),
                    ),
                  ),
                  Positioned(
                    bottom: -20,
                    left: -20,
                    child: Icon(
                      Icons.school_rounded,
                      size: 80,
                      color: Colors.white.withOpacity(0.1),
                    ),
                  ),
                  Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.15),
                          blurRadius: 15,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Icon(
                        Icons.verified_user_rounded,
                        color: primaryGreen,
                        size: 50,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 30),
              child: Column(
                children: [
                  Text(
                    "REVIEWER MASTERED!",
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "Congratulations!",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey[800],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    "You've successfully completed all topics and challenges for this material.",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 15,
                      height: 1.4,
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.amber[50],
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(color: Colors.amber[200]!),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.stars_rounded,
                          color: Colors.amber[700],
                          size: 24,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          "+$pointsEarned Points",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.amber[800],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: badge.color.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(color: badge.color.withOpacity(0.3)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(badge.icon, color: badge.color, size: 24),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            "'${badge.name}' Badge Unlocked!",
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Color.lerp(badge.color, Colors.black, 0.4),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryGreen,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        "Awesome!",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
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
}
