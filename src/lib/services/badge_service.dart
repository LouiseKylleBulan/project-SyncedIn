import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/badge_model.dart' as app_badge;
import '../student_side/widgets/badge_unlocked_dialog.dart';

class BadgeService {
  final _db = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  Future<void> awardBadge(
    BuildContext context,
    app_badge.BadgeType badgeType, {
    String? userId,
  }) async {
    final uid = userId ?? _auth.currentUser?.uid;
    if (uid == null) return;

    final userRef = _db.collection("users").doc(uid);
    final badgeId = badgeType.toString().split('.').last;

    try {
      final doc = await userRef.get();
      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>;
        final List<String> earnedBadges = List<String>.from(
          data['earned_badges'] ?? [],
        );

        if (!earnedBadges.contains(badgeId)) {
          const int pointsToAward = 10;

          await userRef.update({
            'earned_badges': FieldValue.arrayUnion([badgeId]),
            'points': FieldValue.increment(pointsToAward),
          });

          final isCurrentUser = _auth.currentUser?.uid == uid;
          final badge = app_badge.BadgeRegistry.getBadge(badgeType);
          if (badge != null && context.mounted && isCurrentUser) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (context.mounted) {
                showDialog(
                  context: context,
                  builder:
                      (ctx) => BadgeUnlockedDialog(
                        badge: badge,
                        pointsEarned: pointsToAward,
                      ),
                );
              }
            });
          }
        }
      }
    } catch (e) {
      debugPrint("Error awarding badge: $e");
    }
  }

  Future<void> checkAndAwardLeaderboardChampionBadge(
    BuildContext context,
    String roomId,
    String topUserId,
    int topUserScore,
    int memberCount,
  ) async {
    if (memberCount < 5 || topUserScore <= 0) {
      return;
    }

    final roomRef = _db.collection("rooms").doc(roomId);

    try {
      final roomDoc = await roomRef.get();
      if (!roomDoc.exists) return;

      final data = roomDoc.data() as Map<String, dynamic>;
      final lastAwarded = data['champion_badge_last_awarded_at'] as Timestamp?;
      final createdAt = data['createdAt'] as Timestamp?;

      bool shouldAward = false;

      if (lastAwarded == null) {
        if (createdAt != null) {
          final twentyFourHoursAgo = DateTime.now().subtract(
            const Duration(hours: 24),
          );
          if (createdAt.toDate().isBefore(twentyFourHoursAgo)) {
            shouldAward = true;
          }
        }
      } else {
        final oneWeekAgo = DateTime.now().subtract(const Duration(days: 7));
        if (lastAwarded.toDate().isBefore(oneWeekAgo)) {
          shouldAward = true;
        }
      }

      if (shouldAward) {
        await awardBadge(
          context,
          app_badge.BadgeType.leaderboardChampion,
          userId: topUserId,
        );

        await roomRef.update({
          'champion_badge_last_awarded_at': FieldValue.serverTimestamp(),
        });
      }
    } catch (e) {
      debugPrint("Error checking/awarding leaderboard badge: $e");
    }
  }

  Future<void> checkAndAwardExamBadges(
    BuildContext context,
    int score,
    int totalQuestions,
  ) async {
    if (score == totalQuestions && totalQuestions > 0) {
      await awardBadge(context, app_badge.BadgeType.perfectScore);
    }

    final uid = _auth.currentUser?.uid;
    if (uid == null) return;

    final attemptsSnapshot =
        await _db
            .collection('users')
            .doc(uid)
            .collection('quizAttempts')
            .limit(2)
            .get();

    if (attemptsSnapshot.docs.length == 1) {
      await awardBadge(context, app_badge.BadgeType.testTaker);
    }
  }
}
