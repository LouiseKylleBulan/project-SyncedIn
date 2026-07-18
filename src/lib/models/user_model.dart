import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String uid;
  final String name;
  final String? email;
  final String? school;
  final String? yearLevel;
  String bio;

  int points;
  List<String> unlockedAnimals;
  List<String> unlockedLands;
  List<String> unlockedSkies;
  String equippedAnimal;
  String equippedLand;
  String equippedSky;
  String avatarBackgroundColor;
  List<String> earnedBadges;
  bool hasCompletedOnboarding;
  int currentStreak;

  UserModel({
    required this.uid,
    required this.name,
    this.email,
    this.school,
    this.yearLevel,
    this.bio = 'No bio yet!',
    this.points = 0,
    this.unlockedAnimals = const ['cat'],
    this.unlockedLands = const ['land1'],
    this.unlockedSkies = const ['sky1'],
    this.equippedAnimal = 'cat',
    this.equippedLand = 'land1',
    this.equippedSky = 'sky1',
    this.avatarBackgroundColor = '#F5F5F5',
    this.earnedBadges = const [],
    this.hasCompletedOnboarding = false,
    this.currentStreak = 0,
  });

  factory UserModel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    final firestoreAnimals = List<String>.from(data['unlocked_animals'] ?? []);
    final firestoreLands = List<String>.from(data['unlocked_lands'] ?? []);
    final firestoreSkies = List<String>.from(data['unlocked_skies'] ?? []);

    int streak = 0;
    if (data.containsKey('dailyLogin') && data['dailyLogin'] is Map) {
      streak =
          (data['dailyLogin'] as Map<String, dynamic>)['currentStreak'] ?? 0;
    }

    return UserModel(
      uid: doc.id,
      name: data['name'] ?? 'Anonymous User',
      email: data['email'],
      school: data['school'],
      yearLevel: data['yearLevel'],
      bio: data['bio'] ?? 'No bio yet!',
      points: data['points'] ?? 0,
      unlockedAnimals: {'cat', ...firestoreAnimals}.toList(),
      unlockedLands: {'land1', ...firestoreLands}.toList(),
      unlockedSkies: {'sky1', ...firestoreSkies}.toList(),
      equippedAnimal: data['equipped_animal'] ?? 'cat',
      equippedLand: data['equipped_land'] ?? 'land1',
      equippedSky: data['equipped_sky'] ?? 'sky1',
      avatarBackgroundColor: data['avatar_background_color'] ?? '#F5F5F5',
      earnedBadges: List<String>.from(data['earned_badges'] ?? []),
      hasCompletedOnboarding: data['hasCompletedOnboarding'] ?? false,
      currentStreak: streak,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'email': email,
      'school': school,
      'yearLevel': yearLevel,
      'bio': bio,
      'points': points,
      'unlocked_animals': unlockedAnimals,
      'unlocked_lands': unlockedLands,
      'unlocked_skies': unlockedSkies,
      'equipped_animal': equippedAnimal,
      'equipped_land': equippedLand,
      'equipped_sky': equippedSky,
      'avatar_background_color': avatarBackgroundColor,
      'earned_badges': earnedBadges,
      'hasCompletedOnboarding': hasCompletedOnboarding,
    };
  }
}
