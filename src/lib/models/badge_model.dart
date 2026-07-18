import 'package:flutter/material.dart';

// Using an enum makes badge IDs type-safe and prevents typos.
enum BadgeType {
  welcome,
  testTaker,
  perfectScore,
  focusChampion,
  chapterComplete,
  studyStreak3,
  leaderboardChampion,
}

class Badge {
  final BadgeType id;
  final String name;
  final String description;
  final IconData icon;
  final Color color;

  const Badge({
    required this.id,
    required this.name,
    required this.description,
    required this.icon,
    required this.color,
  });

  // Helper to get the string representation of the enum
  String get idString => id.toString().split('.').last;
}

// This class holds the master list of all available badges in the app.
class BadgeRegistry {
  static final Map<BadgeType, Badge> _badges = {
    BadgeType.welcome: const Badge(
      id: BadgeType.welcome,
      name: 'Welcome Aboard!',
      description: 'You started your learning journey.',
      icon: Icons.emoji_events_outlined,
      color: Colors.blue,
    ),
    BadgeType.testTaker: const Badge(
      id: BadgeType.testTaker,
      name: 'The First Hurdle',
      description: 'You completed your first exam.',
      icon: Icons.flag_outlined,
      color: Colors.orange,
    ),
    BadgeType.perfectScore: const Badge(
      id: BadgeType.perfectScore,
      name: 'Quiz Whiz',
      description: 'You achieved a perfect score on an exam.',
      icon: Icons.star_outlined,
      color: Colors.amber,
    ),
    BadgeType.focusChampion: const Badge(
      id: BadgeType.focusChampion,
      name: 'Hour of Power',
      description: 'You completed a 1-hour focus session.',
      icon: Icons.timer_outlined,
      color: Colors.purple,
    ),
    BadgeType.chapterComplete: const Badge(
      id: BadgeType.chapterComplete,
      name: 'First Milestone',
      description: 'You mastered your first study module.',
      icon: Icons.school_outlined,
      color: Colors.cyan,
    ),
    BadgeType.studyStreak3: const Badge(
      id: BadgeType.studyStreak3,
      name: 'Daily Dedication',
      description: 'You studied for 3 consecutive days.',
      icon: Icons.local_fire_department_outlined,
      color: Colors.red,
    ),
    BadgeType.leaderboardChampion: const Badge(
      id: BadgeType.leaderboardChampion,
      name: 'Leaderboard Champion',
      description: 'You reached the #1 spot on the weekly leaderboard.',
      icon: Icons.military_tech_outlined,
      color: Colors.deepPurple,
    ),
  };

  static List<Badge> getAllBadges() => _badges.values.toList();

  static Badge? getBadge(BadgeType id) => _badges[id];
}
