import 'package:turf/screens/admin/templates/user_template.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class BookingComponents {
  Map<String, int> parseTime(String time) {
    final parts = time.split(' ');
    final timeParts = parts[0].split(':');
    int hour = int.parse(timeParts[0]);
    final minute = int.parse(timeParts[1]);
    final period = parts[1];

    // Convert to 24-hour format
    if (period == 'PM' && hour != 12) {
      hour += 12;
    } else if (period == 'AM' && hour == 12) {
      hour = 0;
    }

    return {'hour': hour, 'minute': minute};
  }

  String formatTime(TimeOfDay time) {
    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final period = time.period == DayPeriod.am ? 'AM' : 'PM';
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute $period';
  }

  String getCurrentDate() {
    final now = DateTime.now();
    final day = now.day.toString().padLeft(2, '0');
    final month = now.month.toString().padLeft(2, '0');
    final year = now.year.toString();
    return '$day-$month-$year';
  }

  Future<String> getUserEmail() async {
    try {
      final user = FirebaseAuth.instance.currentUser!;
      UUser? currentMe;
      final userRef = await FirebaseFirestore.instance
          .collection('Users')
          .where('uid', isEqualTo: user.uid)
          .limit(1)
          .get();
      if (userRef.docs.isNotEmpty) {
        currentMe =
            userRef.docs.map((value) => UUser.fromFirestore(value)).toList()[0];
      }
      print('Current User Email: ${currentMe!.email}');

      return currentMe.email;
    } catch (e) {
      print('Error');
    }
    return '';
  }

  Map<String, dynamic> updatedSlots = {};

  Future<void> updateSelectedSlotDates(DateTime date, String sessionKey,
      List<int> slotIndices, String turfId, String documentId) async {
    final bookingRef = FirebaseFirestore.instance
        .collection('Turfs')
        .doc(turfId)
        .collection('Slots')
        .doc(documentId);

    try {
      final docSnapshot = await bookingRef.get();
      if (!docSnapshot.exists) {
        Get.snackbar('Error', 'No slots available to update.',
            snackPosition: SnackPosition.BOTTOM);
        return;
      }
      Map<String, dynamic> slotData = docSnapshot.data()!;
      if (!slotData.containsKey(sessionKey) || slotData[sessionKey] is! List) {
        Get.snackbar('Error', 'Invalid session selection.',
            snackPosition: SnackPosition.BOTTOM);
        return;
      }
      for (int index in slotIndices) {
        if (index < (slotData[sessionKey] as List).length) {
          (slotData[sessionKey] as List)[index]['selected_date'] =
              documentId; // Using documentId as selected_date
        }
      }
      await bookingRef.update({sessionKey: slotData[sessionKey]});
    } catch (e) {
      Get.snackbar('Error', 'Failed to update slots: $e',
          snackPosition: SnackPosition.BOTTOM);
    }
  }

  Future<void> updateSelectedSlots({
    required String turfId,
    required String documentId, // This is the document ID from Slots collection
    required List<Map<String, dynamic>> selectedSlots,
  }) async {
    final userEmail = await getUserEmail();
    final slotRef = FirebaseFirestore.instance
        .collection('Turfs')
        .doc(turfId)
        .collection('Slots')
        .doc(documentId);

    final snapshot = await slotRef.get();
    if (!snapshot.exists) return;

    final data = snapshot.data() as Map<String, dynamic>;
    bool hasChanges = false;

    for (var slot in selectedSlots) {
      for (String key in data.keys) {
        if (data[key] is List) {
          List<dynamic> slots = List.from(data[key]);
          for (int i = 0; i < slots.length; i++) {
            if (slots[i]['ishold'] == true &&
                slots[i]['ishold_by'] == userEmail) {
              slots[i]['ishold'] = false;
              slots[i]['isbooked'] = true;
              slots[i]['booked_by'] = userEmail;
              slots[i]['selected_date'] =
                  documentId; // Using documentId as selected_date
              hasChanges = true;
            }
          }

          if (hasChanges) {
            data[key] = slots;
          }
        }
      }
    }

    if (hasChanges) {
      await slotRef.update(data);
    }
  }
}

class BookedHistoryReference {
  final historyReference =
      FirebaseFirestore.instance.collection('BookedHistory');

  Future<dynamic> setHistory({
    required String turfId,
    required String userId,
    required String numberOfSlots,
    required String startTime,
    required String endTime,
    required String payment,
    required String selectedDate, // This will now be the document ID
    required FieldValue createdAt,
  }) async {
    await historyReference.doc().set({
      'turf_id': turfId,
      'user_id': userId,
      'number_of_slots': numberOfSlots,
      'start_time': startTime,
      'end_time': endTime,
      'payment': payment,
      'selected_date': selectedDate, // Storing the document ID
      'created_at': createdAt,
    });
  }
}
