import 'package:gemini_demo/models/question_model.dart';

class QuizStringifier {
  static String stringifyQuestions(List<Question> questions) {
    final buffer = StringBuffer();
    buffer.writeln('<FORMATTED_QUIZ>');
    for (final q in questions) {
      buffer.writeln('<QUESTION_START>');
      buffer.writeln('<ID>${q.id}</ID>');
      buffer.writeln('<TYPE>${_getStringFromQuestionType(q.type)}</TYPE>');
      buffer.writeln('<TEXT>${q.questionText}</TEXT>');
      if (q.options != null && q.options!.isNotEmpty) {
        buffer.writeln('<OPTIONS>');
        // Ensure options are A, B, C, D
        for (int i = 0; i < q.options!.length; i++) {
          String letter = String.fromCharCode(65 + i); // A, B, C...
          String optionText = q.options![i];
          // Strip existing prefixes like "A. " if they exist
          if (optionText.length > 2 && optionText[1] == '.') {
            optionText = optionText.substring(3);
          }
          buffer.writeln('<$letter>$optionText</$letter>');
        }
        buffer.writeln('</OPTIONS>');
      }
      buffer.writeln('<ANSWER>${q.correctAnswer}</ANSWER>');
      buffer.writeln('</QUESTION_END>');
    }
    buffer.writeln('</FORMATTED_QUIZ>');
    return buffer.toString();
  }

  static String _getStringFromQuestionType(QuestionType type) {
    switch (type) {
      case QuestionType.multipleChoice:
        return 'MCQ';
      case QuestionType.trueFalse:
        return 'TF';
      case QuestionType.fillInTheBlank:
        return 'FITB';
      default:
        return 'UNKNOWN';
    }
  }
}
