import 'package:flutter/material.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(debugShowCheckedModeBanner: false, home: const Quiz());
  }
}

class Question {
  final String questionText;
  final String type; // "multiple_choice", "true_false", "short_answer"
  final List<String>? options;
  String? answer; // User-selected answer

  Question({
    required this.questionText,
    required this.type,
    this.options,
    this.answer,
  });
}

class Quiz extends StatefulWidget {
  const Quiz({super.key});

  @override
  _QuizState createState() => _QuizState();
}

class _QuizState extends State<Quiz> {
  final List<Question> _questions = [
    Question(
      questionText: "A?",
      type: "multiple_choice",
      options: ["3", "4", "5", "6"],
    ),
    Question(
      questionText: "B?",
      type: "true_false",
      options: ["True", "False"],
    ),
    Question(questionText: "C?", type: "short_answer"),
  ];

  void _submitQuiz() {
    // Simple validation
    bool allAnswered = _questions.every(
      (q) => q.answer != null && q.answer!.isNotEmpty,
    );
    if (allAnswered) {
      showDialog(
        context: context,
        builder: (context) {
          return AlertDialog(
            title: const Text("Quiz Submitted"),
            content: const Text("Your answers have been recorded."),
            actions: [
              TextButton(
                onPressed: () => Navigator.pushNamed(context, 'reviewer'),
                child: const Text("OK"),
              ),
            ],
          );
        },
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please answer all questions!")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.green,
        title: const Text("MATHEMATICS", style: TextStyle(color: Colors.white)),
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(15),
            color: Colors.green,
            child: const Text(
              "Module 1 Quiz",
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: _questions.length,
              itemBuilder: (context, index) {
                final question = _questions[index];
                return Card(
                  margin: const EdgeInsets.all(10),
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Q${index + 1}: ${question.questionText}",
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        if (question.type == "multiple_choice")
                          Column(
                            children:
                                question.options!.map((option) {
                                  return RadioListTile(
                                    title: Text(option),
                                    value: option,
                                    groupValue: question.answer,
                                    onChanged: (value) {
                                      setState(() {
                                        question.answer = value;
                                      });
                                    },
                                  );
                                }).toList(),
                          ),
                        if (question.type == "true_false")
                          Column(
                            children:
                                question.options!.map((option) {
                                  return RadioListTile(
                                    title: Text(option),
                                    value: option,
                                    groupValue: question.answer,
                                    onChanged: (value) {
                                      setState(() {
                                        question.answer = value;
                                      });
                                    },
                                  );
                                }).toList(),
                          ),
                        if (question.type == "short_answer")
                          TextField(
                            decoration: const InputDecoration(
                              border: OutlineInputBorder(),
                              hintText: "Your answer...",
                            ),
                            onChanged: (value) {
                              setState(() {
                                question.answer = value;
                              });
                            },
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          Row(
            children: [
              Expanded(
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  style: TextButton.styleFrom(
                    side: const BorderSide(color: Colors.green),
                    padding: const EdgeInsets.all(15),
                  ),
                  child: const Text(
                    "Exit",
                    style: TextStyle(color: Colors.black),
                  ),
                ),
              ),
              Expanded(
                child: ElevatedButton(
                  onPressed: _submitQuiz,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    padding: const EdgeInsets.all(15),
                  ),
                  child: const Text("Submit"),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
