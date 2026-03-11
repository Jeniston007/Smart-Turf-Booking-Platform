import 'package:cloud_firestore/cloud_firestore.dart';

class Review {
  String id;
  String tourId;
  String matchId;
  String matchName;
  String entityId;
  String entityType;
  String reviewText;
  int rating;
  List<String> tags;
  Timestamp timestamp;
  List<String> userDocids; // Changed from String to List<String>

  Review({
    this.id = '',
    required this.tourId,
    required this.matchId,
    required this.matchName,
    required this.entityId,
    required this.entityType,
    required this.reviewText,
    required this.rating,
    required this.tags,
    required this.timestamp,
    required this.userDocids, // Updated field
  });

  Map<String, dynamic> toMap() {
    return {
      'match_id': matchId,
      'tour_id': tourId,
      'match_name': matchName,
      'entity_id': entityId,
      'entity_type': entityType,
      'review_text': reviewText,
      'rating': rating,
      'tags': tags,
      'timestamp': timestamp,
      'user_docids': userDocids, // Changed key to plural
    };
  }

  factory Review.fromMap(Map<String, dynamic> map, String id) {
    return Review(
      id: id,
      tourId: map['tour_id'],
      matchId: map['match_id'],
      matchName: map['match_name'],
      entityId: map['entity_id'] ?? '',
      entityType: map['entity_type'] ?? '',
      reviewText: map['review_text'] ?? '',
      rating: map['rating'] ?? 0,
      tags: List<String>.from(map['tags'] ?? []),
      timestamp: map['timestamp'] ?? Timestamp.now(),
      userDocids: List<String>.from(map['user_docids'] ?? []), // Handle list
    );
  }
}
