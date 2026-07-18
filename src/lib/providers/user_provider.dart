import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/user_model.dart';
import '../services/badge_service.dart';
import '../models/badge_model.dart' as app_badge;

class UserProvider with ChangeNotifier {
  UserModel? _user;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  bool _isLoading = true;
  StreamSubscription<DocumentSnapshot>? _userSubscription;

  UserModel? get user => _user;
  bool get isLoading => _isLoading;

  UserProvider(BuildContext context) {
    _auth.authStateChanges().listen((firebaseUser) {
      _onAuthStateChanged(firebaseUser, context);
    });
  }

  Future<void> _onAuthStateChanged(
    User? firebaseUser,
    BuildContext context,
  ) async {
    if (firebaseUser == null) {
      await _userSubscription?.cancel();
      _user = null;
      _isLoading = false;
      notifyListeners();
    } else {
      _listenToUser(firebaseUser, context);
    }
  }

  void _listenToUser(User firebaseUser, BuildContext context) {
    _isLoading = true;
    notifyListeners();
    _userSubscription?.cancel();
    final docRef = _firestore.collection('users').doc(firebaseUser.uid);

    _userSubscription = docRef.snapshots().listen(
      (snapshot) async {
        if (snapshot.exists) {
          _user = UserModel.fromFirestore(
            snapshot as DocumentSnapshot<Map<String, dynamic>>,
          );
        } else {
          _user = UserModel(
            uid: firebaseUser.uid,
            name: firebaseUser.displayName ?? 'New User',
            email: firebaseUser.email,
          );
          await docRef.set(_user!.toFirestore());
          await BadgeService().awardBadge(context, app_badge.BadgeType.welcome);
        }
        _isLoading = false;
        notifyListeners();
      },
      onError: (error) {
        print("Error listening to user snapshots: $error");
        _isLoading = false;
        notifyListeners();
      },
    );
  }

  @override
  void dispose() {
    _userSubscription?.cancel();
    super.dispose();
  }

  Future<bool> buyItem(String category, String itemName, int price) async {
    if (_user == null || _user!.points < price) {
      return false;
    }
    if (_getUnlockedList(category).contains(itemName)) {
      return false;
    }
    try {
      await _firestore.collection('users').doc(_user!.uid).update({
        'points': FieldValue.increment(-price),
        _getFirestoreArrayName(category): FieldValue.arrayUnion([itemName]),
      });
      return true;
    } catch (e) {
      print('Error buying item in Firestore: $e');
      return false;
    }
  }

  Future<void> equipItem(String category, String itemName) async {
    if (_user == null) return;
    try {
      await _firestore.collection('users').doc(_user!.uid).update({
        _getFirestoreFieldName(category): itemName,
      });
    } catch (e) {
      print('Error equipping item in Firestore: $e');
    }
  }

  Future<void> updateBio(String newBio) async {
    if (_user == null) return;
    try {
      await _firestore.collection('users').doc(_user!.uid).update({
        'bio': newBio,
      });
    } catch (e) {
      print('Error updating bio: $e');
    }
  }

  Future<void> updateUsername(String newName) async {
    if (_user == null) return;
    try {
      await _firestore.collection('users').doc(_user!.uid).update({
        'name': newName,
      });
    } catch (e) {
      print('Error updating username: $e');
    }
  }

  List<String> _getUnlockedList(String category) {
    switch (category) {
      case 'animal':
        return _user!.unlockedAnimals;
      case 'land':
        return _user!.unlockedLands;
      case 'sky':
        return _user!.unlockedSkies;
      default:
        return [];
    }
  }

  String _getFirestoreArrayName(String category) {
    switch (category) {
      case 'animal':
        return 'unlocked_animals';
      case 'land':
        return 'unlocked_lands';
      case 'sky':
        return 'unlocked_skies';
      default:
        throw ArgumentError('Invalid category');
    }
  }

  String _getFirestoreFieldName(String category) {
    switch (category) {
      case 'animal':
        return 'equipped_animal';
      case 'land':
        return 'equipped_land';
      case 'sky':
        return 'equipped_sky';
      case 'color':
        return 'avatar_background_color';
      default:
        throw ArgumentError('Invalid category for equipping: $category');
    }
  }
}
