import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class PointsProvider with ChangeNotifier {
  int _points = 0;
  bool _isLoading = false;
  final _db = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  int get points => _points;
  bool get isLoading => _isLoading;

  PointsProvider() {
    _loadPoints();
  }

  // This initial load is still useful for displaying points throughout the app.
  Future<void> _loadPoints() async {
    _isLoading = true;
    notifyListeners();

    try {
      final uid = _auth.currentUser?.uid;
      if (uid == null) {
        _isLoading = false;
        notifyListeners();
        return;
      }

      final doc = await _db.collection("users").doc(uid).get();
      if (doc.exists && doc.data() != null) {
        _points = doc.data()!["points"] ?? 0;
      }
    } catch (e) {
      debugPrint("Error loading points: $e");
    }

    _isLoading = false;
    notifyListeners();
  }

  /// **FIXED LOGIC**: This method now uses a transaction to prevent stale data issues.
  Future<void> addPoints(int amount) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;

    final userDocRef = _db.collection("users").doc(uid);

    try {
      // A transaction atomically reads the current value and then updates it.
      // This guarantees you are always adding to the most recent point total.
      await _db.runTransaction((transaction) async {
        final snapshot = await transaction.get(userDocRef);

        int currentPoints = 0;
        if (snapshot.exists && snapshot.data() != null) {
          currentPoints = snapshot.data()!['points'] ?? 0;
        }

        final newPoints = currentPoints + amount;
        transaction.set(userDocRef, {
          'points': newPoints,
        }, SetOptions(merge: true));

        // Update the local state only after the transaction is prepared.
        _points = newPoints;
      });

      // Notify listeners after the transaction successfully completes.
      notifyListeners();
    } catch (e) {
      debugPrint("Error in addPoints transaction: $e");
      // Optionally, reload points from DB to ensure consistency after an error.
      await _loadPoints();
    }
  }

  Future<void> spendPoints(int amount) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;

    // Spending points can also benefit from a transaction to prevent overspending.
    final userDocRef = _db.collection("users").doc(uid);

    try {
      await _db.runTransaction((transaction) async {
        final snapshot = await transaction.get(userDocRef);

        if (!snapshot.exists || (snapshot.data()?['points'] ?? 0) < amount) {
          // Not enough points, or user doc doesn't exist.
          // Throwing an exception will abort the transaction.
          throw Exception("Insufficient points.");
        }

        final currentPoints = snapshot.data()!['points'];
        final newPoints = currentPoints - amount;
        transaction.update(userDocRef, {'points': newPoints});
        _points = newPoints;
      });

      notifyListeners();
    } catch (e) {
      debugPrint("Error in spendPoints transaction: $e");
      // Handle insufficient points or other errors here.
      await _loadPoints();
    }
  }

  Future<void> reloadPoints() async {
    await _loadPoints();
  }
}
