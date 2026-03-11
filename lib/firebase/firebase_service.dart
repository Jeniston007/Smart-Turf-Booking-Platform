// ignore_for_file: unused_local_variable, avoid_print

import 'package:turf/screens/admin/templates/booking_template.dart';
import 'package:turf/screens/admin/templates/coupon_template.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

class TurfDataReferance {
  final CollectionReference turfs =
      FirebaseFirestore.instance.collection('Turfs');
  final currentUser = FirebaseAuth.instance.currentUser!;

  // Add Turf
  Future<void> addTurf({
    required String name,
    required String city,
    required List<String> managerids,
    required List<String> ownerIds,
    required String turfCode,
    required String location,
    required String getDirection,
    required String contactNumber,
    required String pricePerHour,
    required List<String> facilities,
    required Map<String, String?> equipmentDetails,
    required String turfType,
    required String turfSize,
    required String description,
    required List<String> availableSports,
    required Map<String, dynamic> availability,
    required List<String> selectedImages,
    required List<String> selectedDays,
    required List<String> selectedHoliDays,
    double? latitude,
    double? longitude,
  }) async {
    // Save Turf Data to Firestore
    String customId = const Uuid().v1();

    // UPDATED LOGIC:
    // We do NOT add currentUser.email to ownerIds automatically anymore.
    // We use the first email from the provided list as the primary 'owner_email'.
    String primaryOwnerEmail = ownerIds.isNotEmpty ? ownerIds.first : '';

    await turfs.doc(customId).set({
      'turf_docId': customId,
      'owner_email':
          primaryOwnerEmail, // Set to the specific owner added in form
      'name': name,
      'city': city,
      'location': location,
      'get_direction': getDirection,
      'contact_number': contactNumber,
      'price_per_hour': pricePerHour,
      'facilities': facilities,
      'equipment_details': equipmentDetails,
      'turf_code': turfCode,
      'owner_ids': ownerIds, // Uses the list exactly as passed from the screen
      'manager_ids': managerids,
      'turf_type': turfType,
      'turf_size': turfSize,
      'turf_working_days': selectedDays,
      'turf_holidays': selectedHoliDays,
      'turf_description': description,
      'turf_available_sports': availableSports,
      'turf_availability': availability,
      'images': selectedImages,
      'created_at': FieldValue.serverTimestamp(),
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
    });
  }

  // Update Turf - Refactored to match the updateUser style
  Future<void> updateTurf({
    required String turfId,
    required String ownerIdd,
    required String name,
    required String city,
    required List<String> managerid,
    required List<String> ownerId,
    required String turfCode,
    required String location,
    required String getDirection,
    required String contactNumber,
    required String pricePerHour,
    required List<String> facilities,
    required Map<String, String?> equipmentDetails,
    required String turfType,
    required String turfSize,
    required String description,
    required Map<String, dynamic> availability,
    required List<String> availableSports,
    required List<String> selectedDays,
    required List<String> selectedHoliDays,
  }) async {
    if (turfId.isEmpty) throw Exception('Turf ID cannot be empty');

    // Prepare updated data map
    Map<String, dynamic> updatedData = {};

    // Adding fields to updatedData if they are not null
    updatedData['name'] = name;
    updatedData['city'] = city;
    updatedData['location'] = location;
    updatedData['get_direction'] = getDirection;
    updatedData['contact_number'] = contactNumber;
    updatedData['price_per_hour'] = pricePerHour;
    updatedData['facilities'] = facilities;
    updatedData['equipment_details'] = equipmentDetails;
    updatedData['owner_ids'] = ownerId;
    updatedData['manager_ids'] = managerid;
    updatedData['turf_code'] = turfCode;
    updatedData['turf_type'] = turfType;
    updatedData['turf_size'] = turfSize;
    updatedData['turf_description'] = description;
    updatedData['turf_availability'] = availability;
    updatedData['turf_available_sports'] = availableSports;
    updatedData['turf_working_days'] = selectedDays;
    updatedData['turf_holidays'] = selectedHoliDays;

    // Also update the primary owner_email if ownerId list is not empty
    if (ownerId.isNotEmpty) {
      updatedData['owner_email'] = ownerId.first;
    }

    // Update the turf document
    await turfs.doc(turfId).update(updatedData);
  }

  Future<void> deleteTurf(String turfId) async {
    await turfs.doc(turfId).delete();
  }
}

//User API
class UserDataReferance {
  final CollectionReference users =
      FirebaseFirestore.instance.collection('Users');
  final currentUser = FirebaseAuth.instance.currentUser!;

  Future<dynamic> getCurrentUserId() async {
    try {
      final user = await FirebaseFirestore.instance
          .collection('Users')
          .where('uid', isEqualTo: currentUser.uid)
          .limit(1)
          .get();
      if (user.docs.isNotEmpty) {
        return user.docs.first.id;
      }
    } catch (e) {
      print('Error fetching user: $e');
      return null;
    }
  }

  Future<dynamic> addUser(
      {required String name,
      required String email,
      required String contactNumber,
      required String gender,
      required String userType,
      required String profilePicUrl,
      required String role,
      required String turfId,
      required String dateOfBirth,
      required String businessAddress,
      required String businessType,
      required String registrationNumber,
      // required String bankName,
      // required String accountNumber,
      // required String ifscCode,
      // required String accountHolderName,
      // required String branchName,
      required String accountType,
      required int superCoin}) async {
    await users.doc().set(
      {
        'name': name,
        'contact_number': contactNumber,
        'supercoin': 1000,
        'gender': gender,
        'email': email,
        'user_type': userType,
        'profile_pic_Url': profilePicUrl,
        'dob': dateOfBirth,
        'turfId': turfId,
        'role': role,
        'created_at': FieldValue.serverTimestamp(),
        'business_address': businessAddress,
        'business_type': businessType,
        'registration_number': registrationNumber,
        // 'bank_name': bankName,
        // 'account_number': accountNumber,
        // 'ifsc_code': ifscCode,
        // 'account_holder_name': accountHolderName,
        // 'branch_name': branchName,
      },
    );
  }

  Future<dynamic> updateUser({
    required String name,
    required String email,
    required String contactNumber,
    required String gender,
    required String userType,
    required String profilePicUrl,
    required String role,
    required String turfId,
    required String dateOfBirth,
    required String userID,
    required String businessType,
    required String businessAddress,
    required String registrationNumber,
    required String bankName,
    required String accountNumber,
    required String ifscCode,
    required String accountHolderName,
    required String branchName,
    required String accountType,
  }) {
    return users.doc(userID).update(
      {
        'name': name,
        'contact_number': contactNumber,
        'gender': gender,
        'email': email,
        'user_type': userType,
        'profile_pic_Url': profilePicUrl,
        'dob': dateOfBirth,
        'turfId': turfId,
        'role': role,
        'business_type': businessType,
        'business_address': businessAddress,
        'registration_number': registrationNumber,
        'bank_name': bankName,
        'account_number': accountNumber,
        'ifsc_code': ifscCode,
        'account_holder_name': accountHolderName,
        'branch_name': branchName,
        'account_type': accountType,
        'ifsccode': ifscCode,
        'updated_at': FieldValue.serverTimestamp(),
      },
    );
  }

  Future<dynamic> deleteUser(String documentId) {
    return users.doc(documentId).delete();
  }

  Future<Map<String, dynamic>?> getUser(String userId) async {
    try {
      DocumentSnapshot documentSnapshot = await users.doc(userId).get();
      if (documentSnapshot.exists) {
        return documentSnapshot.data() as Map<String, dynamic>;
      } else {
        return null;
      }
    } catch (e) {
      print('Error fetching user: $e');
      return null;
    }
  }
}

class TicketDataReferance {
  final CollectionReference ticketCollection =
      FirebaseFirestore.instance.collection('Tickets');
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<void> createTicket({
    required String subject,
    required String body,
    required String priority,
    required String type,
  }) async {
    final User? currentUser = _auth.currentUser;

    if (currentUser == null) {
      debugPrint("No user is logged in.");
      return;
    }

    try {
      final DateTime now = DateTime.now();
      final String ticketId = "${now.day.toString().padLeft(2, '0')}"
          "${now.month.toString().padLeft(2, '0')}"
          "${now.year}"
          "${now.hour.toString().padLeft(2, '0')}"
          "${now.minute.toString().padLeft(2, '0')}"
          "${now.second.toString().padLeft(2, '0')}";

      await ticketCollection.add({
        'ticket_id': ticketId,
        'subject': subject,
        'body': body,
        'from_email': currentUser.email,
        'reply': currentUser.email,
        'priority': priority,
        'type': type,
        'time_stamp': FieldValue.serverTimestamp(),
        'status': 'Open',
        'replayed_at': FieldValue.serverTimestamp(),
      });

      debugPrint("Ticket created successfully with ticket_id: $ticketId");
    } catch (e) {
      debugPrint("Error creating ticket: $e");
    }
  }

  Future<void> updateTicket({
    required String documentId,
    required String subject,
    required String body,
    required String priority,
    required String type,
    required String reply,
    required String replayedAt,
    required String status,
  }) async {
    final User? currentUser = _auth.currentUser;

    if (currentUser == null) {
      debugPrint("No user is logged in.");
      return;
    }

    try {
      final Map<String, dynamic> updatedData = {};

      final DateTime now = DateTime.now();
      final String ticketId = "${now.day.toString().padLeft(2, '0')}"
          "${now.month.toString().padLeft(2, '0')}"
          "${now.year}"
          "${now.hour.toString().padLeft(2, '0')}"
          "${now.minute.toString().padLeft(2, '0')}"
          "${now.second.toString().padLeft(2, '0')}";

      await ticketCollection.doc(documentId).update({
        'ticket_id': ticketId,
        'subject': subject,
        'body': body,
        //  'from_email': currentUser.email,
        'priority': priority,
        'reply': reply,
        'replayed_at': FieldValue.serverTimestamp(),
        'status': status,
      });

      debugPrint("Ticket with ID $documentId updated successfully.");
    } catch (e) {
      debugPrint("Error updating ticket: $e");
    }
  }

  Future<void> deleteTicket(String documentId) async {
    final User? currentUser = _auth.currentUser;

    if (currentUser == null) {
      debugPrint("No user is logged in.");
      return;
    }

    try {
      await ticketCollection.doc(documentId).delete();

      debugPrint("Ticket with ID $documentId deleted successfully.");
    } catch (e) {
      debugPrint("Error deleting ticket: $e");
    }
  }

  Future<Map<String, dynamic>?> getTicket(String ticketID) async {
    try {
      DocumentSnapshot documentSnapshot =
          await ticketCollection.doc(ticketID).get();
      if (documentSnapshot.exists) {
        return documentSnapshot.data() as Map<String, dynamic>;
      } else {
        return null;
      }
    } catch (e) {
      print('Error fetching Ticket: $e');
      return null;
    }
  }
}

class CompanyDataReference {
  final CollectionReference company =
      FirebaseFirestore.instance.collection('Company');

  Future<void> addCompany(
      {required String businessName,
      required String appVersion,
      required String appDescription,
      required String websiteUrl,
      required String linkedinUrl,
      required String instagramUrl,
      required String facebookUrl,
      required String twitterUrl,
      required String youtubeUrl,
      required String termsUrl,
      required String privacyPolicyUrl,
      required String emailId,
      required String maintenanceMode}) async {
    await company.add({
      'business_name': businessName,
      'app_version': appVersion,
      'app_description': appDescription,
      'website_url': websiteUrl,
      'linkedin_url': linkedinUrl,
      'instagram_url': instagramUrl,
      'facebook_url': facebookUrl,
      'twitter_url': twitterUrl,
      'youtube_url': youtubeUrl,
      'terms_url': termsUrl,
      'privacyPolicy_url': privacyPolicyUrl,
      'email_id': emailId,
      ' maintanance_mood': maintenanceMode,
      'created_at': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateCompany({
    required String emailId,
    String? businessName,
    String? appVersion,
    String? appDescription,
    String? websiteUrl,
    String? linkedinUrl,
    String? instagramUrl,
    String? facebookUrl,
    String? twitterUrl,
    String? youtubeUrl,
    String? termsUrl,
    String? privacyPolicyUrl,
  }) async {
    if (emailId.isEmpty) throw Exception('Email ID cannot be empty');

    try {
      final querySnapshot =
          await company.where('emailId', isEqualTo: emailId).get();

      if (querySnapshot.docs.isEmpty) {
        throw Exception('No company found with the provided email ID');
      }

      String docId = querySnapshot.docs.first.id;

      Map<String, dynamic> updatedData = {};

      if (businessName != null) updatedData['business_name'] = businessName;
      if (appVersion != null) updatedData['app_version'] = appVersion;
      if (appDescription != null)
        updatedData['app_description'] = appDescription;
      if (websiteUrl != null) updatedData['website_url'] = websiteUrl;
      if (linkedinUrl != null) updatedData['linkedin_url'] = linkedinUrl;
      if (instagramUrl != null) updatedData['instagram_url'] = instagramUrl;
      if (facebookUrl != null) updatedData['facebook_url'] = facebookUrl;
      if (twitterUrl != null) updatedData['twitter_url'] = twitterUrl;
      if (youtubeUrl != null) updatedData['youtube_url'] = youtubeUrl;
      if (termsUrl != null) updatedData['terms_url'] = termsUrl;
      if (privacyPolicyUrl != null)
        updatedData['privacy_policy_url'] = privacyPolicyUrl;

      await company.doc(docId).update(updatedData);
      print('Company data updated successfully');
    } catch (e) {
      print('Failed to update company: $e');
      rethrow;
    }
  }

  Future<void> deleteCompany(String docId) async {
    await company.doc(docId).delete();
  }

  Future<DocumentSnapshot> fetchCompanyByEmail(String emailId) async {
    try {
      final querySnapshot =
          await company.where('emailId', isEqualTo: emailId).get();

      if (querySnapshot.docs.isNotEmpty) {
        return querySnapshot.docs.first;
      } else {
        throw Exception('No company data found for the provided email');
      }
    } catch (e) {
      rethrow;
    }
  }
}

class CouponService {
  final CollectionReference couponRef =
      FirebaseFirestore.instance.collection('Coupons');

  // Add Coupon
  Future<void> addCoupon(Coupon coupon) async {
    try {
      String customId = const Uuid().v1();
      await couponRef.doc(customId).set(coupon.toFirestore());
      print("Coupon added successfully.");
    } catch (e) {
      print("Error adding coupon: $e");
    }
  }

  // Update Coupon
  Future<void> updateCoupon(String docId, Coupon updatedCoupon) async {
    try {
      await couponRef.doc(docId).update(updatedCoupon.toFirestore());
      print("Coupon updated successfully.");
    } catch (e) {
      print("Error updating coupon: $e");
    }
  }

  // Update Activation
  Future<void> updateActivationCoupon(String docId, bool value) async {
    try {
      await couponRef.doc(docId).update({'is_deactivate': value});
      print("Coupon updated successfully.");
    } catch (e) {
      print("Error updating coupon: $e");
    }
  }

  // Delete Coupon
  Future<void> deleteCoupon(String docId) async {
    try {
      await couponRef.doc(docId).delete();
      print("Coupon deleted successfully.");
    } catch (e) {
      print("Error deleting coupon: $e");
    }
  }
}

class CityReference {
  final cityRef = FirebaseFirestore.instance.collection("Company");

  Future<void> addCity(String newCity) async {
    cityRef.doc('city').set({
      'citys': FieldValue.arrayUnion([newCity])
    });
  }
}

class BookingService {
  final CollectionReference bookings =
      FirebaseFirestore.instance.collection('Bookings-History');

  Future<String> createBooking(BookingHistory booking) async {
    try {
      DocumentReference bookingRef = await bookings.add(booking.toMap());
      return bookingRef.id;
    } catch (e) {
      print("Error creating booking: $e");
      return "";
    }
  }

  Future<BookingHistory?> getBooking(String bookingId) async {
    try {
      DocumentSnapshot doc = await bookings.doc(bookingId).get();
      if (doc.exists) {
        return BookingHistory.fromFirestore(doc);
      }
    } catch (e) {
      print("Error fetching booking: $e");
    }
    return null;
  }

  Future<void> updateBooking(
      String bookingId, Map<String, dynamic> data) async {
    try {
      await bookings.doc(bookingId).update(data);
    } catch (e) {
      print("Error updating booking: $e");
    }
  }

  // Helper function to format date to "dd-MM-yyyy" format
  String _formatBookingDate(dynamic dateValue) {
    try {
      if (dateValue == null) return '';

      if (dateValue is Timestamp) {
        // Convert Firestore Timestamp to DateTime
        final dateTime = dateValue.toDate();
        return '${dateTime.day.toString().padLeft(2, '0')}-${dateTime.month.toString().padLeft(2, '0')}-${dateTime.year}';
      } else if (dateValue is DateTime) {
        return '${dateValue.day.toString().padLeft(2, '0')}-${dateValue.month.toString().padLeft(2, '0')}-${dateValue.year}';
      } else if (dateValue is String) {
        // Try to parse string date
        if (dateValue.contains('at')) {
          // Format like "8 November 2025 at 00:00:00 UTC+5:30"
          final parts = dateValue.split(' at ');
          if (parts.isNotEmpty) {
            // Try to parse the date part
            try {
              // Simple parsing for "8 November 2025"
              final dateParts = parts[0].split(' ');
              if (dateParts.length >= 3) {
                final day = dateParts[0];
                final monthName = dateParts[1];
                final year = dateParts[2];

                // Convert month name to number
                final monthMap = {
                  'January': '01',
                  'February': '02',
                  'March': '03',
                  'April': '04',
                  'May': '05',
                  'June': '06',
                  'July': '07',
                  'August': '08',
                  'September': '09',
                  'October': '10',
                  'November': '11',
                  'December': '12'
                };

                final month = monthMap[monthName] ?? '01';
                final paddedDay = day.padLeft(2, '0');

                return '$paddedDay-$month-$year';
              }
            } catch (e) {
              debugPrint('Error parsing date string: $e');
            }
          }
        } else if (dateValue.contains('-')) {
          // Already in correct format or similar
          return dateValue;
        }
      }

      return '';
    } catch (e) {
      debugPrint('Error formatting date: $e');
      return '';
    }
  }

  // Release slots when a booking is deleted
  Future<void> releaseSlotsOnBookingDelete({
    required String bookingId,
  }) async {
    try {
      debugPrint('=== STARTING SLOT RELEASE FOR BOOKING: $bookingId ===');

      // 1. Get the booking document before deleting it
      DocumentSnapshot bookingSnapshot = await bookings.doc(bookingId).get();

      if (!bookingSnapshot.exists) {
        debugPrint('❌ Booking document not found: $bookingId');
        return;
      }

      final bookingData = bookingSnapshot.data() as Map<String, dynamic>?;

      if (bookingData == null) {
        debugPrint('❌ Booking data is null');
        return;
      }

      // Debug: Print all booking fields
      debugPrint('📋 Booking data keys: ${bookingData.keys.toList()}');

      // 2. Extract necessary information from the booking with null safety
      // Check for different possible field names
      final turfId = bookingData['turf_id'] ??
          bookingData['turfId'] ??
          bookingData['turf_docId'] as String?;

      // Get date from either 'date' or 'selected_date' field
      final rawDate = bookingData['date'] ?? bookingData['selected_date'];
      final bookingDate = _formatBookingDate(rawDate);

      // Get slots from either 'booked_slots' or 'slotList' field
      final slots = bookingData['booked_slots'] ??
          bookingData['slotList'] ??
          bookingData['selected_slots'] as List<dynamic>?;

      final sessionKey = bookingData['session_key'] ??
          bookingData['session'] ??
          bookingData['sessionKey'] as String?;

      debugPrint('🔍 Extracted booking data:');
      debugPrint('   turfId: $turfId');
      debugPrint('   rawDate: $rawDate');
      debugPrint('   formatted bookingDate: $bookingDate');
      debugPrint('   slots: ${slots?.length ?? 0}');
      debugPrint('   sessionKey: $sessionKey');

      // Print slot details if available
      if (slots != null && slots.isNotEmpty) {
        for (int i = 0; i < slots.length; i++) {
          if (slots[i] is Map<String, dynamic>) {
            final slot = slots[i] as Map<String, dynamic>;
            debugPrint(
                '   Slot $i: ${slot['start_time']} - ${slot['end_time']}');
          }
        }
      }

      // Validate required data
      if (turfId == null || turfId.isEmpty) {
        debugPrint('❌ Invalid or missing turfId');
        return;
      }

      if (bookingDate.isEmpty) {
        debugPrint('❌ Invalid or missing bookingDate');
        debugPrint('   Raw date value: $rawDate');
        debugPrint('   Date type: ${rawDate.runtimeType}');
        return;
      }

      if (slots == null || slots.isEmpty) {
        debugPrint('❌ Invalid or missing slots data');
        return;
      }

      debugPrint(
          '📄 Looking for slot document at: Turfs/$turfId/Slots/$bookingDate');

      // 3. Get the slots document reference
      final slotRef = FirebaseFirestore.instance
          .collection('Turfs')
          .doc(turfId)
          .collection('Slots')
          .doc(bookingDate);

      final slotSnapshot = await slotRef.get();

      if (!slotSnapshot.exists) {
        debugPrint(
            '❌ Slot document not found for turf: $turfId, date: $bookingDate');
        debugPrint('   Trying to find any slot document for this turf...');

        // Try to find any slot document for this turf to see what dates exist
        final slotsCollection = FirebaseFirestore.instance
            .collection('Turfs')
            .doc(turfId)
            .collection('Slots');

        final allSlots = await slotsCollection.get();
        debugPrint('   Available slot documents for turf $turfId:');
        for (var doc in allSlots.docs) {
          debugPrint('     - ${doc.id}');
        }
        return;
      }

      final slotData = slotSnapshot.data();

      if (slotData == null) {
        debugPrint('❌ Slot data is null');
        return;
      }

      debugPrint('✅ Found slot document with keys: ${slotData.keys.toList()}');

      // 4. Prepare updates for all sessions
      Map<String, dynamic> updates = {};
      bool hasAnyChanges = false;
      int releasedSlotCount = 0;

      // Check all sessions or just the specific session key
      List<String> sessionsToCheck =
          (sessionKey != null && sessionKey.isNotEmpty)
              ? [sessionKey]
              : ['Twilight', 'Morning', 'Noon', 'Evening'];

      debugPrint('🔍 Checking sessions: $sessionsToCheck');

      for (var session in sessionsToCheck) {
        if (slotData.containsKey(session) && slotData[session] is List) {
          List<dynamic> sessionSlots = List.from(slotData[session] as List);
          bool sessionHasChanges = false;

          debugPrint('📊 Session "$session" has ${sessionSlots.length} slots');

          // Match and release each booked slot
          for (var bookedSlot in slots) {
            if (bookedSlot is! Map<String, dynamic>) {
              debugPrint('⚠️ Booked slot is not a Map: $bookedSlot');
              continue;
            }

            final bookedStartTime = bookedSlot['start_time'] as String?;
            final bookedEndTime = bookedSlot['end_time'] as String?;

            if (bookedStartTime == null || bookedEndTime == null) {
              debugPrint(
                  '⚠️ Invalid slot data in booking: missing start/end time');
              continue;
            }

            debugPrint(
                '🔎 Looking for slot: $bookedStartTime - $bookedEndTime');

            for (int i = 0; i < sessionSlots.length; i++) {
              final slot = sessionSlots[i];
              if (slot is! Map<String, dynamic>) {
                continue;
              }

              final slotStartTime = slot['start_time'] as String?;
              final slotEndTime = slot['end_time'] as String?;
              final isBooked = slot['isbooked'] == true;
              final isHeld = slot['ishold'] == true;

              // Match by start and end time
              if (slotStartTime == bookedStartTime &&
                  slotEndTime == bookedEndTime) {
                // Check if this slot is still booked (not already released)
                if (isBooked || isHeld) {
                  debugPrint(
                      '✅ Found matching slot at index $i: $slotStartTime - $slotEndTime');
                  debugPrint(
                      '   Before - isbooked: $isBooked, ishold: $isHeld');

                  sessionSlots[i] = {
                    ...slot,
                    'isbooked': false,
                    'ishold': false,
                    'ishold_by': '',
                    'selected_date': null,
                    'booked_by': '',
                    'booking_mode': '',
                    'is_pay': false,
                  };

                  sessionHasChanges = true;
                  hasAnyChanges = true;
                  releasedSlotCount++;

                  debugPrint('   After - isbooked: false, ishold: false');
                } else {
                  debugPrint(
                      '⚠️ Slot already released: $slotStartTime - $slotEndTime');
                }
              }
            }
          }

          if (sessionHasChanges) {
            updates[session] = sessionSlots;
          }
        } else {
          debugPrint(
              '⚠️ Session "$session" not found or not a list in slot data');
        }
      }

      // 5. Update Firestore if there are changes
      if (hasAnyChanges && updates.isNotEmpty) {
        debugPrint(
            '🔄 Updating Firestore with changes for $releasedSlotCount slots');
        await slotRef.update(updates);
        debugPrint(
            '✅ Successfully released $releasedSlotCount slots for booking $bookingId');
        debugPrint('   Slots are now available for booking again!');
      } else {
        debugPrint(
            '⚠️ No matching slots found to release for booking $bookingId');
        debugPrint('   Possible reasons:');
        debugPrint('   1. Slots were already released');
        debugPrint('   2. No matching time slots found');
        debugPrint(
            '   3. Sessions in booking don\'t match sessions in slot document');
      }
    } catch (e, stackTrace) {
      debugPrint('❌ Error releasing booked slots: $e');
      debugPrint('Stack trace: $stackTrace');
      // Don't rethrow - we want to delete the booking even if slot release fails
    }
  }

  // Updated deleteBooking function that releases slots first
  Future<void> deleteBooking(String bookingId) async {
    try {
      debugPrint('🗑️ STARTING DELETE PROCESS FOR BOOKING: $bookingId');

      // First, release the slots associated with this booking
      await releaseSlotsOnBookingDelete(bookingId: bookingId);

      // Then delete the booking document
      await bookings.doc(bookingId).delete();

      debugPrint('✅ Booking $bookingId deleted successfully');
    } catch (e, stackTrace) {
      debugPrint("❌ Error deleting booking: $e");
      debugPrint("Stack trace: $stackTrace");
      rethrow;
    }
  }
}
