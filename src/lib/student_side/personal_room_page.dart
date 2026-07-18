import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:gemini_demo/models/reviewer_metadata.dart';
import 'package:gemini_demo/services/firebase_storage_service.dart';
import 'package:file_picker/file_picker.dart';
import 'package:gemini_demo/student_side/widgets/add_reviewer_dialog.dart';
import 'package:path/path.dart' as p;
import 'package:syncfusion_flutter_pdf/pdf.dart';

class MyStudySpacePage extends StatefulWidget {
  const MyStudySpacePage({super.key});

  @override
  State<MyStudySpacePage> createState() => _MyStudySpacePageState();
}

class _MyStudySpacePageState extends State<MyStudySpacePage> {
  final FirebaseStorageService _firebaseStorageService =
      FirebaseStorageService();
  bool _isProcessingAction = false;
  User? _currentUser;

  final Color _primaryGreen = Colors.green[700]!;
  final Color _accentTeal = Colors.teal[600]!;
  final Color _lightBackground = const Color(0xFFF1F8E9);

  @override
  void initState() {
    super.initState();
    _currentUser = FirebaseAuth.instance.currentUser;
  }

  Stream<List<ReviewerMetadata>> _getPersonalReviewersStream() {
    if (_currentUser == null) {
      return Stream.value([]);
    }
    return FirebaseFirestore.instance
        .collection('userReviewers')
        .doc(_currentUser!.uid)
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

  Future<void> _showAddPersonalReviewerDialog() async {
    if (_currentUser == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("You must be logged in to add materials."),
          ),
        );
      }
      return;
    }

    final result = await showDialog<AddReviewerDialogResult>(
      context: context,
      barrierDismissible: !_isProcessingAction,
      builder: (BuildContext context) {
        return AddReviewerDialog(isProcessingParent: _isProcessingAction);
      },
    );

    if (result != null && mounted) {
      await _uploadAndCreatePersonalReviewer(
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

  Future<void> _uploadAndCreatePersonalReviewer(
    String title,
    PlatformFile file,
    Uint8List fileBytes,
  ) async {
    if (!mounted || _currentUser == null) return;
    setState(() {
      _isProcessingAction = true;
    });

    String fileType = _getFileTypeFromPlatformFile(file);
    String? extractedTextFromFile;

    if (fileType == 'txt') {
      extractedTextFromFile = String.fromCharCodes(fileBytes);
    } else if (fileType == 'pdf') {
      try {
        final PdfDocument document = PdfDocument(inputBytes: fileBytes);
        extractedTextFromFile = PdfTextExtractor(document).extractText();
        document.dispose();
        if (extractedTextFromFile.trim().isEmpty) extractedTextFromFile = null;
      } catch (e) {
        extractedTextFromFile = null;
      }
    }

    try {
      final String? storagePath = await _firebaseStorageService.uploadFile(
        fileBytes: fileBytes,
        fileName: file.name,
        roomId: _currentUser!.uid,
        uploaderId: _currentUser!.uid,
        contentType: _firebaseStorageService.getMimeTypeForFirebase(
          p.extension(file.name),
        ),
        isPersonal: true,
      );

      if (storagePath == null) {
        throw Exception("File upload failed.");
      }

      DocumentReference reviewerRef =
          FirebaseFirestore.instance
              .collection('userReviewers')
              .doc(_currentUser!.uid)
              .collection('reviewers')
              .doc();

      ReviewerMetadata newReviewerData = ReviewerMetadata(
        id: reviewerRef.id,
        title: title,
        originalFileName: file.name,
        storagePath: storagePath,
        fileType: fileType,
        roomId: _currentUser!.uid,
        uploaderId: _currentUser!.uid,
        createdAt: Timestamp.now(),
        extractedText: extractedTextFromFile,
      );
      await reviewerRef.set(newReviewerData.toFirestore());

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Reviewer "$title" added to your study space.'),
            backgroundColor: _primaryGreen,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error adding personal reviewer: $e'),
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

  Future<void> _confirmDelete(ReviewerMetadata reviewer) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: const Text("Confirm Deletion"),
            content: Text(
              'Are you sure you want to permanently delete "${reviewer.title}"? This action cannot be undone.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text("Cancel", style: TextStyle(color: _primaryGreen)),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text("Delete"),
              ),
            ],
          ),
    );

    if (confirmed == true) {
      _deleteEntireMaterial(reviewer);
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
          .collection('userReviewers')
          .doc(_currentUser!.uid)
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

  Future<void> _deleteEntireMaterial(ReviewerMetadata reviewer) async {
    if (_currentUser == null) return;
    setState(() => _isProcessingAction = true);

    try {
      final reviewerRef = FirebaseFirestore.instance
          .collection('userReviewers')
          .doc(_currentUser!.uid)
          .collection('reviewers')
          .doc(reviewer.id);

      final unitsSnapshot = await reviewerRef.collection('units').get();
      for (final doc in unitsSnapshot.docs) {
        await doc.reference.delete();
      }

      await reviewerRef.delete();

      if (reviewer.storagePath.isNotEmpty) {
        await _firebaseStorageService.deleteFile(reviewer.storagePath);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('"${reviewer.title}" deleted successfully.'),
            backgroundColor: _primaryGreen,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Error deleting material: $e"),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isProcessingAction = false);
      }
    }
  }

  Widget _buildHeader() {
    return Container(
      height: 120,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [_primaryGreen, _accentTeal],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(30),
          bottomRight: Radius.circular(30),
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                'My Study Space',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryCard(int count) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: _primaryGreen.withOpacity(0.15),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.orange.shade300, Colors.orange.shade600],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.folder_open_rounded,
              color: Colors.white,
              size: 28,
            ),
          ),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Total Materials",
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: Colors.grey[600],
                ),
              ),
              const SizedBox(height: 4),
              Text(
                "$count",
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[800],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFileIcon(String fileType) {
    Color iconColor;
    Color bgColor;
    IconData icon;

    if (fileType.contains('pdf')) {
      iconColor = Colors.red.shade600;
      bgColor = Colors.red.shade50;
      icon = Icons.picture_as_pdf_rounded;
    } else {
      iconColor = Colors.blue.shade600;
      bgColor = Colors.blue.shade50;
      icon = Icons.description_rounded;
    }

    return Container(
      padding: const EdgeInsets.all(10),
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
      body: Stack(
        children: [
          Column(
            children: [
              _buildHeader(),
              Expanded(
                child:
                    _currentUser == null
                        ? const Center(
                          child: Text("Please log in to see your study space."),
                        )
                        : StreamBuilder<List<ReviewerMetadata>>(
                          stream: _getPersonalReviewersStream(),
                          builder: (context, snapshot) {
                            if (snapshot.connectionState ==
                                ConnectionState.waiting) {
                              return const Center(
                                child: CircularProgressIndicator(),
                              );
                            }
                            if (snapshot.hasError) {
                              return Center(
                                child: Text("Error: ${snapshot.error}"),
                              );
                            }

                            List<ReviewerMetadata> reviewers =
                                snapshot.data ?? [];

                            if (reviewers.isEmpty) {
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
                                            color: Colors.black.withOpacity(
                                              0.05,
                                            ),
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
                                      "Your study space is empty",
                                      style: TextStyle(
                                        fontSize: 16,
                                        color: Colors.grey[600],
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      "Tap + to upload materials",
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: Colors.grey[400],
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }

                            return ListView.builder(
                              padding: const EdgeInsets.only(bottom: 80),
                              itemCount: reviewers.length + 1,
                              itemBuilder: (context, index) {
                                if (index == 0) {
                                  return _buildSummaryCard(reviewers.length);
                                }

                                final reviewer = reviewers[index - 1];

                                return Container(
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 6,
                                  ),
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
                                      onTap: () {
                                        Navigator.pushNamed(
                                          context,
                                          'personal_reviewer_display_page',
                                          arguments: {
                                            'reviewerId': reviewer.id,
                                            'userId': _currentUser!.uid,
                                            'source': 'personal',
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
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    reviewer.title,
                                                    style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      fontSize: 15,
                                                      color: Colors.black87,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 4),
                                                  Text(
                                                    reviewer.originalFileName,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                      color: Colors.grey[500],
                                                    ),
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
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                              ),
                                              onSelected: (value) {
                                                if (value == 'rename') {
                                                  _renameMaterial(reviewer);
                                                } else if (value == 'delete') {
                                                  _confirmDelete(reviewer);
                                                }
                                              },
                                              itemBuilder:
                                                  (
                                                    context,
                                                  ) => <PopupMenuEntry<String>>[
                                                    const PopupMenuItem<String>(
                                                      value: 'rename',
                                                      child: Row(
                                                        children: [
                                                          Icon(
                                                            Icons.edit_rounded,
                                                            size: 20,
                                                          ),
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
                                                            Icons
                                                                .delete_outline_rounded,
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
              ),
            ],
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
        onPressed: _isProcessingAction ? null : _showAddPersonalReviewerDialog,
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
