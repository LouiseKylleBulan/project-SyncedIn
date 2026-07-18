import 'dart:async';
import 'dart:convert';
import 'package:flame/widgets.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flame/game.dart';
import 'package:flame/components.dart';
import 'package:flame/flame.dart';
import 'package:gemini_demo/models/group_note.dart';
import 'package:gemini_demo/providers/points_provider.dart';
import 'package:gemini_demo/services/animal_sprites.dart';
import 'package:gemini_demo/student_side/note_editor_page.dart';
import 'package:gemini_demo/student_side/thread_detail_page.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

// --- Avatar Helpers ---

Color _colorFromHex(String hexColor) {
  final hexCode = hexColor.replaceAll('#', '');
  return Color(int.parse('FF$hexCode', radix: 16));
}

class StaticAnimalSpriteGame extends FlameGame {
  final String animalName;
  StaticAnimalSpriteGame(this.animalName);

  @override
  Color backgroundColor() => Colors.transparent;

  @override
  Future<void> onLoad() async {
    images.prefix = '';
    await super.onLoad();
    try {
      final spriteImage = await Flame.images.load(
        getAnimalSpritePath(animalName),
      );
      final animationData = getAnimalSpriteAnimationData(animalName);
      final spriteAnimation = SpriteAnimation.fromFrameData(
        spriteImage,
        animationData,
      );
      final staticSprite = spriteAnimation.frames.first.sprite;
      final spriteComponent = SpriteComponent(
        sprite: staticSprite,
        size: Vector2.all(40),
        anchor: Anchor.center,
      );
      spriteComponent.position = size / 2;
      add(spriteComponent);
    } catch (e) {
      // Handle loading error silently
    }
  }
}

class MemberAvatar extends StatelessWidget {
  final String animalName;
  final String hexColor;

  const MemberAvatar({
    super.key,
    required this.animalName,
    required this.hexColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 45,
      height: 45,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: _colorFromHex(hexColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipOval(
        child: GameWidget(game: StaticAnimalSpriteGame(animalName)),
      ),
    );
  }
}

// --- Main Page ---

class GroupNotesPage extends StatefulWidget {
  final String roomId;
  final String materialId;
  const GroupNotesPage({
    super.key,
    required this.roomId,
    required this.materialId,
  });

  @override
  State<GroupNotesPage> createState() => _GroupNotesPageState();
}

class _GroupNotesPageState extends State<GroupNotesPage> {
  final ScrollController _scrollController = ScrollController();
  final User? _currentUser = FirebaseAuth.instance.currentUser;
  bool _isLoading = true;
  String? _roomAdminId;
  List<GroupNote> _notes = [];
  StreamSubscription? _notesSubscription;
  final Set<String> _votingInProgress = {};
  Map<String, bool> _userVotes = {};

  // Theme Colors
  final Color _primaryGreen = Colors.green[700]!;
  final Color _lightBackground = const Color(0xFFF1F8E9);

  @override
  void initState() {
    super.initState();
    _fetchRoomAdmin();
    _fetchInitialNotes();
    _fetchUserVotes();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _notesSubscription?.cancel();
    super.dispose();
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

  Future<void> _fetchInitialNotes() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final query = FirebaseFirestore.instance
          .collectionGroup('groupNotes')
          .where('roomId', isEqualTo: widget.roomId)
          .where('materialId', isEqualTo: widget.materialId)
          .where('isTopLevel', isEqualTo: true)
          .orderBy('score', descending: true)
          .orderBy('createdAt', descending: true);

      final initialSnapshot = await query.get();
      if (mounted) {
        setState(() {
          _notes =
              initialSnapshot.docs
                  .map((doc) => GroupNote.fromFirestore(doc))
                  .toList();
          _isLoading = false;
        });
      }

      _notesSubscription?.cancel();
      _notesSubscription = query.snapshots().listen((snapshot) {
        if (mounted) {
          final newNotes =
              snapshot.docs.map((doc) => GroupNote.fromFirestore(doc)).toList();
          setState(() => _notes = newNotes);
        }
      }, onError: (error) => debugPrint("Error listening to notes: $error"));
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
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
      final Map<String, bool> votes = {
        for (var doc in voteSnapshot.docs)
          doc.reference.parent.parent!.id: doc.data()['type'] as bool,
      };
      if (mounted) setState(() => _userVotes = votes);
    } catch (e) {
      // Handle error
    }
  }

  Future<void> _openNoteEditor() async {
    final content = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder:
            (context) => const NoteEditorPage(
              pageTitle: 'Add a Note',
              placeholder: 'Share a note or ask a question...',
            ),
      ),
    );

    if (content != null && content.isNotEmpty) {
      await _postNote(content);
    }
  }

  Future<void> _postNote(String contentJson) async {
    if (_currentUser == null || _roomAdminId == null) return;
    try {
      // Note: Removed PointsProvider call to prevent awarding points for posting

      final noteRef =
          FirebaseFirestore.instance
              .collection('rooms')
              .doc(widget.roomId)
              .collection('reviewers')
              .doc(widget.materialId)
              .collection('groupNotes')
              .doc();
      // Note: Removed roomRef update to prevent awarding points for posting

      await FirebaseFirestore.instance.runTransaction((transaction) async {
        transaction.set(noteRef, {
          'roomId': widget.roomId,
          'materialId': widget.materialId,
          'noteId': noteRef.id,
          'content': contentJson,
          'isRichText': true,
          'authorId': _currentUser!.uid,
          'authorName': _currentUser!.displayName ?? 'Anonymous',
          'createdAt': FieldValue.serverTimestamp(),
          'upvotes': 0,
          'downvotes': 0,
          'score': 0,
          'replyCount': 0,
          'isTopLevel': true,
          'parentNoteId': null,
          'adminId': _roomAdminId,
        });
        // Removed: transaction.update(roomRef, ...)
      });

      // Removed: await pointsProvider.addPoints(2);
      _fetchInitialNotes();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error posting note: ${e.toString()}')),
        );
      }
    }
  }

  Future<void> _deleteNote(GroupNote note) async {
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    bool? confirm = await showDialog(
      context: context,
      builder:
          (ctx) => AlertDialog(
            title: const Text('Delete Note'),
            content: const Text(
              'Are you sure you want to permanently delete this note and all its replies?',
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

    if (confirm != true) return;

    try {
      final noteCollectionRef = FirebaseFirestore.instance
          .collection('rooms')
          .doc(widget.roomId)
          .collection('reviewers')
          .doc(widget.materialId)
          .collection('groupNotes');
      final repliesSnapshot =
          await noteCollectionRef
              .where('parentNoteId', isEqualTo: note.id)
              .get();
      WriteBatch batch = FirebaseFirestore.instance.batch();
      for (final doc in repliesSnapshot.docs) {
        batch.delete(doc.reference);
      }
      batch.delete(noteCollectionRef.doc(note.id));
      await batch.commit();
      scaffoldMessenger.showSnackBar(
        const SnackBar(content: Text('Note deleted successfully.')),
      );
    } catch (e) {
      scaffoldMessenger.showSnackBar(
        SnackBar(content: Text('Error deleting note: $e')),
      );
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
    // Removed voterRef since voters don't get points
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

  String _formatTimestamp(Timestamp timestamp) {
    return DateFormat('MMM d, yyyy • hh:mm a').format(timestamp.toDate());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _lightBackground,
      body: RefreshIndicator(
        onRefresh: _fetchInitialNotes,
        color: _primaryGreen,
        child:
            _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _notes.isEmpty
                ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.forum_outlined,
                        size: 80,
                        color: Colors.grey.shade300,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        "No discussions yet.",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        "Be the first to share a note or ask a question!",
                        style: TextStyle(color: Colors.grey),
                      ),
                    ],
                  ),
                )
                : ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16.0,
                    vertical: 16.0,
                  ),
                  itemCount: _notes.length,
                  itemBuilder:
                      (context, index) => _buildNoteCard(_notes[index]),
                ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openNoteEditor,
        label: const Text('Add Note', style: TextStyle(color: Colors.white)),
        icon: const Icon(Icons.add, color: Colors.white),
        backgroundColor: _primaryGreen,
      ),
    );
  }

  Widget _buildNoteCard(GroupNote note) {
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
      margin: const EdgeInsets.only(bottom: 12.0),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        onTap: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder:
                  (context) => ThreadDetailPage(
                    roomId: widget.roomId,
                    materialId: widget.materialId,
                    parentNote: note,
                  ),
            ),
          );
          _fetchInitialNotes();
        },
        borderRadius: BorderRadius.circular(16),
        child: Padding(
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
                                fontSize: 16,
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
                      if (canDelete)
                        IconButton(
                          icon: const Icon(
                            Icons.delete_outline,
                            color: Colors.grey,
                            size: 20,
                          ),
                          onPressed: () => _deleteNote(note),
                          tooltip: 'Delete Note',
                        ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 12),

              // Content Preview
              if (contentController != null)
                AbsorbPointer(
                  child: Container(
                    constraints: const BoxConstraints(maxHeight: 120),
                    child: QuillEditor.basic(
                      controller: contentController,
                      config: const QuillEditorConfig(
                        padding: EdgeInsets.zero,
                        autoFocus: false,
                        expands: false,
                        showCursor: false,
                      ),
                    ),
                  ),
                )
              else
                Text(
                  note.content,
                  style: const TextStyle(
                    fontSize: 15,
                    height: 1.4,
                    color: Colors.black87,
                  ),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),

              const SizedBox(height: 16),

              // Footer: Votes and Replies
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Vote Pill
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 2,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: Icon(
                            Icons.arrow_upward_rounded,
                            size: 20,
                            color:
                                userVote == true ? _primaryGreen : Colors.grey,
                          ),
                          onPressed:
                              isVoting ? null : () => _handleVote(note, true),
                          constraints: const BoxConstraints(),
                          padding: const EdgeInsets.all(8),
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
                          onPressed:
                              isVoting ? null : () => _handleVote(note, false),
                          constraints: const BoxConstraints(),
                          padding: const EdgeInsets.all(8),
                        ),
                      ],
                    ),
                  ),

                  // Reply Count
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.chat_bubble_outline_rounded,
                          color: Colors.grey[600],
                          size: 16,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          "${note.replyCount} Replies",
                          style: TextStyle(
                            color: Colors.grey[700],
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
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
    );
  }
}
