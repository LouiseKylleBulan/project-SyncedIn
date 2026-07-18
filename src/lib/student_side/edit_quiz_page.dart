import 'package:flutter/material.dart';
import 'package:gemini_demo/models/question_model.dart' as quiz_model;
import 'package:gemini_demo/utils/quiz_parser.dart';
import 'package:gemini_demo/utils/quiz_stringifier.dart';
import 'dart:math';

class EditQuizPage extends StatefulWidget {
  final String initialQuizContent;
  final String unitTitle;

  const EditQuizPage({
    super.key,
    required this.initialQuizContent,
    required this.unitTitle,
  });

  @override
  State<EditQuizPage> createState() => _EditQuizPageState();
}

class _EditQuizPageState extends State<EditQuizPage> {
  List<quiz_model.Question> _questions = [];
  final Color _primaryGreen = Colors.green[700]!;
  final Color _lightBackground = const Color(0xFFF1F8E9);

  @override
  void initState() {
    super.initState();
    _questions = QuizParser.parseSimplifiedQuizText(widget.initialQuizContent);
  }

  void _saveChanges() {
    final newQuizContent = QuizStringifier.stringifyQuestions(_questions);
    Navigator.of(context).pop(newQuizContent);
  }

  void _addQuestion() {
    setState(() {
      _questions.add(
        quiz_model.Question(
          id: Random().nextInt(10000).toString(),
          questionText: 'New Question',
          type: quiz_model.QuestionType.multipleChoice,
          options: ["A. Option 1", "B. Option 2"],
          correctAnswer: 'A',
        ),
      );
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
          "Edit Checkpoint",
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
              widget.unitTitle,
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
                            Icons.layers_clear_outlined,
                            size: 64,
                            color: Colors.grey[400],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            "This quiz has no questions.",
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
  final quiz_model.Question question;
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

    if (widget.question.options != null) {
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

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20.0),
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
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: widget.primaryColor, width: 2),
                ),
                filled: true,
                fillColor: Colors.grey[50],
              ),
              maxLines: null,
            ),
            const SizedBox(height: 16),
            if (widget.question.type == quiz_model.QuestionType.multipleChoice)
              ..._buildMultipleChoiceEditors(),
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
            if (widget.question.type == quiz_model.QuestionType.multipleChoice)
              _buildCorrectAnswerEditor(),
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

  Widget _buildCorrectAnswerEditor() {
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
          value: currentAnswer,
          isExpanded: true,
          onChanged: (String? newValue) {
            if (newValue != null) {
              setState(() {
                widget.question.correctAnswer = newValue;
              });
            }
          },
          items:
              availableAnswers.map<DropdownMenuItem<String>>((String value) {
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
  }
}
