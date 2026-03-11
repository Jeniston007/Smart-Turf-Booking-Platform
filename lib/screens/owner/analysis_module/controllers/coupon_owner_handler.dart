import 'package:turf/screens/admin/templates/coupon_template.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';

class OwnerCouponHandlerController extends GetxController {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  RxList<Coupon> couponList = <Coupon>[].obs;
  RxBool isLoading = false.obs;

  // Fetch coupons based on Turf ID
  Future<void> fetchCouponsByTurfId(String turfId) async {
    try {
      isLoading.value = true;
      final querySnapshot = await _firestore
          .collection("Coupons")
          .where("created_under_turf_id", isEqualTo: turfId)
          .get();

      couponList.value =
          querySnapshot.docs.map((doc) => Coupon.fromFirestore(doc)).toList();
    } catch (e) {
      print("Error fetching coupons: $e");
      couponList.clear();
    } finally {
      isLoading.value = false;
    }
  }
}
