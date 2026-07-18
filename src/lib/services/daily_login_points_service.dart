import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'badge_service.dart';
import '../models/badge_model.dart' as app_badge;

class DailyLoginResult {
  final bool awarded;
  final int pointsEarned;
  final int currentStreak;

  DailyLoginResult({
    required this.awarded,
    required this.pointsEarned,
    required this.currentStreak,
  });
}

class DailyLoginPointsService {
  final User user;

  DailyLoginPointsService({required this.user});

  Future<DailyLoginResult> awardPoints(BuildContext context) async {
    final userRef = FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid);
    final snapshot = await userRef.get();

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final todayString = "${today.year}-${today.month}-${today.day}";

    int currentStreak = 1;
    int pointsToAward = 0;

    if (!snapshot.exists) {
      await userRef.set({
        'dailyLogin': {'lastLoginDate': todayString, 'currentStreak': 1},
      }, SetOptions(merge: true));
      return DailyLoginResult(
        awarded: false,
        pointsEarned: 0,
        currentStreak: 1,
      );
    }

    final data = snapshot.data() as Map<String, dynamic>;
    final dailyLogin = data['dailyLogin'] as Map<String, dynamic>?;

    if (dailyLogin != null) {
      final lastLoginDateStr = dailyLogin['lastLoginDate'] as String?;
      if (lastLoginDateStr != null) {
        final lastDate = DateTime.parse(lastLoginDateStr);
        final difference = today.difference(lastDate).inDays;

        if (difference == 0) {
          // Already logged in today, do nothing.
          return DailyLoginResult(
            awarded: false,
            pointsEarned: 0,
            currentStreak: dailyLogin['currentStreak'] ?? 1,
          );
        } else if (difference == 1) {
          // Consecutive day, increase streak.
          currentStreak = (dailyLogin['currentStreak'] ?? 1) + 1;
        } else {
          // Streak is broken, reset to 1.
          currentStreak = 1;
        }
      }
    }

    // Only award points if the streak is greater than 1.
    if (currentStreak > 1) {
      // Calculate points based on the current streak day.
      if (currentStreak == 100) {
        pointsToAward = 150;
      } else if (currentStreak == 30) {
        pointsToAward = 50;
      } else if (currentStreak == 7) {
        pointsToAward = 10;
      } else {
        pointsToAward = 1;
      }

      // Award badges for milestones.
      if (currentStreak >= 3) {
        BadgeService().awardBadge(context, app_badge.BadgeType.studyStreak3);
      }

      await userRef.update({
        'points': FieldValue.increment(pointsToAward),
        'dailyLogin': {
          'lastLoginDate': todayString,
          'currentStreak': currentStreak,
        },
      });

      return DailyLoginResult(
        awarded: true,
        pointsEarned: pointsToAward,
        currentStreak: currentStreak,
      );
    } else {
      // This is day 1 of a new streak, so just update the login date.
      await userRef.update({
        'dailyLogin': {'lastLoginDate': todayString, 'currentStreak': 1},
      });
      return DailyLoginResult(
        awarded: false,
        pointsEarned: 0,
        currentStreak: 1,
      );
    }
  }
}
