import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:gemini_demo/services/firebase_storage_service.dart';
import 'package:gemini_demo/models/reviewer_metadata.dart';
import 'package:gemini_demo/student_side/widgets/add_reviewer_dialog.dart';
import 'package:path/path.dart' as p;
import 'package:syncfusion_flutter_pdf/pdf.dart';

class Reviewer_admin extends StatefulWidget {
  final String roomId;
  const Reviewer_admin({super.key, required this.roomId});

  @override
  State<Reviewer_admin> createState() => _Reviewer_adminState();
}

class _Reviewer_adminState extends State<Reviewer_admin> {
  final FirebaseStorageService _firebaseStorageService =
      FirebaseStorageService();
  bool _isProcessingAction = false;
  final Color _primaryGreen = Colors.green[700]!;
  final Color _lightBackground = const Color(0xFFF1F8E9);

  Stream<List<ReviewerMetadata>> _getReviewersStream() {
    return FirebaseFirestore.instance
        .collection('rooms')
        .doc(widget.roomId)
        .collection('reviewers')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs
                  .map((doc) => ReviewerMetadata.fromFirestore(doc))
                  .toList(),
        );
  }

  Future<void> _showAddReviewerDialog() async {
    final result = await showDialog<AddReviewerDialogResult>(
      context: context,
      barrierDismissible: !_isProcessingAction,
      builder: (BuildContext context) {
        return AddReviewerDialog(isProcessingParent: _isProcessingAction);
      },
    );

    if (result != null && mounted) {
      await _uploadAndCreateReviewer(
        result.title,
        result.file,
        result.fileBytes,
      );
    }
  }

  String _getFileTypeFromPlatformFile(PlatformFile file) {
    String extension =
        file.extension?.toLowerCase() ??
        p.extension(file.name).replaceAll('.', '').toLowerCase();
    return extension;
  }

  Future<void> _uploadAndCreateReviewer(
    String title,
    PlatformFile file,
    Uint8List fileBytes,
  ) async {
    if (!mounted) return;
    setState(() {
      _isProcessingAction = true;
    });
    final User? currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("User not authenticated.")),
        );
      }
      if (mounted) {
        setState(() {
          _isProcessingAction = false;
        });
      }
      return;
    }

    String fileType = _getFileTypeFromPlatformFile(file);
    String? extractedTextFromFile;

    if (fileType == 'txt') {
      extractedTextFromFile = String.fromCharCodes(fileBytes);
    } else if (fileType == 'pdf') {
      try {
        final PdfDocument document = PdfDocument(inputBytes: fileBytes);
        extractedTextFromFile = PdfTextExtractor(document).extractText();
        document.dispose();
        if (extractedTextFromFile.trim().isEmpty) {
          extractedTextFromFile = null;
        }
      } catch (e) {
        extractedTextFromFile = null;
      }
    }

    try {
      final String? storagePath = await _firebaseStorageService.uploadFile(
        fileBytes: fileBytes,
        fileName: file.name,
        roomId: widget.roomId,
        uploaderId: currentUser.uid,
        contentType: _firebaseStorageService.getMimeTypeForFirebase(
          p.extension(file.name),
        ),
      );

      if (storagePath == null) {
        throw Exception("File upload to Firebase Storage failed.");
      }

      DocumentReference reviewerRef =
          FirebaseFirestore.instance
              .collection('rooms')
              .doc(widget.roomId)
              .collection('reviewers')
              .doc();

      ReviewerMetadata newReviewerData = ReviewerMetadata(
        id: reviewerRef.id,
        title: title,
        originalFileName: file.name,
        storagePath: storagePath,
        fileType: fileType,
        roomId: widget.roomId,
        uploaderId: currentUser.uid,
        createdAt: Timestamp.now(),
        extractedText: extractedTextFromFile,
      );
      await reviewerRef.set(newReviewerData.toFirestore());

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Reviewer "$title" added successfully.'),
            backgroundColor: _primaryGreen,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error adding reviewer: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isProcessingAction = false;
        });
      }
    }
  }

  Future<void> _confirmDeleteReviewer(ReviewerMetadata reviewer) async {
    bool? confirm = await showDialog<bool>(
      context: context,
      barrierDismissible: _isProcessingAction,
      builder: (BuildContext ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text('Confirm Deletion'),
          content: Text(
            'Are you sure you want to delete "${reviewer.title}"? This will also delete the associated file and any generated AI content.',
          ),
          actions: <Widget>[
            TextButton(
              onPressed:
                  _isProcessingAction
                      ? null
                      : () => Navigator.of(ctx).pop(false),
              child: Text('Cancel', style: TextStyle(color: _primaryGreen)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed:
                  _isProcessingAction
                      ? null
                      : () => Navigator.of(ctx).pop(true),
              child:
                  _isProcessingAction
                      ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                      : const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirm == true) {
      if (!mounted) return;
      setState(() {
        _isProcessingAction = true;
      });
      try {
        if (reviewer.storagePath.isNotEmpty) {
          await _firebaseStorageService.deleteFile(reviewer.storagePath);
        }

        await FirebaseFirestore.instance
            .collection('rooms')
            .doc(widget.roomId)
            .collection('reviewers')
            .doc(reviewer.id)
            .delete();

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Reviewer "${reviewer.title}" deleted.'),
              backgroundColor: _primaryGreen,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error deleting reviewer: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      } finally {
        if (mounted) {
          setState(() {
            _isProcessingAction = false;
          });
        }
      }
    }
  }

  Future<void> _renameMaterial(ReviewerMetadata reviewer) async {
    final renameController = TextEditingController(text: reviewer.title);
    final newName = await showDialog<String>(
      context: context,
      builder:
          (context) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: const Text('Rename Material'),
            content: TextField(
              controller: renameController,
              autofocus: true,
              decoration: InputDecoration(
                labelText: 'New Title',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: _primaryGreen, width: 2),
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text('Cancel', style: TextStyle(color: Colors.grey)),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, renameController.text),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _primaryGreen,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text('Save'),
              ),
            ],
          ),
    );

    if (newName == null ||
        newName.trim().isEmpty ||
        newName.trim() == reviewer.title) {
      return;
    }

    setState(() => _isProcessingAction = true);
    try {
      final reviewerRef = FirebaseFirestore.instance
          .collection('rooms')
          .doc(widget.roomId)
          .collection('reviewers')
          .doc(reviewer.id);

      await reviewerRef.update({'title': newName.trim()});

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Renamed to "${newName.trim()}"'),
            backgroundColor: _primaryGreen,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error renaming material: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessingAction = false);
    }
  }

  Widget _buildFileIcon(String fileType) {
    Color iconColor;
    Color bgColor;
    IconData icon;

    if (fileType.toLowerCase().contains('pdf')) {
      iconColor = Colors.red.shade600;
      bgColor = Colors.red.shade50;
      icon = Icons.picture_as_pdf_rounded;
    } else {
      iconColor = Colors.blue.shade600;
      bgColor = Colors.blue.shade50;
      icon = Icons.description_rounded;
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, color: iconColor, size: 24),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _lightBackground,
      // No app bar, handled by RoomMainPage
      body: Stack(
        children: [
          StreamBuilder<List<ReviewerMetadata>>(
            stream: _getReviewersStream(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(child: Text("Error: ${snapshot.error}"));
              }
              if (!snapshot.hasData || snapshot.data!.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.05),
                              blurRadius: 10,
                            ),
                          ],
                        ),
                        child: Icon(
                          Icons.cloud_upload_outlined,
                          size: 48,
                          color: Colors.grey[400],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        "No materials uploaded yet",
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.grey[600],
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "Tap + to add content",
                        style: TextStyle(fontSize: 14, color: Colors.grey[400]),
                      ),
                    ],
                  ),
                );
              }

              List<ReviewerMetadata> reviewers = snapshot.data!;
              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 80),
                itemCount: reviewers.length,
                itemBuilder: (context, index) {
                  final reviewer = reviewers[index];
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.grey.withOpacity(0.1),
                          blurRadius: 6,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Material(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(16),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap:
                            _isProcessingAction
                                ? null
                                : () {
                                  Navigator.pushNamed(
                                    context,
                                    'reviewer_display_page',
                                    arguments: {
                                      'reviewerId': reviewer.id,
                                      'roomId': widget.roomId,
                                      'source': 'room',
                                    },
                                  );
                                },
                        child: Padding(
                          padding: const EdgeInsets.all(12.0),
                          child: Row(
                            children: [
                              _buildFileIcon(reviewer.fileType),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      reviewer.title,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15,
                                        color: Colors.black87,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      reviewer.originalFileName,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey[500],
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              PopupMenuButton<String>(
                                icon: Icon(
                                  Icons.more_vert_rounded,
                                  color: Colors.grey[400],
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                onSelected:
                                    _isProcessingAction
                                        ? null
                                        : (value) {
                                          if (value == 'rename') {
                                            _renameMaterial(reviewer);
                                          } else if (value == 'delete') {
                                            _confirmDeleteReviewer(reviewer);
                                          }
                                        },
                                itemBuilder:
                                    (
                                      BuildContext context,
                                    ) => <PopupMenuEntry<String>>[
                                      const PopupMenuItem<String>(
                                        value: 'rename',
                                        child: Row(
                                          children: [
                                            Icon(Icons.edit_rounded, size: 20),
                                            SizedBox(width: 12),
                                            Text('Rename'),
                                          ],
                                        ),
                                      ),
                                      const PopupMenuItem<String>(
                                        value: 'delete',
                                        child: Row(
                                          children: [
                                            Icon(
                                              Icons.delete_outline_rounded,
                                              size: 20,
                                              color: Colors.red,
                                            ),
                                            SizedBox(width: 12),
                                            Text(
                                              'Delete',
                                              style: TextStyle(
                                                color: Colors.red,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
          if (_isProcessingAction)
            Container(
              color: Colors.black.withOpacity(0.4),
              child: const Center(
                child: Card(
                  child: Padding(
                    padding: EdgeInsets.all(24.0),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(),
                        SizedBox(height: 16),
                        Text(
                          "Processing...",
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _isProcessingAction ? null : _showAddReviewerDialog,
        backgroundColor: _primaryGreen,
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: const Text(
          "Add Material",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}
