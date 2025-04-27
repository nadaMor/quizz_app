import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:quizz_app/pages/home.dart';
import 'package:quizz_app/pages/login.dart';

class AuthService {
  // Sign up
  Future<void> signup({
    required String name,
    required String email,
    required String password,
    required BuildContext context,
  }) async {
    try {
      // Create user
      final userCredential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(email: email, password: password);

      final user = userCredential.user;
      if (user != null) {
        // Add user to Firestore with UID
        await addUser(user.uid, name, email);

        // Retrieve the user data from Firestore
        final userDoc = await FirebaseFirestore.instance
            .collection('administrateurs')
            .doc(user.uid)
            .get();

        final userData = userDoc.data() ?? {};

        await Future.delayed(const Duration(seconds: 1));
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (BuildContext context) => Home(userData: userData),
          ),
        );
      }
    } on FirebaseAuthException catch (e) {
      String message = '';
      if (e.code == 'weak-password') {
        message = 'The password provided is too weak.';
      } else if (e.code == 'email-already-in-use') {
        message = 'An account already exists with that email.';
      }
      Fluttertoast.showToast(
        msg: message,
        toastLength: Toast.LENGTH_LONG,
        gravity: ToastGravity.SNACKBAR,
        backgroundColor: Colors.black54,
        textColor: Colors.white,
        fontSize: 14.0,
      );
    }
  }

  // Add user to Firestore
  Future<void> addUser(String uid, String name, String email) async {
    await FirebaseFirestore.instance.collection('administrateurs').doc(uid).set({
      'nom': name,
      'email': email,
      'uid': uid,
    });
  }

  // Sign in
Future<void> signin({
  required String email,
  required String password,
  required BuildContext context,
}) async {
  try {
    // Sign in with email and password
    final userCredential = await FirebaseAuth.instance.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    print("Signed in: ${userCredential.user?.email}");

    // Get current user's UID
    final uid = FirebaseAuth.instance.currentUser!.uid;

    // Get user data from Firestore
    final userDoc = await FirebaseFirestore.instance
        .collection('administrateurs')
        .doc(uid)
        .get();

    if (!userDoc.exists) {
      Fluttertoast.showToast(
        msg: "No Firestore data found for this user.",
        toastLength: Toast.LENGTH_LONG,
        gravity: ToastGravity.SNACKBAR,
        backgroundColor: Colors.black54,
        textColor: Colors.white,
        fontSize: 14.0,
      );
      return;
    }

    final userData = userDoc.data()!;
    print("Nom: ${userData['nom']}");
    print("Email: ${userData['email']}");

    // Navigate to the Home page with user data
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (BuildContext context) => Home(userData: userData),
      ),
    );
  } on FirebaseAuthException catch (e) {
    String message = '';
    if (e.code == 'user-not-found') {
      message = 'No user found for that email.';
    } else if (e.code == 'wrong-password') {
      message = 'Wrong password provided for that user.';
    }
    Fluttertoast.showToast(
      msg: message,
      toastLength: Toast.LENGTH_LONG,
      gravity: ToastGravity.SNACKBAR,
      backgroundColor: Colors.black54,
      textColor: Colors.white,
      fontSize: 14.0,
    );
  }
}

  // Sign out
  Future<void> signout({
    required BuildContext context,
  }) async {
    await FirebaseAuth.instance.signOut();
    await Future.delayed(const Duration(seconds: 1));
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (BuildContext context) => Login(),
      ),
    );
  }

  
}


