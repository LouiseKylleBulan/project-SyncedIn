import 'dart:typed_data';
import 'package:firebase_storage/firebase_storage.dart';

class FirebaseStorageService {
  final FirebaseStorage _storage = FirebaseStorage.instance;

  Future<String?> uploadFile({
    required Uint8List fileBytes,
    required String fileName,
    required String uploaderId,
    String? roomId,
    String? contentType,
    bool isPersonal = false,
  }) async {
    try {
      final uniqueFileName =
          '${DateTime.now().millisecondsSinceEpoch}_${uploaderId}_$fileName';

      String filePath;
      if (isPersonal) {
        if (roomId == null) {
          print(
            "Error: For personal files, 'roomId' (acting as userId) must be provided for path construction.",
          );
          return null;
        }
        filePath = 'user_private_files/$roomId/$uniqueFileName';
      } else {
        if (roomId == null) {
          print(
            "Error: For room files, 'roomId' must be provided for path construction.",
          );
          return null;
        }
        filePath = 'rooms/$roomId/$uniqueFileName';
      }

      Reference ref = _storage.ref().child(filePath);

      UploadTask uploadTask;
      if (contentType != null) {
        uploadTask = ref.putData(
          fileBytes,
          SettableMetadata(contentType: contentType),
        );
      } else {
        uploadTask = ref.putData(fileBytes);
      }

      TaskSnapshot snapshot = await uploadTask;
      print('File uploaded to Firebase Storage. Path: $filePath');
      return filePath;
    } catch (e) {
      print('🔴 Firebase Storage Upload Error for "$fileName": $e');
      return null;
    }
  }

  Future<String?> getDownloadUrl(String filePath) async {
    try {
      String downloadURL =
          await _storage.ref().child(filePath).getDownloadURL();
      return downloadURL;
    } catch (e) {
      print(
        'Error getting download URL from Firebase Storage for path "$filePath": $e',
      );
      if (e is FirebaseException && e.code == 'object-not-found') {
        return null;
      }
      return null;
    }
  }

  Future<Uint8List?> downloadFileBytes(String filePath) async {
    try {
      final Uint8List? data = await _storage.ref().child(filePath).getData();
      return data;
    } catch (e) {
      print(
        'Error downloading file bytes from Firebase Storage for path "$filePath": $e',
      );
      return null;
    }
  }

  Future<void> deleteFile(String filePath) async {
    print('Attempting to delete from Firebase Storage path: $filePath');
    try {
      if (filePath.isEmpty) {
        print(
          '⚠️ Attempted to delete an empty file path from Firebase Storage.',
        );
        throw Exception('File path for deletion cannot be empty.');
      }
      await _storage.ref().child(filePath).delete();
      print('✅ Firebase Storage successfully deleted file at path: $filePath');
    } catch (e) {
      print('🔴 Firebase Storage Delete Error for path "$filePath": $e');
      rethrow;
    }
  }

  String getMimeTypeForFirebase(String fileExtension) {
    switch (fileExtension.toLowerCase()) {
      case '.pdf':
        return 'application/pdf';
      case '.docx':
        return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
      case '.pptx':
        return 'application/vnd.openxmlformats-officedocument.presentationml.presentation';
      case '.doc':
        return 'application/msword';
      case '.ppt':
        return 'application/vnd.ms-powerpoint';
      case '.txt':
        return 'text/plain';
      case '.jpg':
      case '.jpeg':
        return 'image/jpeg';
      case '.png':
        return 'image/png';
      default:
        return 'application/octet-stream';
    }
  }

  Future<List<Reference>> listFiles(String pathPrefix) async {
    try {
      final ListResult result =
          await _storage.ref().child(pathPrefix).listAll();
      print(
        'Files listed from Firebase Storage for prefix $pathPrefix: ${result.items.length}',
      );
      return result.items;
    } catch (e) {
      print(
        '🔴 Firebase Storage List Files Error for prefix "$pathPrefix": $e',
      );
      return [];
    }
  }
}
