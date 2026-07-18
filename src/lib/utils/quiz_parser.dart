import 'package:gemini_demo/models/question_model.dart';

class QuizParser {
  static String? _extractContent(String tag, String source) {
    final startTag = '<$tag>';
    final endTag = '</$tag>';
    final startIndex = source.indexOf(startTag);
    if (startIndex == -1) return null;

    final endIndex = source.indexOf(endTag, startIndex + startTag.length);
    if (endIndex != -1) {
      return source.substring(startIndex + startTag.length, endIndex).trim();
    }
    return null;
  }

  static List<Question> parseSimplifiedQuizText(String rawQuizText) {
    if (rawQuizText.trim().isEmpty) {
      return [];
    }

    String sanitizedText = rawQuizText.trim();
    if (sanitizedText.startsWith('```')) {
      final firstNewline = sanitizedText.indexOf('\n');
      if (firstNewline != -1) {
        sanitizedText = sanitizedText.substring(firstNewline + 1);
      }
      if (sanitizedText.endsWith('```')) {
        sanitizedText = sanitizedText.substring(
          0,
          sanitizedText.lastIndexOf('```'),
        );
      }
    }

    final String? formattedQuizContent = _extractContent(
      'FORMATTED_QUIZ',
      sanitizedText,
    );
    final String contentToParse = formattedQuizContent ?? sanitizedText;

    final List<Question> questions = [];
    if (contentToParse.trim().isEmpty) return questions;

    final RegExp questionRegEx = RegExp(
      r'<QUESTION_START>(.*?)(<\/QUESTION_END>|<\/QUESTION_START>)',
      dotAll: true,
    );

    final matches = questionRegEx.allMatches(contentToParse);

    for (final match in matches) {
      final block = match.group(1);
      if (block == null) continue;

      final id = _extractContent('ID', block);
      final typeStr = _extractContent('TYPE', block);
      final text = _extractContent('TEXT', block);
      final answer = _extractContent('ANSWER', block);
      final optionsContent = _extractContent('OPTIONS', block);

      if (id != null && typeStr != null && text != null && answer != null) {
        final QuestionType type = _getQuestionTypeFromString(typeStr);
        final List<String> options = [];

        if (optionsContent != null && optionsContent.isNotEmpty) {
          final RegExp optionRegex = RegExp(
            r'<([A-Z])>(.*?)</\1>', // FIX: Changed [A-D] to [A-Z]
            dotAll: true,
          );
          optionRegex.allMatches(optionsContent).forEach((optionMatch) {
            final letter = optionMatch.group(1)?.trim();
            final optionText = optionMatch.group(2)?.trim();
            if (letter != null && optionText != null) {
              options.add("$letter. $optionText");
            }
          });
        }

        questions.add(
          Question(
            id: id,
            questionText: text,
            type: type,
            options: options.isNotEmpty ? options : null,
            correctAnswer: answer,
          ),
        );
      }
    }

    questions.sort((a, b) {
      return _getSortOrder(a.type).compareTo(_getSortOrder(b.type));
    });

    return questions;
  }

  static int _getSortOrder(QuestionType type) {
    switch (type) {
      case QuestionType.multipleChoice:
        return 1;
      case QuestionType.trueFalse:
        return 2;
      case QuestionType.fillInTheBlank:
        return 3;
      default:
        return 4;
    }
  }

  static QuestionType _getQuestionTypeFromString(String typeStr) {
    String upperType = typeStr.toUpperCase();
    if (upperType == 'MCQ' || upperType == 'APP_MCQ') {
      return QuestionType.multipleChoice;
    } else if (upperType == 'TF') {
      return QuestionType.trueFalse;
    } else if (upperType == 'FITB') {
      return QuestionType.fillInTheBlank;
    }
    return QuestionType.unknown;
  }

  static String? extractFormattedQuizContent(String rawQuizText) {
    return _extractContent('FORMATTED_QUIZ', rawQuizText);
  }

  static int countQuestions(String quizContent) {
    return '<QUESTION_START>'.allMatches(quizContent).length;
  }
}
