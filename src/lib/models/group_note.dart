import 'package:cloud_firestore/cloud_firestore.dart';

class GroupNote {
  final String id;
  final String? roomId;
  final String? materialId;
  final String content;
  final String authorId;
  final String authorName;
  final Timestamp createdAt;
  final int upvotes;
  final int downvotes;
  final int score;
  int replyCount;

  final bool isTopLevel;
  final String? parentNoteId;

  final bool isRichText;

  // Add this field to easily check for admin privileges
  final String? adminId;

  GroupNote({
    required this.id,
    this.roomId,
    this.materialId,
    required this.content,
    required this.authorId,
    required this.authorName,
    required this.createdAt,
    this.upvotes = 0,
    this.downvotes = 0,
    this.score = 0,
    this.replyCount = 0,
    required this.isTopLevel,
    this.parentNoteId,
    this.isRichText = false,
    this.adminId, // Add to constructor
  });

  factory GroupNote.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    Map<String, dynamic> data = doc.data() ?? {};
    return GroupNote(
      id: doc.id,
      roomId: data['roomId'],
      materialId: data['materialId'],
      content: data['content'] ?? '',
      authorId: data['authorId'] ?? '',
      authorName: data['authorName'] ?? 'Unknown User',
      createdAt: data['createdAt'] ?? Timestamp.now(),
      upvotes: data['upvotes'] ?? 0,
      downvotes: data['downvotes'] ?? 0,
      score: data['score'] ?? 0,
      replyCount: data['replyCount'] ?? 0,
      isTopLevel: data['isTopLevel'] ?? false,
      parentNoteId: data['parentNoteId'],
      isRichText: data['isRichText'] ?? false,
      // Read the adminId from the note document
      adminId: data['adminId'],
    );
  }
}
