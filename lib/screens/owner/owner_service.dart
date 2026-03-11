import 'package:turf/screens/admin/templates/turf_template.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class OwnerService {
  final ownerReference = FirebaseFirestore.instance.collection('Users');
  final auth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;

  Future<bool> hasActiveSubscription(
      String turfId, String currentUserEmail) async {
    try {
      final subscriptionCollection = FirebaseFirestore.instance
          .collection('Turfs')
          .doc(turfId)
          .collection('Subscription');

      final subscriptionDocs = await subscriptionCollection.get();

      for (var subDoc in subscriptionDocs.docs) {
        final subData = subDoc.data();

        if (subData['owner_email'] == currentUserEmail &&
            subData['is_subscription_active'] == true) {
          return true;
        }
      }

      if (kDebugMode) {
        print(
            "No active subscription found for user: $currentUserEmail in Turf: $turfId");
      }
      return false;
    } catch (e) {
      if (kDebugMode) {
        print("Error in hasActiveSubscription: $e");
      }
      return false;
    }
  }

  // Future<String?> getUserId() async {
  //   try {
  //     final currentUser = auth.currentUser?.email;
  //     if (currentUser != null) {
  //       final userQuery = await ownerReference
  //           .where('email', isEqualTo: currentUser)
  //           .limit(1)
  //           .get();

  //       if (userQuery.docs.isNotEmpty) {
  //         return userQuery.docs.first.id;
  //       }
  //     }
  //     return null;
  //   } catch (e) {
  //     print("Error in getUserId: $e");
  //     return null;
  //   }
  // }

  Future<List<TurfTemplate>> fetchOwnedTurfs() async {
    try {
      String? currentUserEmail = auth.currentUser?.email;

      if (currentUserEmail == null) {
        if (kDebugMode) {
          print("No user logged in.");
        }
        return [];
      }

      QuerySnapshot querySnapshot = await _firestore
          .collection('Turfs')
          .where('owner_ids', arrayContains: currentUserEmail)
          .get();

      return querySnapshot.docs
          .map((doc) => TurfTemplate.fromFirestore(doc))
          .toList();
    } catch (e) {
      if (kDebugMode) {
        print("Error fetching turfs: $e");
      }
      return [];
    }
  }
}
