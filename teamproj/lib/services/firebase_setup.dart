import 'package:firebase_core/firebase_core.dart';

class FirebaseSetup {
  // Initialize Firebase
  static Future<void> initializeFirebase() async {
    await Firebase.initializeApp();
  }
}