import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/badge_service.dart';

class RankedUser {
  final String id;
  final String name;
  final int score;

  RankedUser({required this.id, required this.name, required this.score});
}

class Ranking extends StatefulWidget {
  final String? roomId;

  const Ranking({super.key, this.roomId});

  @override
  State<Ranking> createState() => _RankingState();
}

class _RankingState extends State<Ranking> {
  Stream<List<RankedUser>>? _rankingStream;
  final BadgeService _badgeService = BadgeService();

  final Color _primaryGreen = Colors.green[700]!;
  final Color _lightBackground = const Color(0xFFF1F8E9);

  @override
  void initState() {
    super.initState();
    if (widget.roomId != null && widget.roomId!.isNotEmpty) {
      final db = FirebaseFirestore.instance;
      _rankingStream = db
          .collection('rooms')
          .doc(widget.roomId)
          .snapshots()
          .asyncMap((roomSnapshot) async {
            if (!roomSnapshot.exists ||
                roomSnapshot.data()?['members'] == null) {
              return [];
            }

            final Map<String, dynamic> membersMap = Map<String, dynamic>.from(
              roomSnapshot.data()!['members'],
            );

            if (membersMap.isEmpty) {
              return [];
            }

            final List<String> memberIds = membersMap.keys.toList();

            final usersSnapshot =
                await db
                    .collection('users')
                    .where(FieldPath.documentId, whereIn: memberIds)
                    .get();

            final Map<String, String> userNames = {
              for (var doc in usersSnapshot.docs)
                doc.id: doc.data()['name'] ?? 'Unknown User',
            };

            final List<RankedUser> users =
                membersMap.entries.map((entry) {
                  final String userId = entry.key;
                  final memberData = entry.value as Map<String, dynamic>;
                  return RankedUser(
                    id: userId,
                    name: userNames[userId] ?? 'Unknown User',
                    score: memberData['score'] ?? 0,
                  );
                }).toList();

            users.sort((a, b) => b.score.compareTo(a.score));

            return users;
          });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.roomId == null || widget.roomId!.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 48, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              "Ranking unavailable",
              style: TextStyle(color: Colors.grey[600]),
            ),
          ],
        ),
      );
    }

    return Container(
      color: _lightBackground,
      child: StreamBuilder<List<RankedUser>>(
        stream: _rankingStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(
              child: CircularProgressIndicator(color: _primaryGreen),
            );
          }
          if (snapshot.hasError) {
            return Center(
              child: Text(
                "Error loading rankings",
                style: TextStyle(color: Colors.red[400]),
              ),
            );
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.emoji_events_outlined,
                    size: 64,
                    color: Colors.grey[300],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    "No rankings yet",
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey[500],
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "Be the first to score points!",
                    style: TextStyle(color: Colors.grey[400]),
                  ),
                ],
              ),
            );
          }

          final rankedUsers = snapshot.data!;

          if (rankedUsers.isNotEmpty) {
            final topUser = rankedUsers.first;
            final memberCount = rankedUsers.length;

            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) {
                _badgeService.checkAndAwardLeaderboardChampionBadge(
                  context,
                  widget.roomId!,
                  topUser.id,
                  topUser.score,
                  memberCount,
                );
              }
            });
          }

          return ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            itemCount: rankedUsers.length,
            itemBuilder: (context, index) {
              final rank = index + 1;
              final user = rankedUsers[index];
              return _buildRankingCard(rank, user);
            },
          );
        },
      ),
    );
  }

  Widget _buildRankingCard(int rank, RankedUser user) {
    Color accentColor;
    IconData? rankIcon;
    double elevation = 2;
    Color iconColor = Colors.white;

    switch (rank) {
      case 1:
        accentColor = const Color(0xFFFFD700);
        rankIcon = Icons.emoji_events_rounded;
        elevation = 6;
        break;
      case 2:
        accentColor = const Color(0xFFC0C0C0);
        rankIcon = Icons.looks_two_rounded;
        elevation = 4;
        break;
      case 3:
        accentColor = const Color(0xFFCD7F32);
        rankIcon = Icons.looks_3_rounded;
        elevation = 4;
        break;
      default:
        accentColor = Colors.grey[100]!;
        iconColor = Colors.grey[600]!;
        elevation = 1;
    }

    final bool isTop3 = rank <= 3;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: elevation * 2,
            offset: Offset(0, elevation),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Container(
          color: Colors.white,
          child: Row(
            children: [
              Container(
                width: 60,
                height: 72,
                decoration: BoxDecoration(
                  color: isTop3 ? accentColor : Colors.white,
                  border:
                      !isTop3
                          ? Border(
                            right: BorderSide(
                              color: Colors.grey[200]!,
                              width: 1,
                            ),
                          )
                          : null,
                ),
                child: Center(
                  child:
                      isTop3
                          ? Icon(rankIcon, color: Colors.white, size: 28)
                          : Text(
                            "$rank",
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey[500],
                            ),
                          ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (isTop3)
                        Text(
                          rank == 1
                              ? "Champion"
                              : (rank == 2 ? "Runner-up" : "Third Place"),
                          style: TextStyle(
                            fontSize: 12,
                            color: accentColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 6,
                ),
                margin: const EdgeInsets.only(right: 12),
                decoration: BoxDecoration(
                  color: _primaryGreen.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  "${user.score} pts",
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: _primaryGreen,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
