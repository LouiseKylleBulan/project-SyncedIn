import 'package:cloud_firestore/cloud_firestore.dart';

class ReviewerMetadata {
  final String id;
  final String title;
  final String originalFileName;
  final String storagePath;
  final String fileType;
  final String roomId;
  final String uploaderId;
  final Timestamp createdAt;
  String? extractedText;
  final bool hasLearningPath;
  final Map<String, dynamic> unitCompletionStatus;
  final Timestamp? lastEditedAt;
  final String? lastEditedBy;
  final bool isMastered;
  String? generatedExam; // <-- ADD THIS LINE

  ReviewerMetadata({
    required this.id,
    required this.title,
    required this.originalFileName,
    required this.storagePath,
    required this.fileType,
    required this.roomId,
    required this.uploaderId,
    required this.createdAt,
    this.extractedText,
    this.hasLearningPath = false,
    this.unitCompletionStatus = const {},
    this.lastEditedAt,
    this.lastEditedBy,
    this.isMastered = false,
    this.generatedExam, // <-- ADD THIS LINE
  });

  factory ReviewerMetadata.fromFirestore(DocumentSnapshot doc) {
    Map data = doc.data() as Map<String, dynamic>;
    return ReviewerMetadata(
      id: doc.id,
      title: data['title'] ?? 'No Title',
      originalFileName: data['originalFileName'] ?? 'unknown_file',
      storagePath: data['storagePath'] ?? '',
      fileType: data['fileType'] ?? 'unknown',
      roomId: data['roomId'] ?? '',
      uploaderId: data['uploaderId'] ?? '',
      createdAt: data['createdAt'] ?? Timestamp.now(),
      extractedText: data['extractedText'],
      hasLearningPath: data['hasLearningPath'] ?? false,
      unitCompletionStatus: Map<String, dynamic>.from(
        data['unitCompletionStatus'] ?? {},
      ),
      lastEditedAt: data['lastEditedAt'],
      lastEditedBy: data['lastEditedBy'],
      isMastered: data['isMastered'] ?? false,
      generatedExam: data['generatedExam'], // <-- ADD THIS LINE
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'title': title,
      'originalFileName': originalFileName,
      'storagePath': storagePath,
      'fileType': fileType,
      'roomId': roomId,
      'uploaderId': uploaderId,
      'createdAt': createdAt,
      'hasLearningPath': hasLearningPath,
      'unitCompletionStatus': unitCompletionStatus,
      'isMastered': isMastered,
      if (generatedExam != null)
        'generatedExam': generatedExam, // <-- ADD THIS LINE
      if (extractedText != null) 'extractedText': extractedText,
      if (lastEditedAt != null) 'lastEditedAt': lastEditedAt,
      if (lastEditedBy != null) 'lastEditedBy': lastEditedBy,
    };
  }
}
