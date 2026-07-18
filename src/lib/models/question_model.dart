enum QuestionType {
  multipleChoice,
  trueFalse,
  fillInTheBlank,
  unknown;

  static QuestionType fromString(String? type) {
    switch (type?.toLowerCase()) {
      case 'multiplechoice':
      case 'mcq':
        return QuestionType.multipleChoice;
      case 'truefalse':
      case 'tf':
        return QuestionType.trueFalse;
      case 'fillintheblank':
      case 'fitb':
        return QuestionType.fillInTheBlank;
      default:
        return QuestionType.unknown;
    }
  }

  String toJsonString() {
    return toString().split('.').last;
  }
}

class Question {
  final String id;
  String questionText;
  List<String>? options;
  String correctAnswer;
  QuestionType type;
  String? userAnswer;
  bool? isCorrect;

  Question({
    required this.id,
    required this.questionText,
    this.options,
    required this.correctAnswer,
    required this.type,
    this.userAnswer,
    this.isCorrect,
  });

  factory Question.fromMap(Map<String, dynamic> map) {
    return Question(
      id: map['id'] as String,
      questionText: map['questionText'] as String,
      options:
          map['options'] != null ? List<String>.from(map['options']) : null,
      correctAnswer: map['correctAnswer'] as String,
      type: QuestionType.fromString(map['type'] as String?),
      userAnswer: map['userAnswer'] as String?,
      isCorrect: map['isCorrect'] as bool?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'questionText': questionText,
      'options': options,
      'correctAnswer': correctAnswer,
      'type': type.toJsonString(),
      'userAnswer': userAnswer,
      'isCorrect': isCorrect,
    };
  }
}
