class UserModel {
  final String uid;
  final String name;
  final String contactNumber;
  final String photoUrl;
  final int supercoin;

  UserModel({
    required this.uid,
    required this.name,
    required this.contactNumber,
    required this.photoUrl,
    required this.supercoin,
  });

  factory UserModel.fromMap(Map<String, dynamic> data, String uid) {
    return UserModel(
      uid: uid,
      name: data['name'] ?? '',
      contactNumber: data['contact_number'] ?? '',
      photoUrl: data['profile_pic_Url'] ?? '',
      supercoin: data['supercoin'] ?? 0,
    );
  }
}