import 'package:flutter/material.dart';
import 'package:gemini_demo/models/question_model.dart';
import 'package:gemini_demo/models/quiz_customization_options.dart';
import 'package:gemini_demo/services/gemini_service.dart';

class QuizCustomizationDialog extends StatefulWidget {
  final String sourceText;

  const QuizCustomizationDialog({super.key, required this.sourceText});

  @override
  State<QuizCustomizationDialog> createState() =>
      _QuizCustomizationDialogState();
}

class _QuizCustomizationDialogState extends State<QuizCustomizationDialog> {
  Future<QuestionRange>? _rangeFuture;
  double? _numberOfItems;
  final Set<QuestionType> _selectedTypes = {QuestionType.multipleChoice};
  QuizDifficulty _selectedDifficulty = QuizDifficulty.medium;

  @override
  void initState() {
    super.initState();
    _rangeFuture = GeminiService.getSuggestedQuestionRange(
      sourceText: widget.sourceText,
    );
  }

  String _getDifficultyLabel(QuizDifficulty difficulty) {
    switch (difficulty) {
      case QuizDifficulty.easy:
        return 'Easy';
      case QuizDifficulty.medium:
        return 'Medium';
      case QuizDifficulty.hard:
        return 'Hard';
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Customize Your Quiz'),
      content: FutureBuilder<QuestionRange>(
        future: _rangeFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text("AI is analyzing your material..."),
              ],
            );
          } else if (snapshot.hasError) {
            return Text("Error: ${snapshot.error}");
          } else if (!snapshot.hasData) {
            return const Text("Could not get suggestions.");
          }

          final range = snapshot.data!;
          _numberOfItems ??= range.recommended.toDouble();

          return SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Number of Questions:',
                      style: TextStyle(fontWeight: FontWeight.w500),
                    ),
                    Text(
                      _numberOfItems!.toInt().toString(),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
                Slider(
                  value: _numberOfItems!,
                  min: range.min.toDouble(),
                  max: range.max.toDouble(),
                  divisions: (range.max - range.min).clamp(1, 100),
                  label: _numberOfItems!.toInt().toString(),
                  activeColor: Colors.green,
                  inactiveColor: Colors.green.withOpacity(0.3),
                  onChanged: (value) {
                    setState(() {
                      _numberOfItems = value;
                    });
                  },
                ),
                Center(
                  child: Text(
                    "Recommended: ${range.recommended} questions",
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
                const Divider(height: 30),
                const Text(
                  'Difficulty Level:',
                  style: TextStyle(fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade300),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<QuizDifficulty>(
                      value: _selectedDifficulty,
                      isExpanded: true,
                      items:
                          QuizDifficulty.values.map((
                            QuizDifficulty difficulty,
                          ) {
                            return DropdownMenuItem<QuizDifficulty>(
                              value: difficulty,
                              child: Text(_getDifficultyLabel(difficulty)),
                            );
                          }).toList(),
                      onChanged: (QuizDifficulty? newValue) {
                        if (newValue != null) {
                          setState(() {
                            _selectedDifficulty = newValue;
                          });
                        }
                      },
                    ),
                  ),
                ),
                const Divider(height: 30),
                const Text(
                  'Question Types:',
                  style: TextStyle(fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 8),
                CheckboxListTile(
                  title: const Text('Multiple Choice'),
                  value: _selectedTypes.contains(QuestionType.multipleChoice),
                  onChanged: (bool? value) {
                    setState(() {
                      if (value == true) {
                        _selectedTypes.add(QuestionType.multipleChoice);
                      } else {
                        if (_selectedTypes.length > 1) {
                          _selectedTypes.remove(QuestionType.multipleChoice);
                        }
                      }
                    });
                  },
                ),
                CheckboxListTile(
                  title: const Text('True / False'),
                  value: _selectedTypes.contains(QuestionType.trueFalse),
                  onChanged: (bool? value) {
                    setState(() {
                      if (value == true) {
                        _selectedTypes.add(QuestionType.trueFalse);
                      } else {
                        if (_selectedTypes.length > 1) {
                          _selectedTypes.remove(QuestionType.trueFalse);
                        }
                      }
                    });
                  },
                ),
                CheckboxListTile(
                  title: const Text('Identification'),
                  value: _selectedTypes.contains(QuestionType.fillInTheBlank),
                  onChanged: (bool? value) {
                    setState(() {
                      if (value == true) {
                        _selectedTypes.add(QuestionType.fillInTheBlank);
                      } else {
                        if (_selectedTypes.length > 1) {
                          _selectedTypes.remove(QuestionType.fillInTheBlank);
                        }
                      }
                    });
                  },
                ),
              ],
            ),
          );
        },
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            if (_numberOfItems != null) {
              final options = QuizCustomizationOptions(
                numberOfItems: _numberOfItems!,
                questionTypes: _selectedTypes,
                difficulty: _selectedDifficulty,
              );
              Navigator.of(context).pop(options);
            }
          },
          style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
          child: const Text('Generate', style: TextStyle(color: Colors.white)),
        ),
      ],
    );
  }
}
