import 'package:cloud_firestore/cloud_firestore.dart';

class ServiceFeeModel {
  final bool isPercent;
  final num feeValue;
  final DateTime updatedAt;

  ServiceFeeModel({
    required this.isPercent,
    required this.feeValue,
    required this.updatedAt,
  });

  factory ServiceFeeModel.fromMap(Map<String, dynamic> map) {
    return ServiceFeeModel(
      isPercent: map['isPercent'] ?? false,
      feeValue: map['fee_value'] ?? 0,
      updatedAt: (map['updated_at'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'isPercent': isPercent,
      'fee_value': feeValue,
      'updated_at': Timestamp.fromDate(updatedAt),
    };
  }
}
