import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flame/game.dart';
import 'package:flame/components.dart';
import 'package:flame/flame.dart';
import 'package:gemini_demo/student_side/profile.dart';
import '../services/animal_sprites.dart';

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
      size: Vector2.all(45),
      anchor: Anchor.center,
    );
    spriteComponent.position = size / 2;
    add(spriteComponent);
  }
}

class MemberAvatar extends StatelessWidget {
  final String animalName;
  final String hexColor;
  final bool isModerator;

  const MemberAvatar({
    super.key,
    required this.animalName,
    required this.hexColor,
    this.isModerator = false,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 55,
      height: 55,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _colorFromHex(hexColor),
              border: Border.all(
                color: isModerator ? Colors.amber.shade400 : Colors.white,
                width: isModerator ? 3 : 2,
              ),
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
          ),
          if (isModerator)
            Positioned(
              bottom: -2,
              right: -2,
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.amber[400],
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: const Icon(
                  Icons.star_rounded,
                  color: Colors.white,
                  size: 14,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class RoomMember {
  final String id;
  final String name;
  final String equippedAnimal;
  final String avatarBackgroundColor;

  RoomMember({
    required this.id,
    required this.name,
    required this.equippedAnimal,
    required this.avatarBackgroundColor,
  });
}

class RoomMembersList extends StatefulWidget {
  final String roomId;
  const RoomMembersList({super.key, required this.roomId});

  @override
  State<RoomMembersList> createState() => _RoomMembersListState();
}

class _RoomMembersListState extends State<RoomMembersList> {
  final Color _primaryGreen = Colors.green[700]!;
  final Color _lightBackground = const Color(0xFFF1F8E9);

  Stream<DocumentSnapshot> _getRoomStream() {
    return FirebaseFirestore.instance
        .collection('rooms')
        .doc(widget.roomId)
        .snapshots();
  }

  Future<List<RoomMember>> _fetchMembersData(List<String> memberIds) async {
    if (memberIds.isEmpty) return [];

    final usersSnapshot =
        await FirebaseFirestore.instance
            .collection('users')
            .where(FieldPath.documentId, whereIn: memberIds)
            .get();

    final userDocs = {for (var doc in usersSnapshot.docs) doc.id: doc.data()};

    List<RoomMember> members = [];
    for (String id in memberIds) {
      final userData = userDocs[id];
      if (userData != null) {
        members.add(
          RoomMember(
            id: id,
            name: userData['name'] ?? 'Unknown Member',
            equippedAnimal: userData['equipped_animal'] ?? 'cat',
            avatarBackgroundColor:
                userData['avatar_background_color'] ?? '#F5F5F5',
          ),
        );
      }
    }
    return members;
  }

  Future<void> _removeMember(String memberId, String memberName) async {
    bool? confirm = await showDialog<bool>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: const Text('Remove Member'),
            content: Text(
              'Are you sure you want to remove "$memberName" from this room?',
            ),
            actions: [
              TextButton(
                child: Text('Cancel', style: TextStyle(color: _primaryGreen)),
                onPressed: () => Navigator.of(ctx).pop(false),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red.shade400,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text('Remove'),
                onPressed: () => Navigator.of(ctx).pop(true),
              ),
            ],
          ),
    );

    if (confirm != true) return;

    try {
      final roomRef = FirebaseFirestore.instance
          .collection('rooms')
          .doc(widget.roomId);
      final userRef = FirebaseFirestore.instance
          .collection('users')
          .doc(memberId);

      WriteBatch batch = FirebaseFirestore.instance.batch();

      batch.update(roomRef, {
        'members.$memberId': FieldValue.delete(),
        'memberIds': FieldValue.arrayRemove([memberId]),
      });

      batch.update(userRef, {
        'joinedRoomIds': FieldValue.arrayRemove([widget.roomId]),
      });

      await batch.commit();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('"$memberName" has been removed.'),
            backgroundColor: _primaryGreen,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error removing member: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: _lightBackground,
      child: StreamBuilder<DocumentSnapshot>(
        stream: _getRoomStream(),
        builder: (context, roomSnapshot) {
          if (roomSnapshot.connectionState == ConnectionState.waiting) {
            return Center(
              child: CircularProgressIndicator(color: _primaryGreen),
            );
          }
          if (!roomSnapshot.hasData || !roomSnapshot.data!.exists) {
            return const Center(child: Text("Room not found."));
          }

          final roomData = roomSnapshot.data!.data() as Map<String, dynamic>;
          final memberIds = List<String>.from(roomData['memberIds'] ?? []);

          final moderatorId = roomData['adminId'];

          final currentUserId = FirebaseAuth.instance.currentUser?.uid;
          final isCurrentUserModerator = currentUserId == moderatorId;

          return FutureBuilder<List<RoomMember>>(
            future: _fetchMembersData(memberIds),
            builder: (context, memberSnapshot) {
              if (memberSnapshot.connectionState == ConnectionState.waiting) {
                return Center(
                  child: CircularProgressIndicator(color: _primaryGreen),
                );
              }

              final List<RoomMember> members = memberSnapshot.data ?? [];

              members.sort((a, b) {
                if (a.id == moderatorId) return -1;
                if (b.id == moderatorId) return 1;
                return a.name.toLowerCase().compareTo(b.name.toLowerCase());
              });

              return ListView.builder(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 20,
                ),
                itemCount: members.length,
                itemBuilder: (context, index) {
                  final member = members[index];
                  final bool isThisMemberTheModerator =
                      member.id == moderatorId;
                  final bool isMe = member.id == currentUserId;

                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border:
                          isThisMemberTheModerator
                              ? Border.all(
                                color: Colors.amber.withOpacity(0.5),
                                width: 1.5,
                              )
                              : null,
                      boxShadow: [
                        BoxShadow(
                          color: _primaryGreen.withOpacity(0.08),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Material(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(16),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () {
                          if (currentUserId == null) return;
                          if (isMe) {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const UserProfilePage(),
                              ),
                            );
                          } else {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder:
                                    (context) =>
                                        UserProfilePage(userId: member.id),
                              ),
                            );
                          }
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: 12,
                            horizontal: 16,
                          ),
                          child: Row(
                            children: [
                              MemberAvatar(
                                animalName: member.equippedAnimal,
                                hexColor: member.avatarBackgroundColor,
                                isModerator: isThisMemberTheModerator,
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Flexible(
                                          child: Text(
                                            member.name,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 16,
                                              color: Colors.black87,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        if (isMe)
                                          Container(
                                            margin: const EdgeInsets.only(
                                              left: 8,
                                            ),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: _primaryGreen.withOpacity(
                                                0.1,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              "You",
                                              style: TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.bold,
                                                color: _primaryGreen,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      isThisMemberTheModerator
                                          ? 'Moderator'
                                          : 'Member',
                                      style: TextStyle(
                                        fontSize: 13,
                                        color:
                                            isThisMemberTheModerator
                                                ? Colors.amber[700]
                                                : Colors.grey[500],
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (isCurrentUserModerator &&
                                  !isThisMemberTheModerator)
                                IconButton(
                                  onPressed:
                                      () =>
                                          _removeMember(member.id, member.name),
                                  style: IconButton.styleFrom(
                                    backgroundColor: Colors.red.withOpacity(
                                      0.1,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  icon: const Icon(
                                    Icons.logout_rounded,
                                    color: Colors.red,
                                    size: 20,
                                  ),
                                  tooltip: 'Kick Member',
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
          );
        },
      ),
    );
  }
}
