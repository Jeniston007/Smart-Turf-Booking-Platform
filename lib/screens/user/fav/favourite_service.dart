import 'package:cloud_firestore/cloud_firestore.dart';

class FavouriteService {
  final turfRef = FirebaseFirestore.instance.collection("Turfs");

  Future<void> updateFavTurf(String email, String turfId) async {
    try {
      await turfRef.doc(turfId).update({
        'fav_turf': FieldValue.arrayUnion([email])
      });
    } catch (e) {
      print("error: $e");
    }
  }

  Future<void> updateDisFavTurf(String email, String turfId) async {
    try {
      await turfRef.doc(turfId).update({
        'fav_turf': FieldValue.arrayRemove([email])
      });
    } catch (e) {
      print("error: $e");
    }
  }
}
