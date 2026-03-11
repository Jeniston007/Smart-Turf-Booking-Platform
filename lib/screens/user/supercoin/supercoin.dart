import 'package:cloud_firestore/cloud_firestore.dart';

class Supercoin {
  final DocumentSnapshot? docId; // Optional for creation, required for updates
  final double supercoin;
  final double amount;
  final Timestamp date;
  final String buyerId;
  final String paymentId; // New field added to link to a payment

  Supercoin({
    this.docId,
    required this.supercoin,
    required this.amount,
    required this.date,
    required this.buyerId,
    required this.paymentId,
  });

  // Convert Firestore document to Supercoin model
  factory Supercoin.fromFirestore(DocumentSnapshot doc) {
    var data = doc.data() as Map<String, dynamic>;
    return Supercoin(
      docId: doc,
      supercoin: (data['supercoin'] as num?)?.toDouble() ?? 0.0,
      amount: (data['amount'] as num?)?.toDouble() ?? 0.0,
      date: data['date'] as Timestamp? ?? Timestamp.now(),
      buyerId: data['buyer_id'] as String? ?? '-',
      paymentId: data['payment_id'] as String? ?? '-', // Fetching payment ID
    );
  }

  // Convert Supercoin model to Firestore map
  Map<String, dynamic> toFirestore() {
    return {
      'supercoin': supercoin,
      'amount': amount,
      'date': date,
      'type': 'supercoin',
      'buyer_id': buyerId,
      'payment_id': paymentId, // Storing payment ID
    };
  }

  // CRUD Operations

  // Add Supercoin Entry
  Future<void> addSupercoin() async {
    final supercoinRef = FirebaseFirestore.instance.collection('Supercoins-payments');
    await supercoinRef.add(toFirestore());
  }

  // Update Supercoin Entry
  Future<void> updateSupercoin() async {
    if (docId == null) {
      throw Exception("Document ID is required for updating a Supercoin entry.");
    }
    final supercoinRef = FirebaseFirestore.instance.collection('Supercoins-payments').doc(docId!.id);
    await supercoinRef.update(toFirestore());
  }

  // Delete Supercoin Entry
  static Future<void> deleteSupercoin(String documentId) async {
    final supercoinRef = FirebaseFirestore.instance.collection('Supercoins-payments').doc(documentId);
    await supercoinRef.delete();
  }
}
