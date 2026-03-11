// ignore_for_file: avoid_print

import 'package:turf/screens/admin/2turf_management/tabs/tornoment/templated_tour/review_template.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ReviewService {
  final CollectionReference _reviewsCollection =
      FirebaseFirestore.instance.collection('Reviews');

  Future<void> addReview(Review review) async {
    try {
      await _reviewsCollection.add(review.toMap());
    } catch (e) {
      print("Error adding review: $e");
    }
  }

  Future<void> updateReview(String reviewId, Review review) async {
    try {
      await _reviewsCollection.doc(reviewId).update(review.toMap());
    } catch (e) {
      print("Error updating review: $e");
    }
  }

  Future<void> deleteReview(String reviewId) async {
    try {
      await _reviewsCollection.doc(reviewId).delete();
    } catch (e) {
      print("Error deleting review: $e");
    }
  }

  Stream<List<Review>> getReviews(String entityId) {
    return _reviewsCollection
        .where('entity_id', isEqualTo: entityId)
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) =>
                Review.fromMap(doc.data() as Map<String, dynamic>, doc.id))
            .toList());
  }
}
