import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class PointsService with ChangeNotifier {
  int _totalPoints = 0;
  final List<PointTransaction> _history = [];

  int get totalPoints => _totalPoints;
  List<PointTransaction> get history => List.unmodifiable(_history);

  final _firestore = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  /// Loads points from Firestore when the user logs in
  Future<void> loadPoints() async {
    final user = _auth.currentUser;
    if (user == null) return;

    final doc = await _firestore.collection("users").doc(user.uid).get();
    if (doc.exists) {
      _totalPoints = doc.data()?['totalPoints'] ?? 0;

      final List historyData = doc.data()?['pointsHistory'] ?? [];
      _history
        ..clear()
        ..addAll(historyData.map((h) => PointTransaction.fromMap(h)));
    }
    notifyListeners();
  }

  Future<void> addPoints(String reason, int amount) async {
    if (amount <= 0) return;

    _totalPoints += amount;
    final transaction = PointTransaction(reason, amount, DateTime.now());
    _history.add(transaction);

    await _syncToFirestore();
    notifyListeners();
  }

  Future<void> deductPoints(String reason, int amount) async {
    if (amount <= 0) return;

    _totalPoints = (_totalPoints - amount).clamp(0, _totalPoints);
    final transaction = PointTransaction(reason, -amount, DateTime.now());
    _history.add(transaction);

    await _syncToFirestore();
    notifyListeners();
  }

  Future<void> resetPoints() async {
    _totalPoints = 0;
    _history.clear();

    await _syncToFirestore();
    notifyListeners();
  }

  Future<void> _syncToFirestore() async {
    final user = _auth.currentUser;
    if (user == null) return;

    await _firestore.collection("users").doc(user.uid).set({
      "totalPoints": _totalPoints,
      "pointsHistory": _history.map((t) => t.toMap()).toList(),
    }, SetOptions(merge: true));
  }
}

class PointTransaction {
  final String reason;
  final int amount;
  final DateTime timestamp;

  PointTransaction(this.reason, this.amount, this.timestamp);

  Map<String, dynamic> toMap() => {
    "reason": reason,
    "amount": amount,
    "timestamp": timestamp.toIso8601String(),
  };

  factory PointTransaction.fromMap(Map<String, dynamic> map) =>
      PointTransaction(
        map['reason'],
        map['amount'],
        DateTime.parse(map['timestamp']),
      );

  @override
  String toString() => "[$timestamp] $reason: ${amount > 0 ? '+' : ''}$amount";
}
