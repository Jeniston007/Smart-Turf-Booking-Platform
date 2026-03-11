import 'package:turf/screens/admin/templates/user_template.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ProfileController extends GetxController {
  final Rx<UUser?> userModel = Rx<UUser?>(null);

  @override
  void onInit() {
    super.onInit();
    _fetchUserData();
  }

  void _fetchUserData() async {
    try {
      User? user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        print("🔄 Fetching user data for UID: ${user.uid}");

        // Try multiple ways to find the user document
        var querySnapshot = await FirebaseFirestore.instance
            .collection('Users')
            .where('uid', isEqualTo: user.uid)
            .limit(1)
            .get();

        if (querySnapshot.docs.isEmpty) {
          print("🔄 User not found with 'uid' field, trying 'user_id'...");
          querySnapshot = await FirebaseFirestore.instance
              .collection('Users')
              .where('user_id', isEqualTo: user.uid)
              .limit(1)
              .get();
        }

        if (querySnapshot.docs.isEmpty && user.phoneNumber != null) {
          print(
              "🔄 User not found with 'user_id' field, trying phone number...");
          // Clean phone number format
          String cleanPhone =
              user.phoneNumber!.replaceAll(RegExp(r'[+\s]'), '');
          if (cleanPhone.startsWith('91') && cleanPhone.length > 10) {
            cleanPhone = cleanPhone.substring(2);
          }

          querySnapshot = await FirebaseFirestore.instance
              .collection('Users')
              .where('contact_number', isEqualTo: cleanPhone)
              .limit(1)
              .get();
        }

        if (querySnapshot.docs.isEmpty && user.email != null) {
          print("🔄 User not found with phone, trying email...");
          querySnapshot = await FirebaseFirestore.instance
              .collection('Users')
              .where('email', isEqualTo: user.email)
              .limit(1)
              .get();
        }

        if (querySnapshot.docs.isNotEmpty) {
          var userDoc = querySnapshot.docs.first;
          print("✅ User found with document ID: ${userDoc.id}");
          userModel.value = UUser.fromFirestore(userDoc);
        } else {
          print("❌ No user document found for current user");
          // Create a fallback user object with Firebase Auth data
          userModel.value = _createFallbackUser(user);
        }
      }
    } catch (e) {
      print("❌ Error fetching user data: $e");
      // Create fallback user on error
      User? user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        userModel.value = _createFallbackUser(user);
      }
    }
  }

  // Helper method to create fallback user with all required fields
// In ProfileController, replace the _createFallbackUser method with:
  UUser _createFallbackUser(User user) {
    return UUser(
      id: user.uid,
      uid: user.uid,
      name: user.displayName ?? 'User',
      email: user.email ?? '',
      contactNumber: user.phoneNumber ?? '',
      photoUrl: user.photoURL ??
          'https://firebasestorage.googleapis.com/v0/b/turf.firebasestorage.app/o/profile_pictures%2Fprofile%20demo.jpg?alt=media&token=7ec0b187-703c-46a2-bd74-3225a04b63eb',
      supercoin: 0,
      createdAt: Timestamp.now(),
      city: '-',
      gender: '-',
      userType: 'user',
      role: 'user',
      dob: '-',
      favTurfList: [],
    );
  }

  // Method to refresh user data
  void refreshUserData() {
    _fetchUserData();
  }
}
