import 'package:cloud_firestore/cloud_firestore.dart';

class Unit {
  final String id;
  final String title;
  String content;
  String checkpointQuiz;
  final int order;

  Unit({
    required this.id,
    required this.title,
    required this.content,
    required this.checkpointQuiz,
    required this.order,
  });

  factory Unit.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return Unit(
      id: doc.id,
      title: data['title'] ?? 'Untitled Unit',
      content: data['content'] ?? '',
      checkpointQuiz: data['checkpointQuiz'] ?? '',
      order: data['order'] ?? 0,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'title': title,
      'content': content,
      'checkpointQuiz': checkpointQuiz,
      'order': order,
    };
  }
}
