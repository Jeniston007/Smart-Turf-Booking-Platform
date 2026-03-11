import 'package:cloud_firestore/cloud_firestore.dart';

class MarketingSubscriptionTemplate {
  final String subsName;
  final String subsId;
  final List<String> features;
  final num price;

  static const String dbSubsName = 'subscription_name';
  static const String dbFeatures = 'features';
  static const String dbPrice = 'price';

  MarketingSubscriptionTemplate({
    required this.subsName,
    required this.subsId,
    required this.features,
    required this.price,
  });

  

  factory MarketingSubscriptionTemplate.fromFirestore(DocumentSnapshot doc) {
    var data = doc.data() as Map<String, dynamic>;
    return MarketingSubscriptionTemplate(
      subsName: data[dbSubsName] as String? ?? '-',
      features: (data[dbFeatures] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
      price: data[dbPrice] as num? ?? 0.0,
      subsId: doc.id, 
    );
  }
}