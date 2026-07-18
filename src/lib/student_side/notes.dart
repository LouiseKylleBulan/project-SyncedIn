import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flame/components.dart';
import 'package:flame/flame.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/animal_sprites.dart';

// --- Helper Functions & Classes from Room Members ---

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
      // Fallback if sprite fails to load
      debugPrint("Error loading sprite: $e");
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

// --- Main Notes Page ---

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
  final TextEditingController _noteController = TextEditingController();
  final User? _currentUser = FirebaseAuth.instance.currentUser;
  final ScrollController _scrollController = ScrollController();

  // Theme Colors
  final Color _primaryGreen = Colors.green[700]!;

  @override
  void dispose() {
    _noteController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _addNote() async {
    if (_noteController.text.trim().isEmpty || _currentUser == null) return;

    final String text = _noteController.text.trim();
    _noteController.clear();

    try {
      await FirebaseFirestore.instance
          .collection('rooms')
          .doc(widget.roomId)
          .collection('reviewers')
          .doc(widget.materialId)
          .collection('notes')
          .add({
            'userId': _currentUser!.uid,
            'text': text,
            'timestamp': FieldValue.serverTimestamp(),
          });

      // Scroll to bottom after adding
      Future.delayed(const Duration(milliseconds: 100), () {
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            _scrollController.position.minScrollExtent,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        }
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Error adding note: $e")));
      }
    }
  }

  Future<void> _deleteNote(String noteId) async {
    try {
      await FirebaseFirestore.instance
          .collection('rooms')
          .doc(widget.roomId)
          .collection('reviewers')
          .doc(widget.materialId)
          .collection('notes')
          .doc(noteId)
          .delete();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Error deleting note: $e")));
      }
    }
  }

  String _formatTimestamp(Timestamp? timestamp) {
    if (timestamp == null) return 'Just now';
    final DateTime date = timestamp.toDate();
    return DateFormat('MMM d, h:mm a').format(date);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F8E9), // Light Green background
      body: Column(
        children: [
          // Notes List
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream:
                  FirebaseFirestore.instance
                      .collection('rooms')
                      .doc(widget.roomId)
                      .collection('reviewers')
                      .doc(widget.materialId)
                      .collection('notes')
                      .orderBy('timestamp', descending: true)
                      .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(child: Text("Error loading notes."));
                }
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final docs = snapshot.data!.docs;

                if (docs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.forum_outlined,
                          size: 60,
                          color: Colors.grey.shade400,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          "No notes yet.",
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.grey.shade600,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          "Start the discussion below!",
                          style: TextStyle(color: Colors.grey.shade500),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  controller: _scrollController,
                  reverse: true, // Show newest at the bottom naturally
                  padding: const EdgeInsets.all(16),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final noteData = docs[index].data() as Map<String, dynamic>;
                    final noteId = docs[index].id;
                    final String userId = noteData['userId'] ?? '';
                    final String text = noteData['text'] ?? '';
                    final Timestamp? timestamp = noteData['timestamp'];
                    final bool isMe = userId == _currentUser?.uid;

                    return _buildNoteItem(
                      userId,
                      text,
                      timestamp,
                      isMe,
                      noteId,
                    );
                  },
                );
              },
            ),
          ),

          // Input Area
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  offset: const Offset(0, -2),
                  blurRadius: 10,
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _noteController,
                    minLines: 1,
                    maxLines: 4,
                    decoration: InputDecoration(
                      hintText: "Share a note...",
                      filled: true,
                      fillColor: Colors.grey.shade100,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide(
                          color: _primaryGreen.withOpacity(0.5),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  decoration: BoxDecoration(
                    color: _primaryGreen,
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.send_rounded, color: Colors.white),
                    onPressed: _addNote,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoteItem(
    String userId,
    String text,
    Timestamp? timestamp,
    bool isMe,
    String noteId,
  ) {
    // We fetch user data for every note to display the correct avatar
    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance.collection('users').doc(userId).get(),
      builder: (context, snapshot) {
        String userName = "Member";
        String equippedAnimal = "cat"; // default
        String avatarColor = "#F5F5F5"; // default

        if (snapshot.hasData && snapshot.data!.exists) {
          final userData = snapshot.data!.data() as Map<String, dynamic>;
          userName = userData['name'] ?? "Member";
          equippedAnimal = userData['equipped_animal'] ?? "cat";
          avatarColor = userData['avatar_background_color'] ?? "#F5F5F5";
        }

        return Padding(
          padding: const EdgeInsets.only(bottom: 16.0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment:
                isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
            children: [
              if (!isMe) ...[
                // AVATAR DISPLAY (Same as Room Members)
                MemberAvatar(animalName: equippedAnimal, hexColor: avatarColor),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Column(
                  crossAxisAlignment:
                      isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                  children: [
                    if (!isMe)
                      Padding(
                        padding: const EdgeInsets.only(left: 4, bottom: 4),
                        child: Text(
                          userName,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey.shade700,
                          ),
                        ),
                      ),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: isMe ? _primaryGreen : Colors.white,
                        borderRadius: BorderRadius.only(
                          topLeft: const Radius.circular(16),
                          topRight: const Radius.circular(16),
                          bottomLeft:
                              isMe
                                  ? const Radius.circular(16)
                                  : const Radius.circular(4),
                          bottomRight:
                              isMe
                                  ? const Radius.circular(4)
                                  : const Radius.circular(16),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            text,
                            style: TextStyle(
                              color: isMe ? Colors.white : Colors.black87,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _formatTimestamp(timestamp),
                                style: TextStyle(
                                  color:
                                      isMe
                                          ? Colors.white70
                                          : Colors.grey.shade500,
                                  fontSize: 10,
                                ),
                              ),
                              if (isMe) ...[
                                const SizedBox(width: 8),
                                GestureDetector(
                                  onTap: () => _deleteNote(noteId),
                                  child: Icon(
                                    Icons.delete_outline,
                                    size: 14,
                                    color: Colors.white.withOpacity(0.8),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (isMe) const SizedBox(width: 8),
            ],
          ),
        );
      },
    );
  }
}
