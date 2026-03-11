// ignore_for_file: unused_local_variable, unnecessary_import, depend_on_referenced_packages

import 'dart:convert';

import 'package:turf/components/loading_progress_indicator.dart';
import 'package:turf/components/network_check/network_status_helper.dart';
import 'package:turf/components/network_check/network_widget.dart';
import 'package:turf/firebase/firebase_service.dart';
import 'package:turf/screens/admin/templates/booking_template.dart';
import 'package:turf/screens/user/booking/booking_service.dart';
import 'package:turf/screens/user/booking/booking_sucessful_screen.dart';
import 'package:turf/screens/user/booking/controller_coupon.dart';
import 'package:turf/theme/app_color.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:turf/theme/theme_handler.dart';
import 'package:turf/widgets/back_button.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_cashfree_pg_sdk/api/cfpayment/cfwebcheckoutpayment.dart';
import 'package:flutter_cashfree_pg_sdk/api/cfpaymentgateway/cfpaymentgatewayservice.dart';
import 'package:flutter_cashfree_pg_sdk/api/cfsession/cfsession.dart';
import 'package:flutter_cashfree_pg_sdk/utils/cfenums.dart';
import 'package:get/get.dart';
import 'package:get/route_manager.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';

class FinalPaymentDetailsScreen extends StatefulWidget {
  final String turfId;
  final String imageUrl;
  final String tName;
  final String tLocation;
  final String selectedDate;
  final List slotList;
  final String pricePerHour;
  final String sessionKeyIndex;
  final List<int> selectedIndices;
  const FinalPaymentDetailsScreen({
    super.key,
    required this.turfId,
    required this.imageUrl,
    required this.tName,
    required this.tLocation,
    required this.selectedDate,
    required this.slotList,
    required this.pricePerHour,
    required this.sessionKeyIndex,
    required this.selectedIndices,
  });

  @override
  State<FinalPaymentDetailsScreen> createState() =>
      _FinalPaymentDetailsScreenState();
}

class _FinalPaymentDetailsScreenState extends State<FinalPaymentDetailsScreen> {
  String _selectedOption = "Advance";
  bool isAdvance = true;
  bool isFull = false;
  int amount = 0;
  String userType = "";
  String contactNo = "";
  String userEmail = "";
  bool isLoading = false;

  final currentUser = FirebaseAuth.instance.currentUser!;
  late final CouponController controller;
  BookingService bookingService = BookingService();
  BookingComponents bookingComponents = BookingComponents();

  final String cloudFunctionUrl =
      'https://us-central1-turf.cloudfunctions.net/createOrderToken';

  // --- NEW CONSTANT (FIX 5) ---
  static const int supercoinsEarnedPerBooking = 20;

  @override
  void initState() {
    super.initState();
    controller = Get.find<CouponController>();
    getUserType();

    // Wait for the controller to be ready before calculating amount
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _calculateInitialAmount();
    });
  }

  // --- FIX: Simplified calculatePayableAmount to remove redundant logic ---
  int calculatePayableAmount(String option, bool isSupercoinsApplied) {
    double baseAmount =
        option == "Advance" ? controller.advance.value : controller.total.value;

    // Use the already calculated value from the controller.
    double finalAmount = baseAmount;

    return finalAmount.round();
  }

  // --- New method to get the *display* value (float) for UI consistency ---
  double getDisplayAmount(String option, bool isSupercoinsApplied) {
    return option == "Advance"
        ? controller.advance.value
        : controller.total.value;
  }
  // --- END FIX ---

  void _calculateInitialAmount() {
    if (controller.advance.value > 0) {
      setState(() {
        // Calculate initial amount (Advance, rounded)
        amount = calculatePayableAmount(
            _selectedOption, controller.isSupercoinsApplied.value);
      });

      debugPrint("💰 Initial amount calculated: $amount");
      debugPrint("💰 Controller advance: ${controller.advance.value}");
      debugPrint(
          "💰 Supercoins applied: ${controller.isSupercoinsApplied.value}");
    } else {
      // If controller values aren't ready yet, try again after a short delay
      Future.delayed(const Duration(milliseconds: 100), () {
        _calculateInitialAmount();
      });
    }
  }

  // Add this method to recalculate amount when controller values change
  void _recalculateAmount() {
    if (!mounted) return;

    // Recalculate based on current selection and supercoin status
    setState(() {
      amount = calculatePayableAmount(
          _selectedOption, controller.isSupercoinsApplied.value);
    });

    debugPrint("💰 Recalculated amount: $amount");
    debugPrint("💰 Selected option: $_selectedOption");
    debugPrint(
        "💰 Supercoins applied: ${controller.isSupercoinsApplied.value}"); // supercoins applied status
  }

  Future<void> getUserType() async {
    try {
      final userDoc = await FirebaseFirestore.instance
          .collection('Users')
          .where('uid', isEqualTo: currentUser.uid)
          .limit(1)
          .get();

      if (userDoc.docs.isNotEmpty) {
        final userData = userDoc.docs.first.data();
        setState(() {
          userType = userData['user_type'] ?? "";
          contactNo = userData['contact_number'] ?? "";
          userEmail = userData['email'] ?? "";
        });
      }
    } catch (e) {
      debugPrint("Error fetching user type: $e");
    }
  }

  /// Display snackbars for user feedback
  void showSnackbar(String message, bool isError) {
    final snackBar = SnackBar(
      content: Row(
        children: [
          Icon(
            isError ? Icons.error_outline : Icons.check_circle,
            color: Colors.white,
            size: 24,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
      ),
      margin: const EdgeInsets.all(10),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      backgroundColor: isError ? Colors.red.shade600 : Colors.green.shade600,
      elevation: 4,
      duration: const Duration(seconds: 3),
    );

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(snackBar);
  }

  void _handlePaymentSuccess(String? orderId) async {
    try {
      setState(() {
        isLoading = true;
      });
      List<dynamic> mycodes = getCouponCode();

      BookingHistory booking = getValue(
        widget.turfId,
        controller.slots.value.round().toString(),
        controller.pricePerHour.value.round().toString(),
        controller.total.value.round().toString(),
        amount.toString(),
        userEmail,
        orderId!,
        mycodes,
        isAdvance,
        (controller.total.value.round() - amount).toString(),
      );

      debugPrint("📌 Booking User ID: ${booking.userId}");
      debugPrint("📌 Amount being paid: $amount");

      // Update booking data
      await bookingComponents.updateSelectedSlotDates(
        parseDate(widget.selectedDate),
        widget.sessionKeyIndex,
        widget.selectedIndices,
        widget.turfId,
        widget.selectedDate,
      );

      await bookingComponents.updateSelectedSlots(
        turfId: widget.turfId,
        documentId: widget.selectedDate,
        selectedSlots: widget.slotList as List<Map<String, dynamic>>,
      );

      // Store booking data in Firestore
      await bookingService.createBooking(booking);

      // Store payment details in Firestore
      await storePaymentData(orderId, booking.totalAmount, booking.paidAmount);

      // Update supercoins if applied AND Earn 20 Supercoins (FIX 5)
      if (controller.isSupercoinsApplied.value) {
        debugPrint("🔄 Updating supercoins (used coins deducted)...");
        controller.updateSupercoinsInFirestore();
      }
      // Earn 20 Supercoins for the new booking (FIX 5)
      await _earnSupercoins(userEmail, supercoinsEarnedPerBooking);
      debugPrint("✅ 20 Supercoins earned.");

      // Navigate to success screen
      Get.back();
      Get.back();
      Get.back();
      setState(() {
        isLoading = false;
      });
      Get.to(() => BookingSuccessfulScreen(
            isOwner: false,
            userType: userType,
          ));
      showSnackbar('✅ Payment Successful! Order ID: $orderId', false);
    } catch (e) {
      debugPrint("Error in payment success handler: $e");
      showSnackbar("Error processing payment. Please contact support.", true);
      setState(() {
        isLoading = false;
      });
    }
  }

  BookingHistory getValue(
    String turfId,
    String noOfSlots,
    String pricePerHour,
    String totalAmount,
    String paidAmount,
    String userId,
    String paymentId,
    List<dynamic> usedCoupon,
    bool isAdvance,
    String pendingAmount,
  ) {
    return BookingHistory(
      id: "",
      date: Timestamp.fromDate(parseDate(widget.selectedDate)),
      turfId: turfId,
      noOfSlots: noOfSlots,
      pricePerHour: pricePerHour,
      totalAmount: totalAmount,
      paidAmount: paidAmount,
      userId: userId,
      paymentId: paymentId,
      usedCoupon: usedCoupon,
      bookedSlotList: widget.slotList,
      isAdvance: isAdvance,
      pendingAmount: pendingAmount,
    );
  }

  void _handleOfflinePayment() async {
    try {
      setState(() {
        isLoading = true;
      });
      List<dynamic> mycodes = getCouponCode();

      BookingHistory booking = getValue(
        widget.turfId,
        controller.slots.value.round().toString(),
        controller.pricePerHour.value.round().toString(),
        controller.total.value.round().toString(),
        amount.toString(),
        userEmail,
        "Offline_mode",
        mycodes,
        isAdvance,
        (controller.total.value.round() - amount).toString(),
      );

      // Update booking data
      await bookingComponents.updateSelectedSlotDates(
        parseDate(widget.selectedDate),
        widget.sessionKeyIndex,
        widget.selectedIndices,
        widget.turfId,
        widget.selectedDate,
      );

      await updateSelectedSlots(
        turfId: widget.turfId,
        documentId: widget.selectedDate,
        selectedSlots: widget.slotList as List<Map<String, dynamic>>,
      );

      // Store booking data in Firestore
      await bookingService.createBooking(booking);

      // Store payment details in Firestore
      await storePaymentData(
          booking.paymentId, booking.totalAmount, booking.paidAmount);

      // Update supercoins if applied AND Earn 20 Supercoins (FIX 5)
      if (controller.isSupercoinsApplied.value) {
        debugPrint("🔄 Updating supercoins (used coins deducted)...");
        controller.updateSupercoinsInFirestore();
      }
      // Earn 20 Supercoins for the new booking (FIX 5)
      await _earnSupercoins(userEmail, supercoinsEarnedPerBooking);
      debugPrint("✅ 20 Supercoins earned.");

      // Navigate to success screen
      Get.back();
      Get.back();
      Get.back();
      setState(() {
        isLoading = false;
      });
      final isOwnerBooking =
          userType == "Admin" || userType == "Owner" || userType == "Manager";
      Get.to(() => BookingSuccessfulScreen(
            isOwner: isOwnerBooking,
            userType: userType,
          ));

      showSnackbar('✅ Booking Successful! Booked by $userType', false);
    } catch (e) {
      debugPrint("Error in offline payment handler: $e");
      showSnackbar("Error processing booking. Please try again.", true);
      setState(() {
        isLoading = false;
      });
    }
  }

  // FIX 5: Helper method to update supercoins after booking
  Future<void> _earnSupercoins(String email, int amount) async {
    try {
      var userDoc = await FirebaseFirestore.instance
          .collection('Users')
          .where('email', isEqualTo: email)
          .limit(1)
          .get();

      if (userDoc.docs.isNotEmpty) {
        String docId = userDoc.docs.first.id;
        int currentCoins = userDoc.docs.first.data()['supercoin'] ?? 0;
        await FirebaseFirestore.instance
            .collection('Users')
            .doc(docId)
            .update({'supercoin': currentCoins + amount});
      }
    } catch (e) {
      debugPrint("❌ Error earning supercoins: $e");
    }
  }

  DateTime parseDate(String dateString) {
    return DateFormat('dd-MM-yyyy').parse(dateString);
  }

  Future<void> storePaymentData(
      String orderId, String totalAmount, String paidAmount) async {
    try {
      await FirebaseFirestore.instance
          .collection('BookingPayments')
          .doc(orderId)
          .set({
        'orderId': orderId,
        'userId': currentUser.uid,
        'email': userEmail,
        'totalAmount': totalAmount,
        'paidAmount': paidAmount,
        'turf_id': widget.turfId,
        'timestamp': FieldValue.serverTimestamp(),
        'payment_mode':
            userType == "Admin" || userType == "Owner" || userType == "Manager"
                ? "offline"
                : "online",
      });
      debugPrint("✅ Payment data stored successfully in Firestore!");
    } catch (e) {
      debugPrint("❌ Error storing payment data: $e");
    }
  }

  List<dynamic> getCouponCode() {
    return controller.selectedCoupons
        .map((coupon) => coupon.couponCode)
        .toList();
  }

  void _handlePaymentError(error, String? orderId) {
    showSnackbar('Payment Failed! Error: ${error.message}', true);
  }

  Future<CashfreeOrderResponse?> createCashfreeOrder(
    double amount,
    String customerId,
    String customerEmail,
    String customerPhone,
  ) async {
    try {
      final response = await http.post(
        Uri.parse(cloudFunctionUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'amount': amount,
          'customer_id': customerId,
          'customer_email': customerEmail,
          'customer_phone': customerPhone,
        }),
      );

      if (response.statusCode == 200) {
        return CashfreeOrderResponse.fromJson(jsonDecode(response.body));
      } else {
        debugPrint('Failed to create order: ${response.statusCode}');
        showSnackbar("Failed to create payment order. Please try again.", true);
        return null;
      }
    } catch (e) {
      debugPrint('Error creating Cashfree order: $e');
      showSnackbar(
          "Network error. Please check your internet connection.", true);
      return null;
    }
  }

  Future<String?> getUserPhoneNumber(String uid) async {
    try {
      QuerySnapshot userSnapshot = await FirebaseFirestore.instance
          .collection('Users') // Ensure this matches Firebase
          .where('uid', isEqualTo: uid) // Querying by email
          .limit(1) // Ensure only one result is fetched
          .get();

      if (userSnapshot.docs.isNotEmpty) {
        String? contactNumber = userSnapshot.docs.first.get('contact_number');
        return contactNumber;
      } else {
        debugPrint("⚠️ No user found with this email");
        return null;
      }
    } catch (e) {
      debugPrint("❌ Error fetching contact number: $e");
      return null;
    }
  }

  void initiatePayment() async {
    setState(() {
      isLoading = true;
    });

    // Debug print to verify amount
    debugPrint("💰 Payment amount: $amount");

    if (amount <= 0) {
      debugPrint("❌ Invalid amount: $amount");
      showSnackbar("Invalid payment amount. Please try again.", true);
      setState(() {
        isLoading = false;
      });
      return;
    }

    debugPrint("🔄 Fetching user contact number...");

    // Fetch the user's phone number
    String? phoneNumber = await getUserPhoneNumber(currentUser.uid);

    if (phoneNumber == null) {
      debugPrint("⚠️ Failed to get user's contact number");
      showSnackbar("Failed to fetch user contact number", true);
      setState(() {
        isLoading = false;
      });
      return;
    }

    debugPrint("📞 User Contact Number: $phoneNumber");
    debugPrint("💰 User Payable amount: $amount");

    debugPrint("🔄 Creating Cashfree order...");

    final orderResponse = await createCashfreeOrder(
        amount.toDouble(), currentUser.uid, userEmail, phoneNumber);

    if (orderResponse == null) {
      debugPrint("⚠️ Failed to create Cashfree order");
      setState(() {
        isLoading = false;
      });
      return;
    }

    debugPrint("✅ Order ID: ${orderResponse.order_id}");
    debugPrint("✅ Payment Session ID: ${orderResponse.payment_session_id}");

    try {
      var session = CFSessionBuilder()
          .setEnvironment(CFEnvironment.PRODUCTION)
          .setOrderId(orderResponse.order_id) // Use Cashfree's order_id
          .setPaymentSessionId(orderResponse.payment_session_id)
          .build();

      var cfWebCheckout =
          CFWebCheckoutPaymentBuilder().setSession(session).build();

      var cfPaymentGateway = CFPaymentGatewayService();

      /// Success & Failure Callbacks
      cfPaymentGateway.setCallback((orderId) {
        debugPrint("✅ Payment Successful: $orderId");
        showSnackbar("Payment Successful: $orderId", false);
        _handlePaymentSuccess(orderId);
      }, (error, orderId) {
        debugPrint("❌ Payment Failed: $error");
        showSnackbar("Payment Failed: $error", true);
        _handlePaymentError(error, orderId);
      });

      debugPrint("🚀 Initiating payment...");
      cfPaymentGateway.doPayment(cfWebCheckout);
      setState(() {
        isLoading = false;
      });
    } catch (e) {
      debugPrint("❌ Payment Error: $e");
      setState(() {
        isLoading = false;
      });
      showSnackbar("Payment Error: $e", true);
    }
  }

  Future<void> updateSelectedSlots({
    required String turfId,
    required String documentId,
    required List<Map<String, dynamic>> selectedSlots,
  }) async {
    try {
      final slotRef = FirebaseFirestore.instance
          .collection('Turfs')
          .doc(turfId)
          .collection('Slots')
          .doc(documentId);

      final snapshot = await slotRef.get();
      if (!snapshot.exists) return;

      final data = snapshot.data() as Map<String, dynamic>;
      bool hasChanges = false;

      for (var slot in selectedSlots) {
        for (String key in data.keys) {
          if (data[key] is List) {
            List<dynamic> slots = List.from(data[key]);
            for (int i = 0; i < slots.length; i++) {
              if (slots[i]['ishold'] == true &&
                  slots[i]['ishold_by'] == userEmail) {
                slots[i]['ishold'] = false;
                slots[i]['isbooked'] = true;
                slots[i]['booked_by'] = userEmail;
                slots[i]['selected_date'] = documentId;
                slots[i]['booking_mode'] = (userType == "Admin" ||
                        userType == "Owner" ||
                        userType == "Manager")
                    ? 'offline'
                    : 'online';
                hasChanges = true;
              }
            }
            if (hasChanges) data[key] = slots;
          }
        }
      }

      if (hasChanges) await slotRef.update(data);
    } catch (e) {
      debugPrint("Error updating slots: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<ConnectivityResult>(
      stream: NetworkHelper.connectivityStream.map(
          (list) => list.isNotEmpty ? list.first : ConnectivityResult.none),
      builder: (context, connectivitySnapshot) {
        final isOnline = connectivitySnapshot.data != ConnectivityResult.none;

        if (!isOnline) {
          return _buildOfflineUI();
        }

        return _buildPageScreenUI(context);
      },
    );
  }

  Widget _buildOfflineUI() {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            NoWifiIcon(
                size: 150,
                color: Theme.of(context).colorScheme.primary.withOpacity(0.5)),
            const SizedBox(height: 20),
            Text(
              'No Internet Connection',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: Theme.of(context).colorScheme.tertiary,
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 10),
            Text('Please check your network settings',
                style: Theme.of(context).textTheme.bodyLarge!.copyWith(
                      color: Theme.of(context).colorScheme.tertiary,
                    )),
            const SizedBox(height: 20),
            FilledButton.icon(
              icon: const Icon(Icons.refresh),
              label: const Text('Retry Connection'),
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.tertiary,
                foregroundColor: Theme.of(context).colorScheme.onTertiary,
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
              onPressed: () async {
                final result = await Connectivity().checkConnectivity();
                if (result != ConnectivityResult.none) {
                  setState(() {
                    getUserType();
                    _calculateInitialAmount();
                  });
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPageScreenUI(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.tertiary3,
        leading: const BackButtonWidget(
          color: Colors.white,
        ),
        title: Text(
          "Payment Option",
          style: CustomTextStyle.titleMedium(context).copyWith(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 20),
            // Use calculatePayableAmount for consistent decimal display
            _buildPaymentOption(
                "Advance",
                getDisplayAmount(
                        "Advance", controller.isSupercoinsApplied.value)
                    .toStringAsFixed(2)),
            const SizedBox(height: 12),
            // Use calculatePayableAmount for consistent decimal display
            _buildPaymentOption(
                "Full",
                getDisplayAmount("Full", controller.isSupercoinsApplied.value)
                    .toStringAsFixed(2)),
            const SizedBox(height: 24),
            Obx(() {
              // Recalculate amount when controller values change
              WidgetsBinding.instance.addPostFrameCallback((_) {
                _recalculateAmount();
              });

              // Check for slot eligibility (Fix 2)
              bool isSlotEligible = controller.slots.value >= 2;

              return Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: ThemeHandler.aprimaryColorWithAlpha(context),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withOpacity(0.1),
                      spreadRadius: 1,
                      blurRadius: 10,
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0XFF8400D8),
                      ),
                      onPressed: (controller.totalSupercoins.value >=
                                  controller.requiredSupercoins.value &&
                              !controller.isSupercoinsApplied.value)
                          ? () {
                              controller.applySupercoins(
                                  controller.requiredSupercoins.value);
                              _recalculateAmount();
                            }
                          : () {},
                      child: Text(
                        controller.isSupercoinsApplied.value
                            ? "Applied"
                            : "Apply Supercoins",
                      ),
                    ),
                    controller.isSupercoinsApplied.value
                        ? const CoinInfoButton()
                        : const SizedBox.shrink(),
                    Flexible(
                      child: Padding(
                        padding: const EdgeInsets.only(left: 8.0),
                        child: Text(
                          !isSlotEligible
                              ? "Not Eligible (Min 1 hr required)"
                              : controller.totalSupercoins.value >=
                                      controller.requiredSupercoins.value
                                  ? "Eligible for ${controller.requiredSupercoins.value} Supercoins"
                                  : "Not Enough Coins (Need ${controller.requiredSupercoins.value})",
                          style: TextStyle(
                            overflow: TextOverflow.ellipsis,
                            fontWeight: FontWeight.bold,
                            color: !isSlotEligible ||
                                    controller.totalSupercoins.value <
                                        controller.requiredSupercoins.value
                                ? Colors.red
                                : Colors.green,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
            Expanded(
                child: isLoading
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment
                              .center, // Center the column's children
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const LoadingProgressIndicator(),
                            Text(
                              'Payment Initializing...',
                              style:
                                  CustomTextStyle.bodyMedium(context).copyWith(
                                color: Theme.of(context).colorScheme.primary,
                                fontWeight: FontWeight.bold,
                              ),
                            )
                          ],
                        ),
                      )
                    : const SizedBox())
          ],
        ),
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainer,
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.1),
              spreadRadius: 2,
              blurRadius: 8,
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _selectedOption == "Full" ? "Full payment" : 'Advance',
                  style: CustomTextStyle.labelLarge(context).copyWith(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                // Use toStringAsFixed(2) for display
                Text(
                  '₹${amount.toDouble().toStringAsFixed(2)}',
                  style: CustomTextStyle.labelLarge(context).copyWith(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontWeight: FontWeight.bold),
                ),
              ],
            ),
            SizedBox(
              width: 90,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0XFF8400D8),
                ),
                onPressed: (amount > 0)
                    ? () {
                        if (userType == "Admin" ||
                            userType == "Owner" ||
                            userType == "Manager") {
                          _handleOfflinePayment();
                        } else {
                          initiatePayment();
                        }
                      }
                    : null,
                child: const Text("Pay"),
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentOption(String label, String amountText) {
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedOption = label;
          isAdvance = label == "Advance";
          isFull = label == "Full";
          _recalculateAmount();
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30),
          border: Border.all(
            color: _selectedOption == label
                ? Colors.deepPurpleAccent
                : Colors.grey,
            width: 2,
          ),
          color: ThemeHandler.aprimaryColorWithAlpha(context),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: CustomTextStyle.titleSmall(context).copyWith(
                color: Theme.of(context).colorScheme.onSurface,
                fontWeight: FontWeight.bold,
              ),
            ),
            Row(
              children: [
                Text(
                  "₹$amountText", // Use formatted amountText
                  style: CustomTextStyle.titleSmall(context).copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  _selectedOption == label
                      ? Icons.check_circle
                      : Icons.circle_outlined,
                  color: _selectedOption == label
                      ? Colors.lightGreenAccent
                      : Colors.grey,
                )
              ],
            )
          ],
        ),
      ),
    );
  }
}

class CoinInfoButton extends StatelessWidget {
  const CoinInfoButton({super.key});

  void _showCoinInfo(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          "Supercoins Information",
          style: CustomTextStyle.titleLarge(context)
              .copyWith(color: Theme.of(context).colorScheme.onSurface),
        ),
        content: Text(
          "Your coins are temporarily reserved.\n"
          "After successful payment, the coins will be deducted from your balance.\n\n"
          "If payment fails, your coins will be released back to your account.",
          style: CustomTextStyle.titleMedium(context)
              .copyWith(color: Theme.of(context).colorScheme.onSurface),
        ),
        actions: [
          TextButton(
            child: Text(
              "OK",
              style: CustomTextStyle.titleMedium(context)
                  .copyWith(color: Theme.of(context).colorScheme.onSurface),
            ),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () => _showCoinInfo(context),
      child: Container(
        width: 22,
        height: 22,
        decoration: BoxDecoration(
          border: Border.all(
            width: 1,
            color: Theme.of(context).colorScheme.onSurface,
          ),
          shape: BoxShape.circle,
        ),
        alignment: Alignment.center,
        child: Text(
          "i",
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface,
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
        ),
      ),
    );
  }
}

class CashfreeOrderResponse {
  final String order_id;
  final String payment_session_id;

  CashfreeOrderResponse({
    required this.order_id,
    required this.payment_session_id,
  });

  factory CashfreeOrderResponse.fromJson(Map<String, dynamic> json) {
    return CashfreeOrderResponse(
      order_id: json['order_id'],
      payment_session_id: json['payment_session_id'],
    );
  }
}
