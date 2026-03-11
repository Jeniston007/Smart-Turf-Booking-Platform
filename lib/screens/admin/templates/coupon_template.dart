import 'package:cloud_firestore/cloud_firestore.dart';

class Coupon {
  final DocumentSnapshot? docId;
  final String couponCode;
  final String couponName;
  final String type;
  final double discount;
  final bool isCompany;
  final String createdBy;
  final String createdUnderTurfId;
  final bool isDeactivate;

  Coupon({
    required this.docId,
    required this.couponCode,
    required this.couponName,
    required this.type,
    required this.discount,
    required this.isCompany,
    required this.createdBy,
    required this.createdUnderTurfId,
    required this.isDeactivate,
  });

  factory Coupon.fromFirestore(DocumentSnapshot doc) {
    var data = doc.data() as Map<String, dynamic>;
    return Coupon(
      docId: doc,
      couponCode: data['coupon_code'] as String? ?? '',
      couponName: data['coupon_name'] as String? ?? '',
      discount: (data['discount'] as num?)?.toDouble() ?? 0.0,
      type: data['type'] as String? ?? '',
      isCompany: data['is_company'] as bool? ?? false,
      createdBy: data['created_by'] as String? ?? '',
      createdUnderTurfId: data['created_under_turf_id'] as String? ?? '',
      isDeactivate: data['is_deactivate'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'coupon_code': couponCode,
      'coupon_name': couponName,
      'discount': discount,
      'type': type,
      'is_company': isCompany,
      'created_by': createdBy,
      'created_under_turf_id': createdUnderTurfId,
      'is_deactivate': isDeactivate,
    };
  }
}
