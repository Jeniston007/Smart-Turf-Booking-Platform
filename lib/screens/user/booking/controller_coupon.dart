import 'package:turf/screens/admin/templates/coupon_template.dart';
import 'package:turf/screens/user/booking/booking_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class CouponController extends GetxController {
  double getCouponDiscount() {
    if (selectedCoupons.isEmpty) return 0.0;

    // Use the first (and only) selected coupon
    Coupon coupon = selectedCoupons.first;
    double baseTotal =
        (pricePerHour.value * slots.value * 0.5) + platformFee.value;

    double discount = 0.0;

    if (coupon.type == "Flat") {
      // Flat discount: direct amount off
      discount = coupon.discount;
      // Ensure discount doesn't exceed base total
      discount = discount > baseTotal ? baseTotal : discount;
    } else if (coupon.type == "Percentage" || coupon.type == "Discount") {
      // Percentage discount: calculated from base total
      double percentageDiscount = (baseTotal * coupon.discount / 100);
      discount = percentageDiscount;

      debugPrint("🎫 Percentage Coupon Calculation:");
      debugPrint("   - Base Total: $baseTotal");
      debugPrint("   - Discount Percentage: ${coupon.discount}%");
      debugPrint("   - Calculated Discount: $percentageDiscount");
    }

    debugPrint("🎫 Final Coupon Discount: $discount");
    return discount;
  }

  void recalculateTotal() {
    double baseTotal =
        (pricePerHour.value * slots.value * 0.5) + platformFee.value;
    actualTotal.value = baseTotal;

    double couponDiscount = getCouponDiscount();

    // 1. Calculate supercoin discount based on selectedCoinsPerSlot
    double supercoinDiscount = getSupercoinDiscountValue();

    // Final total after all discounts
    total.value = baseTotal - couponDiscount - supercoinDiscount;

    if (total.value < 0) total.value = 0.0;

    // Update advance amount (50% of final total)
    advance.value = total.value * 0.5;

    debugPrint("📊 Controller Total Recalculated:");
    debugPrint("   - Base Total: $baseTotal");
    debugPrint("   - Coupon Discount: $couponDiscount");
    debugPrint("   - Supercoin Discount: $supercoinDiscount");
    debugPrint("   - Final Total: ${total.value}");
    debugPrint("   - Advance (50%): ${advance.value}");
  }

  /// Apply supercoins - UPDATED
  void applySupercoins(int coinsToApplyPerSlot) {
    if (coinsToApplyPerSlot != minCoinsPerSlot &&
        coinsToApplyPerSlot != maxCoinsPerSlot) {
      // Should not happen if UI is correct
      Get.snackbar('Error', 'Invalid coin selection. Choose 2 or 4 coins.',
          backgroundColor: Colors.red);
      return;
    }

    int totalCoinsNeeded =
        coinsToApplyPerSlot; // total coins required for booking

    if (totalSupercoins.value < totalCoinsNeeded) {
      Get.snackbar(
        'Cannot Apply',
        'Insufficient supercoins. You need $totalCoinsNeeded coins.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.orange,
        colorText: Colors.white,
      );
      selectedCoinsPerSlot.value = 0;
      isSupercoinsApplied.value = false;
      recalculateTotal();
      return;
    }

// Apply logic (store total coins for booking)
    selectedCoinsPerSlot.value = coinsToApplyPerSlot;
    isSupercoinsApplied.value = true;
    recalculateTotal();

    double discount = getSupercoinDiscountValue();
    Get.snackbar(
      'Supercoins Applied',
      '${totalCoinsNeeded} coins used (₹${discount.toStringAsFixed(2)} discount)',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: Colors.green,
      colorText: Colors.white,
    );
  }

  /// Remove supercoins - UPDATED
  void removeSupercoins() {
    isSupercoinsApplied.value = false;
    selectedCoinsPerSlot.value = 0; // Reset selected coins
    recalculateTotal(); // Recalculate without discount

    Get.snackbar(
      'Supercoins Removed',
      'Discount removed from total',
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  /// Add coupon - UPDATED
  void addCoupon(Coupon coupon) {
    if (!selectedCoupons.contains(coupon)) {
      selectedCoupons.add(coupon);
      recalculateTotal(); // Recalculate with new coupon
    }
  }

  void removeCoupon(Coupon coupon) {
    selectedCoupons.remove(coupon);
    recalculateTotal();
  }

  void clearAllCoupons() {
    selectedCoupons.clear();
    recalculateTotal();
  }

  BuildContext contextUI;
  CouponController(this.contextUI);
  var coupons = <Coupon>[].obs;
  var selectedCoupons = <Coupon>[].obs;
  var selectedFilter = 'All'.obs;
  var platformFee = 0.00.obs;
  var gstpercentage = 18.0.obs;
  var gstamount = 0.00.obs;

  var pricePerHour = 50.00.obs;
  var slots = 4.obs;
  var actualSlots = 0.obs;
  var actualTotal = 0.00.obs;
  var total = 0.00.obs;
  var advance = 0.00.obs;
  // Supercoin Manager Variables
  var totalSupercoins = 0.obs;
  var requiredSupercoins = 0.obs;
  var balanceSupercoins = 0.obs;
  var isSupercoinsApplied = false.obs;

  late final BookingComponents bookingComponents;

  // --- FIX 1: CONSTANT FOR COIN VALUE (10 super coin = ₹5 => 1 coin = ₹0.50) ---
  // static const double supercoinValue = 0.5;
  static const double supercoinValue = 1.0 / 2.0;

  static const int minCoinsPerSlot = 2; // For ₹1 discount
  static const int maxCoinsPerSlot =
      4; // For ₹2 discount (Max allowed usage per slot)

  var selectedCoinsPerSlot = 0.obs;

//new supercoins discount calculation
  double getSupercoinDiscountValue() {
    // total coins applied for the whole booking (no slots multiplier)
    int appliedCoins = selectedCoinsPerSlot.value;

    // Ensure appliedCoins does not exceed totalSupercoins
    appliedCoins = appliedCoins > totalSupercoins.value
        ? totalSupercoins.value
        : appliedCoins;

    // discount = applied coins * value per coin
    return appliedCoins * supercoinValue;
  }

  @override
  void onInit() {
    bookingComponents = Get.find<BookingComponents>();
    super.onInit();

    var args = Get.arguments;
    if (args != null) {
      print(args["pricePerHour"].toString());
      // Ensure pricePerHour is parsed as double, set to 0.00 on fail
      pricePerHour.value =
          double.tryParse(args["pricePerHour"].toString()) ?? 0.00;
      slots.value = args["slotListLength"] ?? 0;
    }

    fetchAndSetPlatformFee();
    fetchCoupons();
    fetchSupercoins(); // Fetch user supercoins
    super.onInit();
  }

  Future<void> fetchAndSetPlatformFee() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('Company')
          .doc('ServiceFee')
          .get();

      if (doc.exists) {
        final data = doc.data();
        if (data != null) {
          final bool fetchedIsPercent = data['isPercent'] ?? false;
          final double fetchedFeeValue = (data['fee_value'] ?? 0).toDouble();

          // Calculate base amount first (without platform fee)
          double baseAmount = (pricePerHour.value * slots.value * 0.5);

          debugPrint("💰 Calculating platform fee:");
          debugPrint("   - Base Amount: $baseAmount");
          debugPrint("   - Is Percent: $fetchedIsPercent");
          debugPrint("   - Fee Value: $fetchedFeeValue");

          if (fetchedIsPercent) {
            // Calculate percentage of base amount
            platformFee.value = (baseAmount * fetchedFeeValue) / 100;
          } else {
            // Use flat fee
            platformFee.value = fetchedFeeValue;
          }

          debugPrint("   - Calculated Platform Fee: ${platformFee.value}");

          // Calculate totals
          actualTotal.value = baseAmount + platformFee.value;
          total.value = actualTotal.value;
          advance.value = total.value * 0.5;

          debugPrint("   - Actual Total: ${actualTotal.value}");
          debugPrint("   - Total: ${total.value}");
          debugPrint("   - Advance: ${advance.value}");
        }
      } else {
        // Default platform fee if not found
        platformFee.value = 0.0;
        actualTotal.value = (pricePerHour.value * slots.value * 0.5);
        total.value = actualTotal.value;
        advance.value = total.value * 0.5;

        Get.snackbar("Info", "Service Fee config not found. Using default.");
      }
    } catch (e) {
      debugPrint("❌ Error fetching platform fee: $e");

      // Fallback values
      platformFee.value = 0.0;
      actualTotal.value = (pricePerHour.value * slots.value * 0.5);
      total.value = actualTotal.value;
      advance.value = total.value * 0.5;

      Get.snackbar("Error", "Failed to fetch fee: $e");
    }
  }

  Future<void> fetchSupercoins() async {
    String email = await bookingComponents.getUserEmail();
    if (email.isNotEmpty) {
      var userDoc = await FirebaseFirestore.instance
          .collection('Users')
          .where('email', isEqualTo: email)
          .limit(1)
          .get();

      if (userDoc.docs.isNotEmpty) {
        totalSupercoins.value = userDoc.docs.first.data()['supercoin'] ?? 0;

        // Removed old max cap logic since we only offer 2 fixed options per slot
        // which inherently cap the discount by multiplying slots.value by 4.
      }
    }
  }

// Add this to your CouponController class
  void calculateAllAmounts() {
    double totalHours = slots.value * 0.5; // 2 slots = 1 hour
    double baseAmount = pricePerHour.value * totalHours;

    // Add platform fee and other charges
    total.value = baseAmount + platformFee.value;
    advance.value = total.value * 0.3; // 25% advance

    update(); // Use update() instead of notifyListeners() for GetX
  }

  void checkSupercoinEligibility(BuildContext context) {
    // Recalculate required coins based on ACTUAL TOTAL (before coupons)
    // --- FIX: Slot Eligibility Rule & Calculate on actualTotal ---
    if (slots.value >= 2) {
      double targetDiscountAmount = actualTotal.value * 0.15;
      requiredSupercoins.value =
          (targetDiscountAmount / supercoinValue).round();
    } else {
      requiredSupercoins.value = 0;
    }
    // --- END FIX ---

    if (requiredSupercoins.value == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Supercoins cannot be applied for bookings less than 1 hour.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (totalSupercoins.value >= requiredSupercoins.value) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              'You are eligible to apply ${requiredSupercoins.value} supercoins!'),
          backgroundColor: Colors.blue,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content:
              Text('You need ${requiredSupercoins.value} supercoins to apply.'),
          backgroundColor: Colors.orange,
        ),
      );
    }
  }

  void updateTotal() {
    double newTotal = actualTotal.value;

    // Apply all selected coupons sequentially
    for (var coupon in selectedCoupons) {
      newTotal -= getDiscountAmount(coupon, newTotal);
    }

    // Ensure total is a positive double
    total.value = newTotal > 0 ? newTotal : 0.00;
    advance.value = total.value * 0.25 > 0 ? total.value * 0.25 : 0.00;

    // Recalculate Supercoin eligibility after total changes
    if (slots.value >= 2) {
      double targetDiscountAmount = actualTotal.value * 0.15;
      requiredSupercoins.value = (targetDiscountAmount / supercoinValue).ceil();

      // Cap to available coins
      if (requiredSupercoins.value > totalSupercoins.value) {
        requiredSupercoins.value = totalSupercoins.value;
      }
    } else {
      requiredSupercoins.value = 0;
    }

    // Remove supercoins if total changes and they were applied
    if (isSupercoinsApplied.value) {
      removeSupercoins();
    }

    debugPrint("🔄 Total updated: ₹${total.value}");
    debugPrint("🔄 Advance updated: ₹${advance.value}");
    debugPrint("🎯 Required supercoins: ${requiredSupercoins.value}");
  }

  // Add a method to get current discount amount for display
  double getCurrentSupercoinDiscount() {
    if (isSupercoinsApplied.value) {
      return requiredSupercoins.value * supercoinValue;
    }
    return 0.0;
  }

  void updateSupercoinsInFirestore() async {
    String email = await bookingComponents.getUserEmail();
    if (email.isNotEmpty) {
      var userDoc = await FirebaseFirestore.instance
          .collection('Users')
          .where('email', isEqualTo: email)
          .limit(1)
          .get();

      if (userDoc.docs.isNotEmpty) {
        String docId = userDoc.docs.first.id;
        int currentCoins = userDoc.docs.first.data()['supercoin'] ?? 0;

        // Calculate coins to deduct based on the currently applied per-slot value
        int coinsToDeduct = selectedCoinsPerSlot.value;
        int newBalance = currentCoins - coinsToDeduct;

        await FirebaseFirestore.instance
            .collection('Users')
            .doc(docId)
            .update({'supercoin': newBalance});
      }
    }
  }

  int getCoinsToDeduct() {
    if (!isSupercoinsApplied.value) return 0;
    return selectedCoinsPerSlot.value;
  }

  void calculateInitialTotal() {
    // Calculate base amount without GST
    actualTotal.value = (pricePerHour.value / 2) * slots.value;

    total.value = actualTotal.value;
    advance.value = actualTotal.value * 0.25;

    print("💰 Base total: ${actualTotal.value}");
  }

  Future<void> fetchCoupons() async {
    var snapshot = await FirebaseFirestore.instance
        .collection('Coupons')
        .where("is_deactivate", isEqualTo: false)
        .get();

    var fetchedCoupons =
        snapshot.docs.map((doc) => Coupon.fromFirestore(doc)).toList();

    coupons.assignAll(fetchedCoupons);
  }

  void assignLowestCoupon() {
    final getterTotal = total.value;
    final personalCoupons = coupons.value;

    if (personalCoupons.isEmpty) {
      if (contextUI.mounted) {
        ScaffoldMessenger.of(contextUI).clearSnackBars();
        ScaffoldMessenger.of(contextUI).showSnackBar(
          const SnackBar(
            content: Text("No personal coupons available"),
            duration: Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return;
    }

    Coupon? bestCoupon;
    double lowestPayable = getterTotal;

    for (var coupon in personalCoupons) {
      double payable;
      if (coupon.type == 'Flat') {
        payable = getterTotal - coupon.discount;
      } else if (coupon.type == 'Discount') {
        payable = getterTotal - (getterTotal * (coupon.discount / 100));
      } else {
        continue;
      }

      if (payable < lowestPayable) {
        lowestPayable = payable;
        bestCoupon = coupon;
      }
    }

    selectedCoupons.clear();

    if (bestCoupon != null) {
      selectedCoupons.add(bestCoupon);

      if (contextUI.mounted) {
        // Clear any existing snackbars first
        ScaffoldMessenger.of(contextUI).clearSnackBars();

        // Show new snackbar with proper controller
        final scaffoldMessenger = ScaffoldMessenger.of(contextUI);
        scaffoldMessenger
            .showSnackBar(
              SnackBar(
                content: Text("Best coupon applied: ${bestCoupon.couponCode}!"),
                duration: const Duration(seconds: 2),
                behavior: SnackBarBehavior.floating,
              ),
            )
            .closed
            .then((_) {
          // Ensure it's removed from the queue after closing
          if (contextUI.mounted) {
            scaffoldMessenger.clearSnackBars();
          }
        });
      }
    }

    updateTotal();
  }

  void toggleSelection(Coupon coupon) {
    // If coupon is already selected, remove it
    if (selectedCoupons.contains(coupon)) {
      selectedCoupons.remove(coupon);
    } else {
      // Remove all existing coupons (single selection)
      selectedCoupons.clear();
      // Add the new coupon
      selectedCoupons.add(coupon);
    }
    recalculateTotal();
  }

  double getDiscountAmount(Coupon coupon, double totalAmount) {
    if (coupon.type == 'Flat') {
      return coupon.discount; // Direct subtraction for flat discount
    } else if (coupon.type == 'Discount') {
      return (totalAmount * coupon.discount) /
          100; // Convert percentage to price
    }
    return 0.0;
  }

  double getGSTDiscountAmount(double totalAmount) {
    return (gstpercentage * totalAmount) / 100;
  }

  List<Coupon> get filteredCoupons {
    if (selectedFilter.value == 'All') return coupons;
    return coupons.where((c) => c.type == selectedFilter.value).toList();
  }

  void applySelectedCoupons() {}

  // In your CouponController class
// In CouponController class - Replace the existing canSelectCoupon method

  bool canSelectCoupon(Coupon coupon) {
    return true;
  }
}
