import 'package:gemini_demo/models/question_model.dart';

class ExamParser {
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

  static QuestionType _getQuestionTypeFromString(String typeStr) {
    switch (typeStr.toUpperCase()) {
      case 'MCQ':
        return QuestionType.multipleChoice;
      case 'TF':
        return QuestionType.trueFalse;
      case 'FITB':
        return QuestionType.fillInTheBlank;
      default:
        return QuestionType.unknown;
    }
  }

  static List<Question> parseExamText(String rawText) {
    if (rawText.trim().isEmpty) {
      return [];
    }

    String sanitizedText = rawText.trim();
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

    final String contentToParse =
        _extractContent('FORMATTED_QUIZ', sanitizedText) ?? sanitizedText;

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
      String? answer = _extractContent('ANSWER', block);
      final optionsContent = _extractContent('OPTIONS', block);

      if (id != null && typeStr != null && text != null && answer != null) {
        final QuestionType type = _getQuestionTypeFromString(typeStr);
        final List<String> options = [];

        if (type == QuestionType.multipleChoice &&
            optionsContent != null &&
            optionsContent.isNotEmpty) {
          final RegExp optionRegex = RegExp(
            r'<([A-Z])>(.*?)</\1>',
            dotAll: true,
          );

          final List<Map<String, String>> tempOptions = [];

          optionRegex.allMatches(optionsContent).forEach((optionMatch) {
            final oldLetter = optionMatch.group(1)?.trim();
            final optionText = optionMatch.group(2)?.trim();
            if (oldLetter != null && optionText != null) {
              tempOptions.add({'letter': oldLetter, 'text': optionText});
            }
          });

          final Map<String, String> letterMapping = {};
          int charCode = 65;

          for (var opt in tempOptions) {
            String newLetter = String.fromCharCode(charCode++);
            String oldLetter = opt['letter']!;
            letterMapping[oldLetter] = newLetter;
            options.add("$newLetter. ${opt['text']}");
          }

          String cleanAnswer = answer!.trim();
          if (letterMapping.containsKey(cleanAnswer)) {
            answer = letterMapping[cleanAnswer];
          } else {
            for (var entry in letterMapping.entries) {
              if (cleanAnswer.startsWith("${entry.key}")) {
                answer = cleanAnswer.replaceFirst(entry.key, entry.value);
                break;
              }
            }
          }
        }

        questions.add(
          Question(
            id: id,
            questionText: text,
            type: type,
            options: options.isNotEmpty ? options : null,
            correctAnswer: answer!,
          ),
        );
      }
    }
    return questions;
  }
}
