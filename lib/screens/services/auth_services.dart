import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthServices {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();

  Future<bool> isUserAlreadyExists(String uid) async {
    try {
      final DocumentSnapshot userDoc =
          await FirebaseFirestore.instance.collection("Users").doc(uid).get();

      return userDoc.exists;
    } catch (e) {
      debugPrint("Error checking user existence: $e");
      return false;
    }
  }

  Future<void> signInwithGoogle(BuildContext context) async {
    try {
      // Sign out first to ensure clean state
      await _googleSignIn.signOut();
      await _auth.signOut();

      final GoogleSignInAccount? gUser = await _googleSignIn.signIn();

      if (gUser == null) {
        debugPrint("User canceled Google Sign-In");
        return;
      }

      debugPrint("User selected an account: ${gUser.email}");

      final GoogleSignInAuthentication gAuth = await gUser.authentication;
      final AuthCredential credential = GoogleAuthProvider.credential(
        accessToken: gAuth.accessToken,
        idToken: gAuth.idToken,
      );

      UserCredential userCredential =
          await _auth.signInWithCredential(credential);
      final User? user = userCredential.user;

      if (user != null) {
        debugPrint("Google Sign-In successful: ${user.email}");
        debugPrint("User UID: ${user.uid}");

        // Check if user exists in Firestore
        final bool userExists = await isUserAlreadyExists(user.uid);

        if (userExists) {
          debugPrint("User already exists in Firestore, redirecting...");
          Get.offAllNamed('/checkingAuth');
        } else {
          debugPrint("Creating new user document in Firestore...");
          await FirebaseFirestore.instance
              .collection("Users")
              .doc(user.uid)
              .set({
            'created_at': FieldValue.serverTimestamp(),
            'email': user.email,
            'uid': user.uid,
            'dob': '',
            'contact_number': '',
            'gender': '',
            'name': user.displayName ?? '',
            'profile_pic_Url': user.photoURL ?? '',
            'supercoin': 1000,
            'user_type': 'User',
            'city': '',
          });

          // Show success message
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text(
                'Google Sign-In success',
                style: TextStyle(color: Colors.white),
              ),
              backgroundColor: Colors.green,
              duration: const Duration(seconds: 2),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              margin: const EdgeInsets.all(16),
            ),
          );

          debugPrint("New user created, redirecting...");
          Get.offAllNamed('/checkingAuth');
        }
      }
    } on FirebaseAuthException catch (e) {
      debugPrint("Firebase Auth Error: ${e.message}");

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            "Authentication failed: ${e.message}",
            style: const TextStyle(color: Colors.white),
          ),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 3),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          margin: const EdgeInsets.all(16),
        ),
      );
    } catch (e) {
      debugPrint("Google Sign-In Error: $e");

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            "Sign-in failed: ${e.toString()}",
            style: const TextStyle(color: Colors.white),
          ),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 3),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          margin: const EdgeInsets.all(16),
        ),
      );
    }
  }

  // Sign out method
  Future<void> signOut() async {
    await _googleSignIn.signOut();
    await _auth.signOut();
  }
}
