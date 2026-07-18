import 'dart:convert';
import '../models/unit_model.dart';

class StructuredReviewerParser {
  static String _markdownToQuillDelta(String text) {
    final List<Map<String, dynamic>> deltaOps = [];
    final RegExp markdownRegex = RegExp(
      r'(\*\*(.*?)\*\*|\*(.*?)\*)',
      dotAll: true,
    );
    int lastIndex = 0;

    for (final match in markdownRegex.allMatches(text)) {
      if (match.start > lastIndex) {
        deltaOps.add({'insert': text.substring(lastIndex, match.start)});
      }

      final String? boldText = match.group(2);
      final String? italicText = match.group(3);

      if (boldText != null && boldText.isNotEmpty) {
        deltaOps.add({
          'insert': boldText,
          'attributes': {'bold': true},
        });
      } else if (italicText != null && italicText.isNotEmpty) {
        deltaOps.add({
          'insert': italicText,
          'attributes': {'italic': true},
        });
      }
      lastIndex = match.end;
    }

    if (lastIndex < text.length) {
      deltaOps.add({'insert': text.substring(lastIndex)});
    }

    if (deltaOps.isEmpty && text.isNotEmpty) {
      deltaOps.add({'insert': '$text\n'});
    } else if (deltaOps.isNotEmpty) {
      var lastOp = deltaOps.last;
      if (lastOp.containsKey('insert')) {
        var lastInsert = lastOp['insert'] as String;
        if (!lastInsert.endsWith('\n')) {
          deltaOps.add({'insert': '\n'});
        }
      } else {
        deltaOps.add({'insert': '\n'});
      }
    }
    return jsonEncode(deltaOps);
  }

  static String _extractTagContent(String tagName, String source) {
    final startTag = '<$tagName>';
    final endTag = '</$tagName>';
    final startIndex = source.indexOf(startTag);
    if (startIndex == -1) return '';
    final endIndex = source.indexOf(endTag, startIndex + startTag.length);
    if (endIndex == -1) return '';
    return source.substring(startIndex + startTag.length, endIndex).trim();
  }

  static List<Unit> parse(String rawAiResponse) {
    final List<Unit> units = [];
    if (rawAiResponse.trim().isEmpty) {
      return units;
    }

    final RegExp unitRegex = RegExp(r'<UNIT>(.*?)</UNIT>', dotAll: true);
    final matches = unitRegex.allMatches(rawAiResponse);
    int order = 1;

    for (final match in matches) {
      final unitBlock = match.group(1);
      if (unitBlock != null) {
        final title = _extractTagContent('TITLE', unitBlock);
        String content = _extractTagContent('CONTENT', unitBlock);
        final checkpointQuiz = _extractTagContent('CHECKPOINT_QUIZ', unitBlock);

        final String quillJsonContent = _markdownToQuillDelta(content);

        if (title.isNotEmpty &&
            quillJsonContent.isNotEmpty &&
            checkpointQuiz.isNotEmpty) {
          units.add(
            Unit(
              id: '',
              title: title,
              content: quillJsonContent,
              checkpointQuiz: checkpointQuiz,
              order: order++,
            ),
          );
        }
      }
    }
    return units;
  }
}
