import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:gemini_demo/models/question_model.dart' as quiz_model;
import 'package:gemini_demo/providers/points_provider.dart';
import 'package:gemini_demo/student_side/quiz_results_page.dart';
import 'package:provider/provider.dart';
import '../services/badge_service.dart';

class TakeQuizPageArguments {
  final List<quiz_model.Question> questions;
  final String reviewerId;
  final String roomId;
  final String reviewerTitle;
  final String? unitId;
  final bool isCheckpoint;

  TakeQuizPageArguments({
    required this.questions,
    required this.reviewerId,
    required this.roomId,
    required this.reviewerTitle,
    this.unitId,
    this.isCheckpoint = false,
  });
}

class TakeQuizPage extends StatefulWidget {
  const TakeQuizPage({super.key});

  @override
  State<TakeQuizPage> createState() => _TakeQuizPageState();
}

class _TakeQuizPageState extends State<TakeQuizPage> {
  late TakeQuizPageArguments _args;
  final PageController _pageController = PageController();
  int _currentIndex = 0;
  bool _isLoading = false;
  final Map<int, String> _userAnswers = {};

  final Color _primaryGreen = Colors.green[700]!;
  final Color _accentTeal = Colors.teal[600]!;
  final Color _lightBackground = const Color(0xFFF1F8E9);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args =
        ModalRoute.of(context)!.settings.arguments as TakeQuizPageArguments;
    _args = args;
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _submitQuiz() async {
    setState(() => _isLoading = true);

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("You must be logged in to submit an exam."),
        ),
      );
      setState(() => _isLoading = false);
      return;
    }

    if (_args.isCheckpoint) {
      if (mounted) Navigator.of(context).pop(true);
      return;
    }

    int score = 0;
    for (int i = 0; i < _args.questions.length; i++) {
      final question = _args.questions[i];
      final userAnswer = _userAnswers[i];
      question.userAnswer = userAnswer;

      final correctAnswerNormalized =
          question.correctAnswer.trim().toLowerCase();
      final userAnswerNormalized = userAnswer?.trim().toLowerCase();

      if (userAnswerNormalized != null &&
          userAnswerNormalized == correctAnswerNormalized) {
        score++;
        question.isCorrect = true;
      } else {
        question.isCorrect = false;
      }
    }

    try {
      final userRef = FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid);
      final DocumentReference attemptRef = userRef
          .collection('quizAttempts')
          .doc(_args.reviewerId);

      int pointsAwarded = 0;
      int previousHighScore = 0;

      await FirebaseFirestore.instance.runTransaction((transaction) async {
        final DocumentSnapshot attemptSnap = await transaction.get(attemptRef);

        if (attemptSnap.exists) {
          previousHighScore =
              (attemptSnap.data() as Map<String, dynamic>)['highScore'] ?? 0;
        }

        if (score > previousHighScore) {
          pointsAwarded = score - previousHighScore;
        }

        final attemptData = {
          'reviewerId': _args.reviewerId,
          'reviewerTitle': _args.reviewerTitle,
          'roomId': _args.roomId,
          'lastScore': score,
          'highScore': score > previousHighScore ? score : previousHighScore,
          'totalQuestions': _args.questions.length,
          'timestamp': FieldValue.serverTimestamp(),
          'answeredQuestions': _args.questions.map((q) => q.toMap()).toList(),
        };

        if (attemptSnap.exists) {
          transaction.update(attemptRef, attemptData);
        } else {
          transaction.set(attemptRef, attemptData);
        }

        if (pointsAwarded > 0) {
          final isPersonalReviewer = _args.roomId == user.uid;
          if (isPersonalReviewer) {
            // For personal quizzes, just add points to the user's currency.
            await Provider.of<PointsProvider>(
              context,
              listen: false,
            ).addPoints(pointsAwarded);
          } else {
            // For group room quizzes, update the leaderboard score.
            final roomRef = FirebaseFirestore.instance
                .collection('rooms')
                .doc(_args.roomId);
            transaction.update(roomRef, {
              'members.${user.uid}.score': FieldValue.increment(pointsAwarded),
            });

            // FIX: Also add points to the user's personal currency.
            await Provider.of<PointsProvider>(
              context,
              listen: false,
            ).addPoints(pointsAwarded);
          }
        }
      });

      await BadgeService().checkAndAwardExamBadges(
        context,
        score,
        _args.questions.length,
      );

      if (mounted) {
        Navigator.pushReplacementNamed(
          context,
          'quiz_results_page',
          arguments: QuizResultsPageArguments(
            questions: _args.questions,
            score: score,
            totalQuestions: _args.questions.length,
            reviewerTitle: _args.reviewerTitle,
            pointsAwarded: pointsAwarded,
            previousHighScore: previousHighScore,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Failed to submit exam: $e")));
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(_args.reviewerTitle),
        backgroundColor: Colors.transparent,
        foregroundColor: _primaryGreen,
        elevation: 0,
        centerTitle: true,
        iconTheme: IconThemeData(color: _primaryGreen),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [_lightBackground, Colors.white],
            stops: const [0.0, 0.6],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Progress Bar
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24.0,
                  vertical: 12.0,
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "Question ${_currentIndex + 1}",
                          style: TextStyle(
                            color: _primaryGreen,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        Text(
                          "${_args.questions.length} Total",
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: LinearProgressIndicator(
                        value: (_currentIndex + 1) / _args.questions.length,
                        backgroundColor: Colors.grey.shade300,
                        color: _primaryGreen,
                        minHeight: 8,
                      ),
                    ),
                  ],
                ),
              ),

              // Question Card PageView
              Expanded(
                child: Stack(
                  children: [
                    PageView.builder(
                      controller: _pageController,
                      physics:
                          const NeverScrollableScrollPhysics(), // Prevent swipe to force button use
                      itemCount: _args.questions.length,
                      onPageChanged: (index) {
                        setState(() {
                          _currentIndex = index;
                        });
                      },
                      itemBuilder: (context, index) {
                        return _buildQuestionCard(
                          _args.questions[index],
                          index,
                        );
                      },
                    ),
                    if (_isLoading)
                      Container(
                        color: Colors.white.withOpacity(0.8),
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              CircularProgressIndicator(color: _primaryGreen),
                              const SizedBox(height: 16),
                              Text(
                                "Submitting...",
                                style: TextStyle(
                                  color: _primaryGreen,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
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
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(20.0),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              offset: const Offset(0, -4),
              blurRadius: 10,
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Previous Button
            TextButton.icon(
              onPressed:
                  _currentIndex > 0
                      ? () => _pageController.previousPage(
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeOutCubic,
                      )
                      : null,
              icon: const Icon(Icons.arrow_back_rounded),
              label: const Text('Back'),
              style: TextButton.styleFrom(
                foregroundColor: Colors.grey.shade600,
                disabledForegroundColor: Colors.grey.shade300,
              ),
            ),

            // Next/Submit Button
            ElevatedButton(
              onPressed:
                  _isLoading
                      ? null
                      : (_currentIndex == _args.questions.length - 1
                          ? _submitQuiz
                          : () => _pageController.nextPage(
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeOutCubic,
                          )),
              style: ElevatedButton.styleFrom(
                backgroundColor: _primaryGreen,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 12,
                ),
                shape: const StadiumBorder(),
                elevation: 4,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _currentIndex == _args.questions.length - 1
                        ? 'Submit Exam'
                        : 'Next',
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    _currentIndex == _args.questions.length - 1
                        ? Icons.check_circle_outline
                        : Icons.arrow_forward_rounded,
                    color: Colors.white,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuestionCard(quiz_model.Question question, int index) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Question Box
          Container(
            padding: const EdgeInsets.all(24.0),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: _primaryGreen.withOpacity(0.1),
                  offset: const Offset(0, 4),
                  blurRadius: 12,
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: _accentTeal.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        question.type == quiz_model.QuestionType.multipleChoice
                            ? "Multiple Choice"
                            : question.type == quiz_model.QuestionType.trueFalse
                            ? "True or False"
                            : "Fill in the Blank",
                        style: TextStyle(
                          color: _accentTeal,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  question.questionText,
                  style: const TextStyle(
                    fontSize: 20.0,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24.0),

          // Options
          if (question.type == quiz_model.QuestionType.multipleChoice)
            ..._buildCustomOptions(question, index),
          if (question.type == quiz_model.QuestionType.trueFalse)
            ..._buildTrueFalseCustomOptions(question, index),
          if (question.type == quiz_model.QuestionType.fillInTheBlank)
            _buildFillInTheBlank(question, index),

          const SizedBox(height: 100), // Spacing for bottom nav
        ],
      ),
    );
  }

  // Custom Option Builder to replace boring Radios
  List<Widget> _buildCustomOptions(quiz_model.Question question, int index) {
    return question.options!.map((option) {
      String optionValue = option.substring(0, 1);
      bool isSelected = _userAnswers[index] == optionValue;

      return GestureDetector(
        onTap: () {
          setState(() {
            _userAnswers[index] = optionValue;
          });
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isSelected ? _primaryGreen.withOpacity(0.05) : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? _primaryGreen : Colors.grey.shade300,
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isSelected ? _primaryGreen : Colors.transparent,
                  border: Border.all(
                    color: isSelected ? _primaryGreen : Colors.grey.shade400,
                    width: 2,
                  ),
                ),
                child:
                    isSelected
                        ? const Icon(Icons.check, size: 16, color: Colors.white)
                        : null,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  option,
                  style: TextStyle(
                    fontSize: 16,
                    color: isSelected ? _primaryGreen : Colors.black87,
                    fontWeight:
                        isSelected ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }).toList();
  }

  List<Widget> _buildTrueFalseCustomOptions(
    quiz_model.Question question,
    int index,
  ) {
    final options = ['True', 'False'];
    return options.map((option) {
      bool isSelected = _userAnswers[index] == option;
      return GestureDetector(
        onTap: () {
          setState(() {
            _userAnswers[index] = option;
          });
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isSelected ? _primaryGreen.withOpacity(0.05) : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? _primaryGreen : Colors.grey.shade300,
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isSelected ? _primaryGreen : Colors.transparent,
                  border: Border.all(
                    color: isSelected ? _primaryGreen : Colors.grey.shade400,
                    width: 2,
                  ),
                ),
                child:
                    isSelected
                        ? const Icon(Icons.check, size: 16, color: Colors.white)
                        : null,
              ),
              const SizedBox(width: 16),
              Text(
                option,
                style: TextStyle(
                  fontSize: 16,
                  color: isSelected ? _primaryGreen : Colors.black87,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ],
          ),
        ),
      );
    }).toList();
  }

  Widget _buildFillInTheBlank(quiz_model.Question question, int index) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: TextFormField(
        initialValue: _userAnswers[index],
        onChanged: (value) {
          _userAnswers[index] = value;
        },
        style: const TextStyle(fontSize: 18),
        decoration: InputDecoration(
          labelText: 'Type your answer here',
          labelStyle: TextStyle(color: Colors.grey.shade600),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey.shade300),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: _primaryGreen, width: 2),
          ),
          filled: true,
          fillColor: Colors.grey.shade50,
          prefixIcon: Icon(Icons.edit, color: _primaryGreen),
        ),
      ),
    );
  }
}
