import 'package:cloud_firestore/cloud_firestore.dart';

class Payment {
  final DocumentSnapshot? docId; // Optional for creation, required for updates
  final double amount;
  final double platformFee;
  final double turfOffer;
  final double couponDiscount;
  final String paymentMethod; // e.g., "Credit Card", "UPI", etc.
  final String transactionId;
  final String paymentStatus; // e.g., "Pending", "Success", "Failed"
  final DateTime paymentDate;
  final String bookedByUserId;
  final String turfId;
  final String createdBy;
  final String additionalNotes;

  Payment({
    this.docId,
    required this.amount,
    required this.platformFee,
    required this.turfOffer,
    required this.couponDiscount,
    required this.paymentMethod,
    required this.transactionId,
    required this.paymentStatus,
    required this.paymentDate,
    required this.bookedByUserId,
    required this.turfId,
    required this.createdBy,
    required this.additionalNotes,
  });

  // Convert Firestore document to Payment model
  factory Payment.fromFirestore(DocumentSnapshot doc) {
    var data = doc.data() as Map<String, dynamic>;
    return Payment(
      docId: doc,
      amount: (data['amount'] as num?)?.toDouble() ?? 0.0,
      platformFee: (data['platform_fee'] as num?)?.toDouble() ?? 0.0,
      turfOffer: (data['turf_offer'] as num?)?.toDouble() ?? 0.0,
      couponDiscount: (data['coupon_discount'] as num?)?.toDouble() ?? 0.0,
      paymentMethod: data['payment_method'] as String? ?? '-',
      transactionId: data['transaction_id'] as String? ?? '-',
      paymentStatus: data['payment_status'] as String? ?? '-',
      paymentDate: (data['payment_date'] as Timestamp?)?.toDate() ?? DateTime.now(),
      bookedByUserId: data['booked_by_user_id'] as String? ?? '-',
      turfId: data['turf_id'] as String? ?? '-',
      createdBy: data['created_by'] as String? ?? '-',
      additionalNotes: data['additional_notes'] as String? ?? '-',
    );
  }

  // Convert Payment model to Firestore map
  Map<String, dynamic> toFirestore() {
    return {
      'amount': amount,
      'platform_fee': platformFee,
      'turf_offer': turfOffer,
      'coupon_discount': couponDiscount,
      'payment_method': paymentMethod,
      'transaction_id': transactionId,
      'payment_status': paymentStatus,
      'payment_date': Timestamp.fromDate(paymentDate),
      'booked_by_user_id': bookedByUserId,
      'turf_id': turfId,
      'created_by': createdBy,
      'additional_notes': additionalNotes,
    };
  }

  // CRUD Operations

  // Add Payment
  Future<void> addPayment() async {
    final paymentRef = FirebaseFirestore.instance.collection('Payments');
    await paymentRef.add(toFirestore());
  }

  // Update Payment
  Future<void> updatePayment() async {
    if (docId == null) {
      throw Exception("Document ID is required for updating a payment.");
    }
    final paymentRef = FirebaseFirestore.instance.collection('Payments').doc(docId!.id);
    await paymentRef.update(toFirestore());
  }

  // Delete Payment
  static Future<void> deletePayment(String documentId) async {
    final paymentRef = FirebaseFirestore.instance.collection('Payments').doc(documentId);
    await paymentRef.delete();
  }
}
