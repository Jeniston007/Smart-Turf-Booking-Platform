import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';

class ServiceFeeController extends GetxController {
  final RxBool isPercent = false.obs;
  final RxString dropdownValue = 'FIX (INR)'.obs;
  final RxDouble feeValue = 0.0.obs;

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  void updateDropdown(String? newValue) {
    
    dropdownValue.value = newValue ?? '';
    isPercent.value = newValue == 'Percentage (%)';
    
  }

  void updateFeeValue(String value) {
    feeValue.value = double.tryParse(value) ?? 0.0;
  }

  Future<void> saveServiceFee() async {
    final data = {
      'isPercent': isPercent.value,
      'fee_value': feeValue.value,
      'updated_at': Timestamp.now(),
    };

    try {
      await _firestore.collection('Company').doc('ServiceFee').set(data);
      Get.snackbar("Success", "Service Fee saved successfully");
    } catch (e) {
      Get.snackbar("Error", "Failed to save: $e");
    }
  }
}
