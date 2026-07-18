import 'package:gemini_demo/models/question_model.dart';

enum QuizDifficulty { easy, medium, hard }

class QuizCustomizationOptions {
  final double numberOfItems;
  final Set<QuestionType> questionTypes;
  final QuizDifficulty difficulty;

  QuizCustomizationOptions({
    required this.numberOfItems,
    required this.questionTypes,
    required this.difficulty,
  });
}

class QuestionRange {
  final int min;
  final int max;
  final int recommended;

  QuestionRange({
    required this.min,
    required this.max,
    required this.recommended,
  });

  factory QuestionRange.fromJson(Map<String, dynamic> json) {
    return QuestionRange(
      min: (json['min'] ?? 5).toInt(),
      max: (json['max'] ?? 50).toInt(),
      recommended: (json['recommended'] ?? 20).toInt(),
    );
  }
}
