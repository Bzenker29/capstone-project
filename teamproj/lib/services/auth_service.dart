import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter/material.dart';
import 'firestore_services.dart';
import 'package:teamproj/screens/home_screen.dart';

class AuthService {

  final FirebaseAuth _firebaseAuth = FirebaseAuth.instance;
   final GoogleSignIn _googleSignIn = GoogleSignIn();

  // Stream to listen for authentication state changes
  Stream<User?> get authStateChanges => _firebaseAuth.authStateChanges();

  // Check if a user is already signed in
  User? getCurrentUser() {
    return _firebaseAuth.currentUser; // Returns null if no user is logged in
  }
  // Sign up a user with email, password, and name
Future<bool> signup({
  required String email,
  required String password,
  required String name,
}) async {
  try {
    if (email.isEmpty || password.isEmpty || name.isEmpty) {
      throw FirebaseAuthException(
          code: 'empty-fields', message: 'All fields are required.');
    }

    // Use FirebaseAuth to create a user
    UserCredential userCredential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );

    // Get user UID
    String uid = userCredential.user!.uid;

    // Save user details in Firestore
    await FirebaseFirestore.instance.collection('users').doc(uid).set({
      'name': name,
      'email': email,
      'createdAt': FieldValue.serverTimestamp(),
      'totalCompletedTasks': 0,
      'totalProjectsCreated': 0,
      'totalEventsLogged': 0,
    });

    print('User signed up successfully: $email');
    return true; // Indicate successful signup
  } on FirebaseAuthException catch (e) {
    // Handle specific Firebase authentication errors
    if (e.code == 'email-already-in-use') {
      print('The email is already in use.');
    } else if (e.code == 'weak-password') {
      print('The password provided is too weak.');
    } else if (e.code == 'invalid-email') {
      print('The email provided is invalid.');
    } else if (e.code == 'empty-fields') {
      print(e.message); // Custom error for empty fields
    } else {
      print('Signup error: ${e.message}');
    }
    return false; // Indicate failed signup
  } catch (e) {
    // Handle any other errors
    print('An unexpected error occurred: $e');
    return false; // Indicate failed signup
  }
}

  String? getCurrentUserId() {
    final User? user = _firebaseAuth.currentUser;
    return user?.uid;
  }
  /// Sign in a user with email and password
Future<bool> signin({
  required String email,
  required String password,
}) async {
  try {
    // Attempt to sign in the user
    await FirebaseAuth.instance.signInWithEmailAndPassword(
      email: email,
      password: password,
    );

    print('User signed in successfully: $email');
    return true; // Login successful
  } on FirebaseAuthException catch (e) {
    // Handle specific errors
    if (e.code == 'user-not-found') {
      print('No user found for this email.');
    } else if (e.code == 'wrong-password') {
      print('Wrong password provided for this user.');
    } else {
      print('Signin error: ${e.message}');
    }
    return false; // Login failed
  } catch (e) {
    // Handle unexpected errors
    print('An unexpected error occurred: $e');
    return false; // Login failed
  }
}

  // Google Sign-In Logic
  Future<User?> signInWithGoogle(BuildContext context) async {
    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        return null;
      }

      // Get the authentication details from the Google User
      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;

      // Create a new credential
      final OAuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // Sign in to Firebase with the Google credentials
      final UserCredential userCredential = await _firebaseAuth.signInWithCredential(credential);

      // Check if the user is new or existing
      User? user = userCredential.user;

      // If the user is new, save additional details in Firestore
      if (user != null) {
        // Check if user exists in Firestore
        DocumentSnapshot userDoc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
        if (!userDoc.exists) {
          // Save the new user in Firestore
          await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
            'name': user.displayName,
            'email': user.email,
            'createdAt': FieldValue.serverTimestamp(),
            'totalCompletedTasks': 0,
            'totalProjectsCreated': 0,
            'totalEventsLogged': 0,
          });
        }
      }

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => HomeScreen()), // HomeScreen will be navigated to
      );

      print('User signed in with Google: ${user?.email}');
      return user;
    } catch (e) {
      print("Google Sign-In Error: $e");
      return null;
    }
  }


  /// Sign out the currently signed-in user
  Future<void> signout() async {
  try {
      FirestoreService().clearCache(); // Stops cached Firestore streams
      await FirebaseAuth.instance.signOut();
      await _googleSignIn.signOut();

      print("User signed out, Firestore fully reset.");
    } catch (e) {
      print("Error during signout: ${e.toString()}");
    }
  }
}
