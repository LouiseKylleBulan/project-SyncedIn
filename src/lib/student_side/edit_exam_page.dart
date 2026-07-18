import 'package:flutter/material.dart';
import 'package:gemini_demo/models/question_model.dart' as exam_model;
import 'package:gemini_demo/utils/exam_parser.dart';
import 'package:gemini_demo/utils/exam_stringifier.dart';
import 'dart:math';

class EditExamPage extends StatefulWidget {
  final String initialExamContent;
  final String reviewerTitle;

  const EditExamPage({
    super.key,
    required this.initialExamContent,
    required this.reviewerTitle,
  });

  @override
  State<EditExamPage> createState() => _EditExamPageState();
}

class _EditExamPageState extends State<EditExamPage> {
  List<exam_model.Question> _questions = [];
  final Color _primaryGreen = Colors.green[700]!;
  final Color _lightBackground = const Color(0xFFF1F8E9);

  @override
  void initState() {
    super.initState();
    _questions = ExamParser.parseExamText(widget.initialExamContent);
  }

  void _saveChanges() {
    final newExamContent = ExamStringifier.stringifyQuestions(_questions);
    Navigator.of(context).pop(newExamContent);
  }

  void _addQuestion() async {
    final questionType = await showDialog<exam_model.QuestionType>(
      context: context,
      builder:
          (context) => SimpleDialog(
            title: const Text('Select Question Type'),
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            children: [
              SimpleDialogOption(
                onPressed: () {
                  Navigator.pop(
                    context,
                    exam_model.QuestionType.multipleChoice,
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    'Multiple Choice',
                    style: TextStyle(fontSize: 16, color: Colors.grey[800]),
                  ),
                ),
              ),
              SimpleDialogOption(
                onPressed: () {
                  Navigator.pop(context, exam_model.QuestionType.trueFalse);
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    'True/False',
                    style: TextStyle(fontSize: 16, color: Colors.grey[800]),
                  ),
                ),
              ),
              SimpleDialogOption(
                onPressed: () {
                  Navigator.pop(
                    context,
                    exam_model.QuestionType.fillInTheBlank,
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    'Identification',
                    style: TextStyle(fontSize: 16, color: Colors.grey[800]),
                  ),
                ),
              ),
            ],
          ),
    );

    if (questionType == null) return;

    setState(() {
      exam_model.Question newQuestion;
      final String newId = Random().nextInt(10000).toString();

      switch (questionType) {
        case exam_model.QuestionType.multipleChoice:
          newQuestion = exam_model.Question(
            id: newId,
            questionText: 'New Multiple Choice Question',
            type: exam_model.QuestionType.multipleChoice,
            options: ["A. Option 1", "B. Option 2"],
            correctAnswer: 'A',
          );
          break;
        case exam_model.QuestionType.trueFalse:
          newQuestion = exam_model.Question(
            id: newId,
            questionText: 'New True/False Question',
            type: exam_model.QuestionType.trueFalse,
            options: null,
            correctAnswer: 'True',
          );
          break;
        case exam_model.QuestionType.fillInTheBlank:
          newQuestion = exam_model.Question(
            id: newId,
            questionText: 'New Identification Question',
            type: exam_model.QuestionType.fillInTheBlank,
            options: null,
            correctAnswer: 'Your Answer Here',
          );
          break;
        default:
          return;
      }
      _questions.add(newQuestion);
    });
  }

  void _deleteQuestion(int index) {
    setState(() {
      _questions.removeAt(index);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _lightBackground,
      appBar: AppBar(
        title: Text(
          "Edit Quiz",
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: _primaryGreen,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.check_rounded),
            onPressed: _saveChanges,
            tooltip: 'Save Changes',
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
            decoration: BoxDecoration(
              color: _primaryGreen,
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(30),
                bottomRight: Radius.circular(30),
              ),
            ),
            child: Text(
              widget.reviewerTitle,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Expanded(
            child:
                _questions.isEmpty
                    ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.quiz_outlined,
                            size: 64,
                            color: Colors.grey[400],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            "No questions yet",
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    )
                    : ListView.builder(
                      padding: const EdgeInsets.all(16.0),
                      itemCount: _questions.length,
                      itemBuilder: (context, index) {
                        return _QuestionEditor(
                          key: ValueKey(_questions[index].id),
                          question: _questions[index],
                          index: index + 1,
                          onDelete: () => _deleteQuestion(index),
                          primaryColor: _primaryGreen,
                        );
                      },
                    ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _addQuestion,
        tooltip: 'Add Question',
        backgroundColor: _primaryGreen,
        foregroundColor: Colors.white,
        child: const Icon(Icons.add_rounded),
      ),
    );
  }
}

class _QuestionEditor extends StatefulWidget {
  final exam_model.Question question;
  final VoidCallback onDelete;
  final int index;
  final Color primaryColor;

  const _QuestionEditor({
    super.key,
    required this.question,
    required this.onDelete,
    required this.index,
    required this.primaryColor,
  });

  @override
  __QuestionEditorState createState() => __QuestionEditorState();
}

class __QuestionEditorState extends State<_QuestionEditor> {
  late TextEditingController _questionTextController;
  late TextEditingController _fillInTheBlankAnswerController;
  List<TextEditingController> _optionControllers = [];

  @override
  void initState() {
    super.initState();
    _questionTextController = TextEditingController(
      text: widget.question.questionText,
    );
    _questionTextController.addListener(() {
      widget.question.questionText = _questionTextController.text;
    });

    _fillInTheBlankAnswerController = TextEditingController(
      text:
          widget.question.type == exam_model.QuestionType.fillInTheBlank
              ? widget.question.correctAnswer
              : '',
    );
    _fillInTheBlankAnswerController.addListener(() {
      if (widget.question.type == exam_model.QuestionType.fillInTheBlank) {
        widget.question.correctAnswer = _fillInTheBlankAnswerController.text;
      }
    });

    if (widget.question.options != null) {
      _setupOptionControllers();
    }
  }

  void _setupOptionControllers() {
    for (var controller in _optionControllers) {
      controller.removeListener(() {});
      controller.dispose();
    }
    _optionControllers.clear();

    if (widget.question.type == exam_model.QuestionType.multipleChoice &&
        widget.question.options != null) {
      _optionControllers =
          widget.question.options!.map((opt) {
            final text = opt.length > 3 ? opt.substring(3) : '';
            final controller = TextEditingController(text: text);
            controller.addListener(() {
              _updateOptionText(controller);
            });
            return controller;
          }).toList();
    }
  }

  void _updateOptionText(TextEditingController controller) {
    final index = _optionControllers.indexOf(controller);
    if (index != -1) {
      final letter = String.fromCharCode(65 + index);
      widget.question.options![index] = '$letter. ${controller.text}';
    }
  }

  @override
  void dispose() {
    _questionTextController.dispose();
    _fillInTheBlankAnswerController.dispose();
    for (var controller in _optionControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _addOption() {
    setState(() {
      final newController = TextEditingController(text: 'New Option');
      newController.addListener(() => _updateOptionText(newController));
      _optionControllers.add(newController);
      _rebuildOptionsList();
    });
  }

  void _removeOption(int index) {
    if (_optionControllers.length <= 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("A question must have at least two choices."),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() {
      _optionControllers[index].dispose();
      _optionControllers.removeAt(index);
      _rebuildOptionsList();
      _validateCorrectAnswer();
    });
  }

  void _rebuildOptionsList() {
    List<String> newOptions = [];
    for (int i = 0; i < _optionControllers.length; i++) {
      final letter = String.fromCharCode(65 + i);
      newOptions.add('$letter. ${_optionControllers[i].text}');
    }
    widget.question.options = newOptions;
  }

  void _validateCorrectAnswer() {
    final validAnswers = List.generate(
      _optionControllers.length,
      (i) => String.fromCharCode(65 + i),
    );
    if (!validAnswers.contains(widget.question.correctAnswer)) {
      widget.question.correctAnswer = 'A';
    }
  }

  String _getQuestionTypeUIName(exam_model.QuestionType type) {
    switch (type) {
      case exam_model.QuestionType.multipleChoice:
        return 'Multiple Choice';
      case exam_model.QuestionType.trueFalse:
        return 'True/False';
      case exam_model.QuestionType.fillInTheBlank:
        return 'Identification';
      default:
        return 'Unknown';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: widget.primaryColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    "Q${widget.index}",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: widget.primaryColor,
                    ),
                  ),
                ),
                IconButton(
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    color: Colors.red[300],
                  ),
                  onPressed: widget.onDelete,
                  tooltip: 'Delete Question',
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _questionTextController,
              decoration: InputDecoration(
                labelText: 'Question Text',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey[300]!),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey[300]!),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: widget.primaryColor, width: 2),
                ),
                filled: true,
                fillColor: Colors.grey[50],
                alignLabelWithHint: true,
              ),
              maxLines: null,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<exam_model.QuestionType>(
                    decoration: InputDecoration(
                      labelText: 'Type',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 14,
                      ),
                    ),
                    value: widget.question.type,
                    onChanged: (exam_model.QuestionType? newValue) {
                      if (newValue != null) {
                        setState(() {
                          widget.question.type = newValue;
                          if (newValue ==
                              exam_model.QuestionType.multipleChoice) {
                            widget.question.options ??= [
                              "A. Option 1",
                              "B. Option 2",
                            ];
                            widget.question.correctAnswer = 'A';
                            _setupOptionControllers();
                          } else if (newValue ==
                              exam_model.QuestionType.trueFalse) {
                            widget.question.options = null;
                            widget.question.correctAnswer = 'True';
                          } else if (newValue ==
                              exam_model.QuestionType.fillInTheBlank) {
                            widget.question.options = null;
                            widget.question.correctAnswer = '';
                            _fillInTheBlankAnswerController.text = '';
                          }
                        });
                      }
                    },
                    items:
                        exam_model.QuestionType.values
                            .where(
                              (type) => type != exam_model.QuestionType.unknown,
                            )
                            .map<DropdownMenuItem<exam_model.QuestionType>>((
                              exam_model.QuestionType value,
                            ) {
                              return DropdownMenuItem<exam_model.QuestionType>(
                                value: value,
                                child: Text(_getQuestionTypeUIName(value)),
                              );
                            })
                            .toList(),
                  ),
                ),
              ],
            ),
            if (widget.question.type == exam_model.QuestionType.multipleChoice)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Column(children: _buildMultipleChoiceEditors()),
              ),
            const SizedBox(height: 16),
            const Text(
              "Correct Answer",
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 8),
            _buildAnswerEditor(),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildMultipleChoiceEditors() {
    List<Widget> editors = [];
    for (int i = 0; i < _optionControllers.length; i++) {
      editors.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 12.0),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _optionControllers[i],
                  decoration: InputDecoration(
                    labelText: 'Option ${String.fromCharCode(65 + i)}',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                icon: const Icon(
                  Icons.remove_circle_outline_rounded,
                  color: Colors.grey,
                ),
                onPressed: () => _removeOption(i),
                tooltip: 'Remove Choice',
              ),
            ],
          ),
        ),
      );
    }
    editors.add(
      Padding(
        padding: const EdgeInsets.only(top: 4.0),
        child: SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _addOption,
            icon: Icon(Icons.add, color: widget.primaryColor),
            label: Text(
              'Add Choice',
              style: TextStyle(color: widget.primaryColor),
            ),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 12),
              side: BorderSide(color: widget.primaryColor.withOpacity(0.5)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      ),
    );
    return editors;
  }

  Widget _buildAnswerEditor() {
    switch (widget.question.type) {
      case exam_model.QuestionType.multipleChoice:
        final int optionsCount = _optionControllers.length;
        if (optionsCount == 0) return const SizedBox.shrink();

        final List<String> availableAnswers = List.generate(
          optionsCount,
          (index) => String.fromCharCode(65 + index),
        );

        final String currentAnswer =
            availableAnswers.contains(widget.question.correctAnswer)
                ? widget.question.correctAnswer
                : availableAnswers.first;

        if (widget.question.correctAnswer != currentAnswer) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              setState(() {
                widget.question.correctAnswer = currentAnswer;
              });
            }
          });
        }

        return Container(
          decoration: BoxDecoration(
            color: widget.primaryColor.withOpacity(0.05),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: widget.primaryColor.withOpacity(0.2)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              isExpanded: true,
              value: currentAnswer,
              onChanged: (String? newValue) {
                if (newValue != null) {
                  setState(() {
                    widget.question.correctAnswer = newValue;
                  });
                }
              },
              items:
                  availableAnswers.map<DropdownMenuItem<String>>((
                    String value,
                  ) {
                    return DropdownMenuItem<String>(
                      value: value,
                      child: Text(
                        'Option $value',
                        style: TextStyle(
                          color: widget.primaryColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    );
                  }).toList(),
            ),
          ),
        );
      case exam_model.QuestionType.trueFalse:
        return Container(
          decoration: BoxDecoration(
            color: widget.primaryColor.withOpacity(0.05),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: widget.primaryColor.withOpacity(0.2)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              isExpanded: true,
              value: widget.question.correctAnswer,
              onChanged: (String? newValue) {
                setState(() {
                  widget.question.correctAnswer = newValue!;
                });
              },
              items:
                  ['True', 'False'].map<DropdownMenuItem<String>>((
                    String value,
                  ) {
                    return DropdownMenuItem<String>(
                      value: value,
                      child: Text(
                        value,
                        style: TextStyle(
                          color: widget.primaryColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    );
                  }).toList(),
            ),
          ),
        );
      case exam_model.QuestionType.fillInTheBlank:
        return TextField(
          controller: _fillInTheBlankAnswerController,
          decoration: InputDecoration(
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey[300]!),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: widget.primaryColor, width: 2),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 14,
            ),
          ),
        );
      default:
        return const SizedBox.shrink();
    }
  }
}
