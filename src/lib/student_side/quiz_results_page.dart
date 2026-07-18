import 'package:flutter/material.dart';
import 'package:gemini_demo/models/question_model.dart' as quiz_model;

class QuizResultsPageArguments {
  final List<quiz_model.Question> questions;
  final int score;
  final int totalQuestions;
  final String reviewerTitle;
  final int? pointsAwarded;
  final int? previousHighScore;

  QuizResultsPageArguments({
    required this.questions,
    required this.score,
    required this.totalQuestions,
    required this.reviewerTitle,
    this.pointsAwarded,
    this.previousHighScore,
  });
}

class QuizResultsPage extends StatelessWidget {
  const QuizResultsPage({super.key});

  String _getFormattedAnswerText(
    quiz_model.Question question,
    String? answerLetter,
  ) {
    if (answerLetter == null || answerLetter.trim().isEmpty) {
      return "Not Answered";
    }

    if (question.type == quiz_model.QuestionType.multipleChoice &&
        question.options != null) {
      final matchingOption = question.options!.firstWhere(
        (option) =>
            option.trim().toUpperCase().startsWith(answerLetter.toUpperCase()),
        orElse: () => answerLetter,
      );
      return matchingOption;
    }
    return answerLetter;
  }

  Widget _buildFeedbackWidget(QuizResultsPageArguments args) {
    if (args.pointsAwarded == null || args.previousHighScore == null) {
      return const SizedBox.shrink();
    }

    String feedbackText;
    IconData feedbackIcon;
    Color feedbackColor;
    Color textColor;

    if (args.previousHighScore == 0) {
      feedbackText =
          "Congratulations on your first attempt! You scored ${args.score}/${args.totalQuestions} and earned ${args.pointsAwarded} points.";
      feedbackIcon = Icons.emoji_events_outlined;
      feedbackColor = Colors.amber;
      textColor = Colors.amber.shade800;
    } else if (args.pointsAwarded! > 0) {
      if (args.score == args.totalQuestions) {
        feedbackText =
            "Outstanding! You've perfected the quiz and earned the final ${args.pointsAwarded} points. Your total score is now ${args.score}.";
        feedbackIcon = Icons.star;
        feedbackColor = Colors.amber;
        textColor = Colors.amber.shade800;
      } else {
        feedbackText =
            "Excellent! You improved your score from ${args.previousHighScore} to ${args.score}. You've earned ${args.pointsAwarded} new points!";
        feedbackIcon = Icons.trending_up;
        feedbackColor = Colors.green;
        textColor = Colors.green.shade800;
      }
    } else {
      if (args.score == args.totalQuestions) {
        feedbackText =
            "You have already perfected this quiz. No more points can be earned.";
        feedbackIcon = Icons.verified_user;
        feedbackColor = Colors.blue;
        textColor = Colors.blue.shade800;
      } else {
        feedbackText =
            "You scored ${args.score}/${args.totalQuestions}. Your high score is still ${args.previousHighScore}. Score higher on your next attempt to earn more points!";
        feedbackIcon = Icons.replay;
        feedbackColor = Colors.orange;
        textColor = Colors.orange.shade800;
      }
    }

    return Container(
      padding: const EdgeInsets.all(16.0),
      margin: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
      decoration: BoxDecoration(
        color: feedbackColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: feedbackColor),
      ),
      child: Row(
        children: [
          Icon(feedbackIcon, color: feedbackColor, size: 30),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              feedbackText,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: textColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final args =
        ModalRoute.of(context)!.settings.arguments as QuizResultsPageArguments?;

    if (args == null) {
      return Scaffold(
        appBar: AppBar(title: const Text("Quiz Results")),
        body: const Center(child: Text("Error: Could not load quiz results.")),
      );
    }

    final double percentage =
        args.totalQuestions > 0
            ? (args.score / args.totalQuestions) * 100
            : 0.0;

    return Scaffold(
      appBar: AppBar(
        title: Text("Results: ${args.reviewerTitle}"),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        automaticallyImplyLeading: false,
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24.0),
            color: Colors.grey[200],
            child: Column(
              children: [
                const Text(
                  'Your Score This Attempt',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.green,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  '${args.score} / ${args.totalQuestions}',
                  style: const TextStyle(
                    fontSize: 48,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '(${percentage.toStringAsFixed(1)}%)',
                  style: const TextStyle(fontSize: 20, color: Colors.grey),
                ),
              ],
            ),
          ),
          _buildFeedbackWidget(args),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(8.0),
              itemCount: args.questions.length,
              itemBuilder: (context, index) {
                final question = args.questions[index];
                final isCorrect = question.isCorrect ?? false;

                final formattedUserAnswer = _getFormattedAnswerText(
                  question,
                  question.userAnswer,
                );
                final formattedCorrectAnswer = _getFormattedAnswerText(
                  question,
                  question.correctAnswer,
                );

                return Card(
                  elevation: 2.0,
                  margin: const EdgeInsets.symmetric(vertical: 8.0),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                    side: BorderSide(
                      color:
                          isCorrect
                              ? Colors.green.shade100
                              : Colors.red.shade100,
                      width: 2,
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Question ${index + 1}: ${question.questionText}',
                          style: const TextStyle(
                            fontSize: 16.0,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 12.0),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              isCorrect ? Icons.check_circle : Icons.cancel,
                              color: isCorrect ? Colors.green : Colors.red,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Your Answer: $formattedUserAnswer',
                                style: TextStyle(
                                  fontSize: 15.0,
                                  color: isCorrect ? Colors.green : Colors.red,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8.0),
                        if (!isCorrect)
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.lightbulb_outline,
                                color: Colors.green.shade300,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Correct Answer: $formattedCorrectAnswer',
                                  style: const TextStyle(
                                    fontSize: 15.0,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.green,
                                  ),
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(16.0),
        child: ElevatedButton(
          onPressed: () {
            if (Navigator.canPop(context)) {
              Navigator.of(context).pop();
            }
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.green,
            foregroundColor: Colors.white,
            minimumSize: const Size(double.infinity, 50),
          ),
          child: const Text('Done'),
        ),
      ),
    );
  }
}
