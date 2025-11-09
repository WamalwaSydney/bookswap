import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';

enum AuthStatus {
  uninitialized,
  authenticated,
  unauthenticated,
}

class AuthProvider with ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  AuthStatus _status = AuthStatus.uninitialized;
  User? _firebaseUser;
  UserModel? _user;

  AuthStatus get status => _status;
  User? get firebaseUser => _firebaseUser;
  UserModel? get user => _user;

  AuthProvider() {
    _auth.authStateChanges().listen(_onAuthStateChanged);
  }

  Future<void> _onAuthStateChanged(User? firebaseUser) async {
    if (firebaseUser == null) {
      _status = AuthStatus.unauthenticated;
      _firebaseUser = null;
      _user = null;
    } else {
      _firebaseUser = firebaseUser;

      // CRITICAL FIX: Load user data before setting authenticated status
      await _loadUserData(firebaseUser.uid);

      // Only set authenticated if we have user data
      if (_user != null) {
        _status = AuthStatus.authenticated;
      } else {
        _status = AuthStatus.unauthenticated;
      }
    }
    notifyListeners();
  }

  Future<void> _loadUserData(String uid) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      if (doc.exists) {
        _user = UserModel.fromMap(doc.data()!, uid);
        debugPrint('✅ User data loaded: ${_user?.name}');
      } else {
        debugPrint('❌ User document not found for uid: $uid');
      }
    } catch (e) {
      debugPrint('❌ Error loading user data: $e');
    }
  }

  Future<String?> signUp({
    required String email,
    required String password,
    required String name,
  }) async {
    try {
      final UserCredential result = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final User? user = result.user;
      if (user != null) {
        // Send email verification
        await user.sendEmailVerification();

        // Create user document in Firestore
        final userData = UserModel(
          uid: user.uid,
          email: email,
          name: name,
          emailVerified: user.emailVerified,
          createdAt: DateTime.now(),
        );

        await _firestore.collection('users').doc(user.uid).set(userData.toMap());

        debugPrint('✅ User created in Firestore: ${user.uid}');

        // Sign out after signup to force email verification
        await _auth.signOut();

        return null;
      }
      return 'Unknown error occurred';
    } on FirebaseAuthException catch (e) {
      debugPrint('❌ Auth error: ${e.message}');
      return e.message ?? 'Authentication failed';
    } catch (e) {
      debugPrint('❌ Signup error: $e');
      return e.toString();
    }
  }

  Future<String?> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final UserCredential result = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (result.user != null && !result.user!.emailVerified) {
        await _auth.signOut();
        return 'Please verify your email before logging in. Check your inbox.';
      }

      // User data will be loaded automatically by authStateChanges listener
      return null;
    } on FirebaseAuthException catch (e) {
      debugPrint('❌ Sign in error: ${e.message}');
      return e.message ?? 'Authentication failed';
    } catch (e) {
      debugPrint('❌ Sign in error: $e');
      return e.toString();
    }
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }

  Future<void> sendPasswordResetEmail(String email) async {
    await _auth.sendPasswordResetEmail(email: email);
  }

  Future<void> resendVerificationEmail() async {
    final user = _auth.currentUser;
    if (user != null && !user.emailVerified) {
      await user.sendEmailVerification();
    }
  }

  // Manual refresh method in case data doesn't load
  Future<void> refreshUserData() async {
    if (_firebaseUser != null) {
      await _loadUserData(_firebaseUser!.uid);
      notifyListeners();
    }
  }
}