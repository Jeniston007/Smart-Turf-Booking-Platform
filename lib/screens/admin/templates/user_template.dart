import 'package:cloud_firestore/cloud_firestore.dart';

class UUser {
  final String id;
  final String uid;
  final String name;
  final String email;
  final String contactNumber;
  final String photoUrl;
  final int supercoin;
  final Timestamp createdAt;
  final String city;
  final String gender;
  final String userType;
  final String role;
  final String dob;
  final List<dynamic> favTurfList;

  UUser({
    required this.id,
    required this.uid,
    required this.name,
    required this.email,
    required this.contactNumber,
    required this.photoUrl,
    required this.supercoin,
    required this.createdAt,
    required this.city,
    required this.gender,
    required this.userType,
    required this.role,
    required this.dob,
    required this.favTurfList,
  });

  factory UUser.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

    return UUser(
      id: doc.id,
      uid: data['uid'] ?? data['user_id'] ?? doc.id,
      name: data['name'] ?? 'User',
      email: data['email'] ?? '',
      contactNumber: data['contact_number'] ?? data['phone'] ?? '',
      photoUrl: data['photoUrl'] ??
          data['profile_picture'] ??
          data['profile_pic_Url'] ??
          'https://firebasestorage.googleapis.com/v0/b/turf.firebasestorage.app/o/profile_pictures%2Fprofile%20demo.jpg?alt=media&token=7ec0b187-703c-46a2-bd74-3225a04b63eb',
      supercoin: (data['supercoin'] is int)
          ? data['supercoin']
          : int.tryParse(data['supercoin']?.toString() ?? '0') ?? 0,
      createdAt: data['created_at'] as Timestamp? ?? Timestamp.now(),
      city: data['city'] as String? ?? '-',
      gender: data['gender'] as String? ?? '-',
      userType: data['user_type'] as String? ?? 'user',
      role: data['role'] as String? ?? 'user',
      dob: data['dob'] as String? ?? '-',
      favTurfList: List<dynamic>.from(data['fav_turf'] ?? []),
    );
  }

  // Helper getters for backward compatibility
  String get userID => id;
  String get profilePicUrl => photoUrl;
  int get superCoin => supercoin;
}
