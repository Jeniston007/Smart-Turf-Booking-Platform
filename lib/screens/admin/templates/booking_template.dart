import 'package:cloud_firestore/cloud_firestore.dart';

class BookingHistory {
  String id;
  Timestamp? date;
  String turfId;
  String noOfSlots;
  String pricePerHour;
  String totalAmount;
  String paidAmount;
  String userId;
  String paymentId;
  String? paymentMode;
  List<dynamic> usedCoupon;
  List<dynamic> bookedSlotList;
  bool isAdvance;
  String pendingAmount;
  final String? status;

  BookingHistory({
    required this.id,
    required this.date,
    required this.turfId,
    required this.noOfSlots,
    required this.pricePerHour,
    required this.totalAmount,
    required this.paidAmount,
    required this.userId,
    required this.paymentId,
    this.paymentMode,
    required this.usedCoupon,
    required this.bookedSlotList,
    required this.isAdvance,
    required this.pendingAmount,
    this.status,
  });

  // Convert Firestore document to BookingHistory object
  static Future<BookingHistory> fromFirestore(DocumentSnapshot doc) async {
    Map data = doc.data() as Map<String, dynamic>;

    // Get the timestamp from the associated Slots document
    Timestamp? bookingDate;
    if (data['selected_date'] != null) {
      try {
        // Assuming selected_date contains the document ID of the Slots collection
        final slotDoc = await FirebaseFirestore.instance
            .collection('Turfs')
            .doc(data['turf_id'])
            .collection('Slots')
            .doc(data['selected_date'])
            .get();

        if (slotDoc.exists) {
          final slotData = slotDoc.data() as Map<String, dynamic>;
          if (slotData['date'] is Timestamp) {
            bookingDate = slotData['date'] as Timestamp;
          } else if (slotData['selected_date'] is String) {
            // Parse the date string if stored as string (DD-MM-YYYY format)
            final dateParts = (slotData['selected_date'] as String).split('-');
            if (dateParts.length == 3) {
              final day = int.parse(dateParts[0]);
              final month = int.parse(dateParts[1]);
              final year = int.parse(dateParts[2]);
              bookingDate = Timestamp.fromDate(DateTime(year, month, day));
            }
          }
        }
      } catch (e) {
        print('Error parsing booking date: $e');
      }
    }

    return BookingHistory(
      id: doc.id,
      date: bookingDate ?? data['date'],
      turfId: data['turf_id'] ?? '',
      noOfSlots: data['no_of_slots'] != null ? data['no_of_slots'].toString() : '',
      pricePerHour: data['price_per_hour'] != null ? data['price_per_hour'].toString() : '',
      totalAmount: data['total_amount'] != null ? data['total_amount'].toString() : '',
      paidAmount: data['paid_amount'] != null ? data['paid_amount'].toString() : '',
      userId: data['user_id'] ?? '',
      paymentId: data['payment_id'] ?? '',
      paymentMode: data['payment_mode']?.toString(),
      usedCoupon: List<dynamic>.from(data['used_coupon'] ?? []),
      bookedSlotList: List<dynamic>.from(data['booked_slots'] ?? []),
      isAdvance: data['is_advance'] ?? false,
      pendingAmount: data['pending_amount'] != null ? data['pending_amount'].toString() : '',
      status: data['status'],
    );
  }

  // Convert BookingHistory object to Firestore document
  Map<String, dynamic> toMap() {
    return {
      'date': date ?? FieldValue.serverTimestamp(),
      'turf_id': turfId,
      'no_of_slots': noOfSlots,
      'price_per_hour': pricePerHour,
      'total_amount': totalAmount.toString(),
      'paid_amount': paidAmount,
      'user_id': userId,
      'payment_id': paymentId,
      'used_coupon': usedCoupon,
      'booked_slots': bookedSlotList,
      'is_advance': isAdvance,
      'pending_amount': pendingAmount,
      'selected_date': id, // Store the document ID as selected_date
    };
  }

  // Helper method to parse date string from Slots collection
  static Timestamp? parseDateFromString(String dateString) {
    try {
      final parts = dateString.split('-');
      if (parts.length == 3) {
        final day = int.parse(parts[0]);
        final month = int.parse(parts[1]);
        final year = int.parse(parts[2]);
        return Timestamp.fromDate(DateTime(year, month, day));
      }
    } catch (e) {
      print('Error parsing date string: $e');
    }
    return null;
  }
}
