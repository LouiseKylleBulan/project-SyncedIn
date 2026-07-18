import 'package:gemini_demo/models/question_model.dart';

class ExamStringifier {
  static String stringifyQuestions(List<Question> questions) {
    StringBuffer buffer = StringBuffer();

    buffer.writeln('<FORMATTED_QUIZ>');

    for (final q in questions) {
      buffer.writeln('<QUESTION_START>');
      // Ensure the ID format is consistent
      buffer.writeln('<ID>${q.id.startsWith("Q") ? q.id : "Q${q.id}"}</ID>');
      buffer.writeln('<TYPE>${_getQuestionTypeString(q.type)}</TYPE>');
      buffer.writeln('<TEXT>${q.questionText}</TEXT>');

      if (q.type == QuestionType.multipleChoice &&
          q.options != null &&
          q.options!.isNotEmpty) {
        buffer.writeln('<OPTIONS>');
        for (var option in q.options!) {
          // This part is the fix. It correctly parses "A. Option Text"
          // and converts it back to "<A>Option Text</A>".
          final match = RegExp(
            r'^([A-Z])\.\s*(.*)', // FIX: Changed [A-D] to [A-Z]
            dotAll: true,
          ).firstMatch(option);
          if (match != null) {
            final letter = match.group(1)!;
            final text = match.group(2)!.trim();
            buffer.writeln('<$letter>$text</$letter>');
          }
        }
        buffer.writeln('</OPTIONS>');
      }

      buffer.writeln('<ANSWER>${q.correctAnswer}</ANSWER>');
      buffer.writeln('</QUESTION_END>');
    }

    buffer.writeln('</FORMATTED_QUIZ>');

    return buffer.toString();
  }

  static String _getQuestionTypeString(QuestionType type) {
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
