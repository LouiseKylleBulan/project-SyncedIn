import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:gemini_demo/models/group_note.dart';
import 'package:gemini_demo/providers/points_provider.dart';
import 'package:gemini_demo/student_side/group_notes_page.dart';
import 'package:gemini_demo/student_side/note_editor_page.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class ThreadDetailPage extends StatefulWidget {
  final String roomId;
  final String materialId;
  final GroupNote parentNote;

  const ThreadDetailPage({
    super.key,
    required this.roomId,
    required this.materialId,
    required this.parentNote,
  });

  @override
  State<ThreadDetailPage> createState() => _ThreadDetailPageState();
}

class _ThreadDetailPageState extends State<ThreadDetailPage> {
  final User? _currentUser = FirebaseAuth.instance.currentUser;
  final Set<String> _votingInProgress = {};
  Map<String, bool> _userVotes = {};
  String? _roomAdminId;

  // Colors
  final Color _primaryGreen = Colors.green[700]!;
  final Color _lightBackground = const Color(0xFFF1F8E9);

  @override
  void initState() {
    super.initState();
    _fetchRoomAdmin();
    _fetchUserVotes();
  }

  Future<void> _fetchRoomAdmin() async {
    try {
      final roomDoc =
          await FirebaseFirestore.instance
              .collection('rooms')
              .doc(widget.roomId)
              .get();
      if (roomDoc.exists && mounted) {
        setState(() {
          _roomAdminId = roomDoc.data()?['adminId'];
        });
      }
    } catch (e) {
      // Handle error
    }
  }

  Future<void> _fetchUserVotes() async {
    if (_currentUser == null) return;
    try {
      final voteSnapshot =
          await FirebaseFirestore.instance
              .collectionGroup('votes')
              .where('materialId', isEqualTo: widget.materialId)
              .where('userId', isEqualTo: _currentUser!.uid)
              .get();
      final Map<String, bool> votes = {};
      for (var doc in voteSnapshot.docs) {
        final parentNoteId = doc.reference.parent.parent!.id;
        votes[parentNoteId] = doc.data()['type'] as bool;
      }
      if (mounted) setState(() => _userVotes = votes);
    } catch (e) {
      // Handle error
    }
  }

  Stream<List<GroupNote>> _getRepliesStream() {
    return FirebaseFirestore.instance
        .collection('rooms')
        .doc(widget.roomId)
        .collection('reviewers')
        .doc(widget.materialId)
        .collection('groupNotes')
        .where('parentNoteId', isEqualTo: widget.parentNote.id)
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map((doc) => GroupNote.fromFirestore(doc)).toList(),
        );
  }

  Future<void> _openReplyEditor() async {
    final content = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder:
            (context) => const NoteEditorPage(
              pageTitle: 'Add a Reply',
              placeholder: 'Write a reply...',
            ),
      ),
    );

    if (content != null && content.isNotEmpty) {
      await _postReply(content);
    }
  }

  Future<void> _postReply(String contentJson) async {
    if (_currentUser == null || _roomAdminId == null) return;
    try {
      // Note: Removed PointsProvider call to prevent awarding points for posting

      final noteCollectionRef = FirebaseFirestore.instance
          .collection('rooms')
          .doc(widget.roomId)
          .collection('reviewers')
          .doc(widget.materialId)
          .collection('groupNotes');
      final newReplyRef = noteCollectionRef.doc();
      final parentNoteRef = noteCollectionRef.doc(widget.parentNote.id);
      // Note: Removed roomRef update to prevent awarding points for posting

      await FirebaseFirestore.instance.runTransaction((transaction) async {
        transaction.set(newReplyRef, {
          'roomId': widget.roomId,
          'materialId': widget.materialId,
          'noteId': newReplyRef.id,
          'content': contentJson,
          'isRichText': true,
          'authorId': _currentUser!.uid,
          'authorName': _currentUser!.displayName ?? 'Anonymous',
          'createdAt': FieldValue.serverTimestamp(),
          'upvotes': 0,
          'downvotes': 0,
          'score': 0,
          'isTopLevel': false,
          'parentNoteId': widget.parentNote.id,
          'adminId': _roomAdminId,
        });
        transaction.update(parentNoteRef, {
          'replyCount': FieldValue.increment(1),
        });
        // Removed: transaction.update(roomRef, ...)
      });

      // Removed: await pointsProvider.addPoints(2);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error posting reply: ${e.toString()}')),
        );
      }
    }
  }

  Future<void> _deleteReply(GroupNote note) async {
    bool? confirm = await showDialog(
      context: context,
      builder:
          (ctx) => AlertDialog(
            title: const Text('Delete Reply'),
            content: const Text(
              'Are you sure you want to permanently delete this reply?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                child: const Text(
                  'Delete',
                  style: TextStyle(color: Colors.red),
                ),
              ),
            ],
          ),
    );
    if (!mounted || confirm != true) return;
    try {
      final noteCollectionRef = FirebaseFirestore.instance
          .collection('rooms')
          .doc(widget.roomId)
          .collection('reviewers')
          .doc(widget.materialId)
          .collection('groupNotes');
      WriteBatch batch = FirebaseFirestore.instance.batch();
      batch.delete(noteCollectionRef.doc(note.id));
      batch.update(noteCollectionRef.doc(note.parentNoteId), {
        'replyCount': FieldValue.increment(-1),
      });
      await batch.commit();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Reply deleted successfully.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error deleting reply: $e')));
    }
  }

  Future<void> _handleVote(GroupNote note, bool isUpvote) async {
    if (_currentUser == null || _votingInProgress.contains(note.id)) return;
    if (note.authorId == _currentUser!.uid) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("You cannot vote on your own post.")),
      );
      return;
    }

    setState(() => _votingInProgress.add(note.id));

    final db = FirebaseFirestore.instance;
    final noteRef = db
        .collection('rooms')
        .doc(widget.roomId)
        .collection('reviewers')
        .doc(widget.materialId)
        .collection('groupNotes')
        .doc(note.id);
    final voteRef = noteRef.collection('votes').doc(_currentUser!.uid);
    final authorRef = db.collection('users').doc(note.authorId);
    // Removed voterRef
    final roomRef = db.collection('rooms').doc(widget.roomId);

    try {
      await db.runTransaction((transaction) async {
        final voteSnapshot = await transaction.get(voteRef);
        final authorDoc = await transaction.get(authorRef);

        final bool? previousVote =
            voteSnapshot.exists ? voteSnapshot.data()!['type'] as bool : null;
        int scoreChange = 0,
            upvoteChange = 0,
            downvoteChange = 0,
            authorPointsChange = 0;

        if (previousVote == null) {
          // New Vote
          if (isUpvote) {
            scoreChange = 1;
            upvoteChange = 1;
            authorPointsChange = 1; // +1 for upvote
          } else {
            scoreChange = -1;
            downvoteChange = 1;
            authorPointsChange = -1; // -1 for downvote
          }
          transaction.set(voteRef, {
            'userId': _currentUser!.uid,
            'type': isUpvote,
            'materialId': widget.materialId,
          });
        } else if (previousVote == isUpvote) {
          // Remove Vote
          if (isUpvote) {
            scoreChange = -1;
            upvoteChange = -1;
            authorPointsChange = -1; // Remove +1
          } else {
            scoreChange = 1;
            downvoteChange = -1;
            authorPointsChange = 1; // Remove -1
          }
          transaction.delete(voteRef);
        } else {
          // Switch Vote
          if (isUpvote) {
            // Down -> Up
            scoreChange = 2;
            upvoteChange = 1;
            downvoteChange = -1;
            authorPointsChange = 2; // -(-1) + 1 = +2
          } else {
            // Up -> Down
            scoreChange = -2;
            upvoteChange = -1;
            downvoteChange = 1;
            authorPointsChange = -2; // -(1) - 1 = -2
          }
          transaction.update(voteRef, {'type': isUpvote});
        }

        if (authorDoc.exists) {
          final currentPoints = (authorDoc.data()?['points'] ?? 0) as int;
          int newPoints = currentPoints + authorPointsChange;
          transaction.update(authorRef, {
            'points': newPoints < 0 ? 0 : newPoints,
          });
          transaction.update(roomRef, {
            'members.${note.authorId}.score': FieldValue.increment(
              authorPointsChange,
            ),
          });
        }

        transaction.update(noteRef, {
          'score': FieldValue.increment(scoreChange),
          'upvotes': FieldValue.increment(upvoteChange),
          'downvotes': FieldValue.increment(downvoteChange),
        });
      });

      Provider.of<PointsProvider>(context, listen: false).reloadPoints();

      setState(() {
        final bool? previousVote = _userVotes[note.id];
        if (previousVote == isUpvote) {
          _userVotes.remove(note.id);
        } else {
          _userVotes[note.id] = isUpvote;
        }
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error casting vote: $e')));
      }
    } finally {
      if (mounted) setState(() => _votingInProgress.remove(note.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _lightBackground,
      appBar: AppBar(
        title: const Text('Discussion'),
        backgroundColor: _primaryGreen,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Column(
        children: [
          _buildNoteCard(widget.parentNote, isParent: true),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              children: [
                Icon(
                  Icons.comment_outlined,
                  size: 18,
                  color: Colors.grey.shade600,
                ),
                const SizedBox(width: 8),
                Text(
                  "REPLIES",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    color: Colors.grey.shade600,
                    letterSpacing: 1.2,
                  ),
                ),
                Expanded(
                  child: Divider(indent: 12, color: Colors.grey.shade300),
                ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<List<GroupNote>>(
              stream: _getRepliesStream(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(
                    child: Text("Error loading replies: ${snapshot.error}"),
                  );
                }
                if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.forum_outlined,
                          size: 48,
                          color: Colors.grey.shade300,
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          "No replies yet.\nBe the first to join the conversation!",
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.grey, fontSize: 14),
                        ),
                      ],
                    ),
                  );
                }
                List<GroupNote> replies = snapshot.data!;
                return ListView.builder(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16.0,
                    vertical: 8.0,
                  ),
                  itemCount: replies.length,
                  itemBuilder:
                      (context, index) => _buildNoteCard(replies[index]),
                );
              },
            ),
          ),
          _buildReplyInputBar(),
        ],
      ),
    );
  }

  Widget _buildReplyInputBar() {
    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 10,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            icon: const Icon(Icons.reply, size: 20),
            label: const Text('Add a Reply'),
            onPressed: _openReplyEditor,
            style: ElevatedButton.styleFrom(
              backgroundColor: _primaryGreen,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: const StadiumBorder(),
              textStyle: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNoteCard(GroupNote note, {bool isParent = false}) {
    final bool isVoting = _votingInProgress.contains(note.id);
    final bool? userVote = _userVotes[note.id];
    final bool canDelete =
        _currentUser?.uid == note.authorId || _currentUser?.uid == _roomAdminId;

    QuillController? contentController;
    if (note.isRichText) {
      try {
        final delta = jsonDecode(note.content);
        contentController = QuillController(
          document: Document.fromJson(delta),
          selection: const TextSelection.collapsed(offset: 0),
        );
      } catch (e) {
        // Fallback
      }
    }

    return Card(
      margin: isParent ? EdgeInsets.zero : const EdgeInsets.only(bottom: 12.0),
      elevation: isParent ? 0 : 2,
      shape:
          isParent
              ? const RoundedRectangleBorder(borderRadius: BorderRadius.zero)
              : RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: isParent ? null : BorderRadius.circular(16),
          boxShadow:
              isParent
                  ? [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      offset: const Offset(0, 4),
                      blurRadius: 8,
                    ),
                  ]
                  : null,
        ),
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Dynamic Header with Profile Fix
            FutureBuilder<DocumentSnapshot>(
              future:
                  FirebaseFirestore.instance
                      .collection('users')
                      .doc(note.authorId)
                      .get(),
              builder: (context, snapshot) {
                String equippedAnimal = "cat";
                String avatarColor = "#F5F5F5";
                String currentDisplayName = note.authorName;

                if (snapshot.hasData && snapshot.data!.exists) {
                  final userData =
                      snapshot.data!.data() as Map<String, dynamic>;
                  equippedAnimal = userData['equipped_animal'] ?? "cat";
                  avatarColor =
                      userData['avatar_background_color'] ?? "#F5F5F5";
                  currentDisplayName = userData['name'] ?? note.authorName;
                }

                return Row(
                  children: [
                    MemberAvatar(
                      animalName: equippedAnimal,
                      hexColor: avatarColor,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            currentDisplayName,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                          Text(
                            _formatTimestamp(note.createdAt),
                            style: TextStyle(
                              color: Colors.grey[500],
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (canDelete && !isParent)
                      IconButton(
                        icon: const Icon(
                          Icons.delete_outline,
                          size: 20,
                          color: Colors.grey,
                        ),
                        onPressed: () => _deleteReply(note),
                        tooltip: 'Delete Reply',
                      ),
                  ],
                );
              },
            ),
            const SizedBox(height: 12),
            if (contentController != null)
              AbsorbPointer(
                child: QuillEditor.basic(
                  controller: contentController,
                  config: const QuillEditorConfig(
                    padding: EdgeInsets.zero,
                    autoFocus: false,
                    showCursor: false,
                    expands: false,
                  ),
                ),
              )
            else
              Text(
                note.content,
                style: const TextStyle(
                  fontSize: 15,
                  height: 1.5,
                  color: Colors.black87,
                ),
              ),

            const SizedBox(height: 16),

            // Voting Bar
            Container(
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: Icon(
                      Icons.arrow_upward_rounded,
                      size: 20,
                      color: userVote == true ? _primaryGreen : Colors.grey,
                    ),
                    onPressed: isVoting ? null : () => _handleVote(note, true),
                    splashRadius: 20,
                  ),
                  Text(
                    note.score.toString(),
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color:
                          note.score > 0
                              ? _primaryGreen
                              : (note.score < 0
                                  ? Colors.red
                                  : Colors.grey.shade700),
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      Icons.arrow_downward_rounded,
                      size: 20,
                      color: userVote == false ? Colors.red : Colors.grey,
                    ),
                    onPressed: isVoting ? null : () => _handleVote(note, false),
                    splashRadius: 20,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatTimestamp(Timestamp timestamp) {
    var date = timestamp.toDate();
    return DateFormat('MMM d, h:mm a').format(date);
  }
}
