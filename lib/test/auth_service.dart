import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:quizz_app/pages/home.dart';
import 'package:quizz_app/test/login.dart';
import 'package:quizz_app/test/adminDashboard.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Sign up
  Future<void> signup({
    required String name,
    required String email,
    required String password,
    required BuildContext context,
  }) async {
    try {
      // Create user
      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final user = userCredential.user;
      if (user != null) {
        // Add user to Firestore
        await _addUserToFirestore(user.uid, name, email);

        // Get user data
        final userData = await _getUserData(user.uid);

        // Navigate to home
        _navigateToHome(context, userData);
      }
    } on FirebaseAuthException catch (e) {
      _handleAuthError(e);
    } catch (e) {
      _showErrorToast('An unexpected error occurred');
    }
  }

  // Sign in
  Future<void> signin({
    required String email,
    required String password,
    required BuildContext context,
  }) async {
    try {
      // Sign in
      final userCredential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      // Get user data
      final userData = await _getUserData(userCredential.user!.uid);

      // Navigate to home
      _navigateToHome(context, userData);
    } on FirebaseAuthException catch (e) {
      _handleAuthError(e);
    } catch (e) {
      _showErrorToast('An unexpected error occurred');
    }
  }

  // Helper Methods

  Future<void> _addUserToFirestore(String uid, String name, String email) async {
    await _firestore.collection('administrateurs').doc(uid).set({
      'nom': name,
      'email': email,
      'uid': uid,
    });
  }

  Future<Map<String, dynamic>> _getUserData(String uid) async {
    final doc = await _firestore.collection('administrateurs').doc(uid).get();
    if (!doc.exists) {
      throw Exception('User data not found');
    }
    return doc.data()!;
  }

  void _navigateToHome(BuildContext context, Map<String, dynamic> userData) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        //builder: (context) => Home(userData: userData),
        builder: (context) => AdminDashboard(
          adminId: userData['uid'], // Use a test admin ID
        ),
      ),
    );
  }

  void _handleAuthError(FirebaseAuthException e) {
    String message;
    switch (e.code) {
      case 'weak-password':
        message = 'The password provided is too weak.';
        break;
      case 'email-already-in-use':
        message = 'An account already exists with that email.';
        break;
      case 'user-not-found':
        message = 'No user found for that email.';
        break;
      case 'wrong-password':
        message = 'Wrong password provided for that user.';
        break;
      case 'invalid-email':
        message = 'The email address is invalid.';
        break;
      case 'user-disabled':
        message = 'This account has been disabled.';
        break;
      default:
        message = 'An error occurred. Please try again.';
    }
    _showErrorToast(message);
  }

  void _showErrorToast(String message) {
    Fluttertoast.showToast(
      msg: message,
      toastLength: Toast.LENGTH_LONG,
      gravity: ToastGravity.BOTTOM,
      backgroundColor: Colors.red[700],
      textColor: Colors.white,
      fontSize: 16.0,
    );
  }

  // Sign out
  Future<void> signout({
    required BuildContext context,
  }) async {
    try {
      await _auth.signOut();
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => Login()),
      );
    } catch (e) {
      _showErrorToast('Error signing out');
    }
  }
}