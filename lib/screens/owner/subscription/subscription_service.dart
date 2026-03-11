import 'package:turf/screens/admin/templates/subscription_template.dart';
import 'package:turf/screens/auth/checking_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class OwnerSubscriptionService {
  final _firestore = FirebaseFirestore.instance;
  final currentUser = FirebaseAuth.instance.currentUser!;

  Future<List<SubscriptionTemplate>> getSubscriptionData() async {
    try {
      final QuerySnapshot snapshot =
          await _firestore.collection('Subscriptions').get();

      if (snapshot.docs.isEmpty) {
        print("Firestore collection is empty!");
        return [];
      }

      final dataList = snapshot.docs.map((doc) {
        print("Fetched Document: ${doc.data()}");
        return SubscriptionTemplate.fromFirestore(doc);
      }).toList();

      return dataList;
    } catch (e) {
      print("Error fetching data: $e");
      return [];
    }
  }

  Future<bool> validateIsSubscription({
    required String turfDocId,
    required String ownerEmail,
    required String subsName,
  }) async {
    try {
      final collectionRef = _firestore
          .collection('Turfs')
          .doc(turfDocId)
          .collection('Subscription');
      final querySnapshot = await collectionRef
          .where('owner_email', isEqualTo: ownerEmail)
          .where('subscription_name', isEqualTo: subsName)
          .get();
      var doc = querySnapshot.docs.isNotEmpty ? querySnapshot.docs.first : null;
      if (doc != null) {
        bool isActivated = doc['is_subscription_active'] ?? false;
        return isActivated;
      }
      return false;
    } catch (e) {
      print("Error validating subscription: $e");
      return false;
    }
  }

  Future<void> createOrUpdateOwnerSubscription({
    required String turfDocId,
    required String subsName,
    required String ownerEmail,
  }) async {
    try {
      final collectionRef = _firestore
          .collection("Turfs")
          .doc(turfDocId)
          .collection("Subscription");
      final querySnapshot = await collectionRef
          .where('owner_email', isEqualTo: ownerEmail)
          .where('subscription_name', isEqualTo: subsName)
          .get();

      var doc = querySnapshot.docs.isNotEmpty ? querySnapshot.docs.first : null;

      if (doc != null) {
        bool isActivated = doc['is_subscription_active'] ?? false;
        if (!isActivated) {
          await collectionRef.doc(doc.id).update({
            'is_subscription_active': true,
            'activated_at': FieldValue.serverTimestamp(),
          });
          print('Subscription is updated successfully');
        } else {
          print('Subscription is already activated. No action taken.');
        }
      } else {
        await collectionRef.doc().set({
          'subscription_name': subsName,
          'owner_email': ownerEmail,
          'is_subscription_active': true,
          'activated_at': FieldValue.serverTimestamp(),
        }).whenComplete(() {
          Get.snackbar('Success', 'You are a member now',
              backgroundColor: Colors.green.shade300,
              snackPosition: SnackPosition.BOTTOM);
          Get.offAll(const CheckingAuth());
        });
      }
    } catch (e) {
      print("Error creating subscription: $e");
    }
  }

  Future<List<SubscriptionTemplate>> fetchSubscriptionDataOverView({
    required String turfDocId,
  }) async {
    var documents = <SubscriptionTemplate>[];
    final ownerEmail = currentUser.email;
    final QuerySnapshot snapshot = await _firestore
        .collection('Turfs')
        .doc(turfDocId)
        .collection('Subscriptions')
        .where('owner_email', isEqualTo: ownerEmail)
        .where('is_subscription_active', isEqualTo: true)
        .get();
    if (snapshot.docs.isNotEmpty && ownerEmail != null) {
      documents = snapshot.docs
          .map((value) => SubscriptionTemplate.fromFirestore(value))
          .toList();
      return documents;
    }
    return documents;
  }
}
