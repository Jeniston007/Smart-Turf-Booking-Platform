import 'package:turf/screens/admin/templates/subscription_template.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class MainSubscriptionService {
  final subsReference = FirebaseFirestore.instance.collection('Subscriptions');
  final auth = FirebaseAuth.instance;

  Stream<List<SubscriptionTemplate>> fetchSubscriptionStream() {
    return subsReference
        .orderBy('subscription_name', descending: false)
        .snapshots()
        .map((event) => event.docs
            .map((e) => SubscriptionTemplate.fromFirestore(e))
            .toList());
  }

  void showWarningDialog(
      {required BuildContext context, required VoidCallback callback}) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text(
            "Warning",
            style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
          ),
          content: const Text("Are you sure you want to proceed?"),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop(); // Close dialog
              },
              child:
                  const Text("Cancel", style: TextStyle(color: Colors.black)),
            ),
            ElevatedButton(
              onPressed: () {
                callback();
                Navigator.of(context).pop(); // Close dialog
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              child: const Text("Yes", style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  Future<void> createSubscription(
      {required String subsName,
      required num subsPrice,
      required List features}) async {
    try {
      if (subsName.isNotEmpty) {
        await subsReference.doc().set({
          'subscription_name': subsName,
          'price': subsPrice,
          'features': features,
        }).whenComplete(() {
          Get.snackbar('Success', 'Subscription created successfully',
              snackPosition: SnackPosition.BOTTOM,
              backgroundColor: Colors.green.shade300);
          Get.back();
        });
      } else {
        Get.snackbar('Error', 'Please enter subscription name',
            backgroundColor: Colors.red[300],
            snackPosition: SnackPosition.BOTTOM);
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error creating subscription: $e');
      }
    }
  }

  Future<Map<String, dynamic>?> getSubscriptionData(String subsId) async {
    try {
      DocumentSnapshot documentSnapshot = await subsReference.doc(subsId).get();
      if (documentSnapshot.exists) {
        return documentSnapshot.data() as Map<String, dynamic>;
      } else {
        return null;
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error fetching user: $e');
      }
      return null;
    }
  }

  Future<void> updateSubscription(
      {required String subsId,
      required String subsName,
      required num subsPrice,
      required List features}) async {
    try {
      await subsReference.doc(subsId).update({
        'subscription_name': subsName,
        'price': subsPrice,
        'features': features,
      });
      Get.back();
    } catch (e) {
      if (kDebugMode) {
        print('Error updating subscription: $e');
      }
    }
  }

  Future<void> deleteSubscription(String subsId) async {
    try {
      await subsReference.doc(subsId).delete();
    } catch (e) {
      Get.snackbar('Error', 'Error deleting subscription',
          backgroundColor: Colors.red[300],
          snackPosition: SnackPosition.BOTTOM);
      if (kDebugMode) {
        print('Error deleting subscription: $e');
      }
    }
  }
}
