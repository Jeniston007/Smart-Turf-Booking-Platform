import 'package:cloud_firestore/cloud_firestore.dart';

class SubscriptionTemplate {
  final String subsName;
  final String subsId;
  final List<String> features;
  final num price;

  SubscriptionTemplate({
    required this.subsName,
    required this.subsId,
    required this.features,
    required this.price,
  });

  factory SubscriptionTemplate.fromFirestore(DocumentSnapshot doc) {
    var data = doc.data() as Map<String, dynamic>;
    return SubscriptionTemplate(
      subsName: data['subscription_name'] as String? ?? '-',
      features: (data['features'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
      price: data['price'] as num? ?? 0.0,
      subsId: doc.id, 
    );
  }
}
