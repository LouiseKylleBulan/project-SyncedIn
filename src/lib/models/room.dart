import 'package:cloud_firestore/cloud_firestore.dart';

class Room {
  final String id;
  final String name;
  final String subject;
  final String quarter; // Or schoolYear, semester, etc.
  final String roomCode;
  final String adminId;
  final List<String> memberIds; // Store as List<String> for UIDs
  final Map<String, String> memberNames; // Optional: Map UID to display name
  final bool
  isPrivateStudy; // To differentiate group rooms from personal spaces
  final Timestamp createdAt;
  final Timestamp? updatedAt;

  Room({
    required this.id,
    required this.name,
    required this.subject,
    required this.quarter,
    required this.roomCode,
    required this.adminId,
    required this.memberIds,
    required this.memberNames,
    required this.isPrivateStudy,
    required this.createdAt,
    this.updatedAt,
  });

  factory Room.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    Map<String, dynamic> data = doc.data() ?? {};
    return Room(
      id: doc.id,
      name: data['roomName'] ?? 'Unnamed Room',
      subject: data['subject'] ?? 'No Subject',
      quarter: data['quarter'] ?? 'N/A',
      roomCode: data['roomCode'] ?? '',
      adminId: data['adminId'] ?? '',
      memberIds: List<String>.from(data['memberIds'] ?? []),
      memberNames: Map<String, String>.from(data['memberNames'] ?? {}),
      isPrivateStudy: data['isPrivateStudy'] ?? false,
      createdAt: data['createdAt'] ?? Timestamp.now(),
      updatedAt: data['updatedAt'],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'roomName': name,
      'subject': subject,
      'quarter': quarter,
      'roomCode': roomCode,
      'adminId': adminId,
      'memberIds': memberIds,
      'memberNames': memberNames,
      'isPrivateStudy': isPrivateStudy,
      'createdAt': createdAt,
      'updatedAt': updatedAt ?? FieldValue.serverTimestamp(), // Set on update
    };
  }
}
