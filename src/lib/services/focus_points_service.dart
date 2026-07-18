import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

class FocusPointsService {
  static int calculatePoints(Duration elapsed) {
    int totalMinutes = elapsed.inMinutes;
    int points = 0;

    for (int i = 10; i <= totalMinutes; i += 10) {
      if (i % 30 == 0) {
        points += 10;
      } else {
        points += 5;
      }
    }

    return points;
  }

  static Future<int> awardPoints(Duration elapsed) async {
    final userId = FirebaseAuth.instance.currentUser!.uid;
    final userRef = FirebaseFirestore.instance.collection('users').doc(userId);

    int sessionPoints = calculatePoints(elapsed);

    if (sessionPoints > 0) {
      await userRef.update({'points': FieldValue.increment(sessionPoints)});
    }

    return sessionPoints;
  }

  static Future<int> pointsRemaining() async {
    return 999999;
  }
}
