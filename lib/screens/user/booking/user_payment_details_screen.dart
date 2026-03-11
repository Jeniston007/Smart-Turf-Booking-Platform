// ignore_for_file: must_be_immutable, deprecated_member_use, prefer_const_constructors
import 'dart:convert';

import 'package:turf/components/loading_progress_indicator.dart';
import 'package:turf/components/network_check/network_widget.dart';
import 'package:turf/firebase/firebase_service.dart';
import 'package:turf/screens/admin/templates/booking_template.dart';
import 'package:turf/screens/admin/templates/coupon_template.dart';
import 'package:turf/screens/user/booking/booking_service.dart';
import 'package:turf/screens/user/booking/booking_sucessful_screen.dart';
import 'package:turf/screens/user/booking/controller_coupon.dart';
import 'package:turf/screens/user/booking/coupon_selection.dart';
import 'package:turf/screens/user/booking/final_payment_details.dart';
import 'package:turf/screens/user/home_u/user_main_screen.dart';
import 'package:turf/theme/app_color.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:turf/theme/theme_handler.dart';
import 'package:turf/widgets/back_button.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_cashfree_pg_sdk/api/cfpayment/cfwebcheckoutpayment.dart';
import 'package:flutter_cashfree_pg_sdk/api/cfpaymentgateway/cfpaymentgatewayservice.dart';
import 'package:flutter_cashfree_pg_sdk/api/cfsession/cfsession.dart';
import 'package:flutter_cashfree_pg_sdk/utils/cfenums.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';

class PaymentPageScreenBooking extends StatefulWidget {
  String turfId;
  String turfSize;
  String imageUrl;
  String tName;
  String tLocation;
  String selectedDate;
  List slotList;
  String pricePerHour;
  String sessionKeyIndex;
  List<int> selectedIndices;
  String email = "";

  PaymentPageScreenBooking({
    super.key,
    required this.turfId,
    required this.turfSize,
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
  State<PaymentPageScreenBooking> createState() =>
      _PaymentPageScreenBookingState();
}

class _PaymentPageScreenBookingState extends State<PaymentPageScreenBooking>
    with WidgetsBindingObserver {
  String _selectedOption = "Advance";
  bool isAdvance = true;
  bool isFull = false;

  String userType = "";
  String contactNo = "";
  String userEmail = "";
  String currentUserEmail = "";
  final currentUser = FirebaseAuth.instance.currentUser!;
  late CouponController controller;
  BookingService bookingService = BookingService();
  BookingComponents bookingComponents = BookingComponents();
  bool isLoading = false;

  int amount = 0;
  final String cloudFunctionUrl =
      'https://us-central1-turf.cloudfunctions.net/createOrderToken';

  static const int supercoinsEarnedPerBooking = 20;

  // Track all selected slots organized by session
  Map<String, List<Map<String, dynamic>>> sessionSlotsMap = {};

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    isLoading = false;
    _cancelPendingOperations();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    debugPrint("📱 App Lifecycle: $state");
  }

  void _cancelPendingOperations() {
    debugPrint("🔄 Payment screen disposed - cleaning up");
  }

  void _debugSessionKey() {
    debugPrint("🔍 DEBUG SESSION KEY INFO:");
    debugPrint("📅 Selected Date: ${widget.selectedDate}");
    debugPrint("🎯 Session Key Index: ${widget.sessionKeyIndex}");
    debugPrint("📋 Selected Indices: ${widget.selectedIndices}");
    debugPrint("🏟️ Turf ID: ${widget.turfId}");
    debugPrint("👤 User Type: $userType");
  }

  void _debugPaymentFlow() {
    debugPrint("🎯 PAYMENT FLOW DEBUG:");
    debugPrint("  - User Type: $userType");
    debugPrint("  - User Email: $userEmail");
    debugPrint(
        "  - Current Auth Email: ${FirebaseAuth.instance.currentUser?.email}");
    debugPrint("  - Amount: $amount");
    debugPrint("  - Selected Option: $_selectedOption");
    debugPrint("  - Turf ID: ${widget.turfId}");
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    // Initialize controllers synchronously
    bookingComponents = Get.put(BookingComponents());
    controller = Get.put(CouponController(context));

    // Organize slots by session for easier processing
    _organizeSlotsBySession();

    // Set basic values immediately
    controller.pricePerHour.value = double.parse(widget.pricePerHour);
    controller.slots.value = widget.slotList.length;
    currentUserEmail = currentUser.email ?? "";
    userEmail = currentUserEmail;
    _loadUserTypeAsync().then((_) {
      bool isOfflineMode =
          (userType == "Admin" || userType == "Owner" || userType == "Manager");

      // Set Full as default for offline mode
      if (isOfflineMode) {
        _selectedOption = 'Full';
        isAdvance = false;
        isFull = true;
      }
    });

    // CRITICAL FIX: Wait for controller to calculate total properly
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      // Trigger controller to calculate totals
      await controller.fetchAndSetPlatformFee();

      // Now calculate initial amount based on controller's total
      if (mounted) {
        setState(() {
          amount = calculatePayableAmount(
              _selectedOption, controller.isSupercoinsApplied.value);
        });

        debugPrint("💰 INITIAL AMOUNT SET:");
        debugPrint("   - Controller Total: ${controller.total.value}");
        debugPrint("   - Selected Option: $_selectedOption");
        debugPrint("   - Payable Amount: $amount");
      }
    });

    // Load user type in background (non-blocking)
    _loadUserTypeAsync();

    debugPrint("✅ PaymentPageScreenBooking initialization completed");
  }

  // Organize slots by session for multi-session booking support
  void _organizeSlotsBySession() {
    sessionSlotsMap.clear();

    // Group slots by their session
    for (var slot in widget.slotList) {
      if (slot is Map<String, dynamic> && slot.containsKey('session')) {
        String sessionKey = slot['session'];
        if (!sessionSlotsMap.containsKey(sessionKey)) {
          sessionSlotsMap[sessionKey] = [];
        }
        sessionSlotsMap[sessionKey]!.add(slot);
      } else {
        // If no session info, use the provided sessionKeyIndex as fallback
        debugPrint("⚠️ Slot missing session info: $slot");
        String sessionKey = widget.sessionKeyIndex;
        if (!sessionSlotsMap.containsKey(sessionKey)) {
          sessionSlotsMap[sessionKey] = [];
        }
        sessionSlotsMap[sessionKey]!.add(slot);
      }
    }

    debugPrint("📋 Organized slots by session:");
    sessionSlotsMap.forEach((session, slots) {
      debugPrint("   - $session: ${slots.length} slots");
    });
  }

  Future<void> _loadUserTypeAsync() async {
    try {
      debugPrint("🔍 Fetching user type for UID: ${currentUser.uid}");

      final userDoc = await FirebaseFirestore.instance
          .collection('Users')
          .where('uid', isEqualTo: currentUser.uid)
          .limit(1)
          .get();

      if (userDoc.docs.isNotEmpty && mounted) {
        final userData = userDoc.docs.first.data();
        setState(() {
          userType = userData['user_type'] ?? "User";
          contactNo = userData['contact_number'] ?? "";
          userEmail = userData['email'] ?? currentUserEmail;
        });

        debugPrint("👤 User type loaded: $userType");
      }
    } catch (e) {
      debugPrint("❌ Error fetching user type: $e");
      if (mounted) {
        setState(() => userType = "User");
      }
    }
  }

  // ==================== DIRECT AMOUNT CALCULATION ====================

  /// Calculate the base total (before discounts)
  double calculateBaseTotal() {
    return controller.actualTotal.value;
  }

  /// Calculate total discount amount
  double calculateTotalDiscount() {
    double couponDiscount = controller.getCouponDiscount();
    double supercoinDiscount = controller.getSupercoinDiscountValue();
    return couponDiscount + supercoinDiscount;
  }

  /// Calculate final total after all discounts
  double calculateFinalTotal() {
    double baseTotal = calculateBaseTotal();
    double discount = calculateTotalDiscount();
    return baseTotal - discount;
  }

  /// Calculate the amount for selected payment option
  double calculateDisplayAmount(String option) {
    double finalTotal = calculateFinalTotal();

    debugPrint("🔢 DISPLAY AMOUNT CALCULATION:");
    debugPrint("   - Base Total: ${calculateBaseTotal()}");
    debugPrint("   - Coupon Discount: ${controller.getCouponDiscount()}");
    debugPrint(
        "   - Supercoin Discount: ${controller.getSupercoinDiscountValue()}");
    debugPrint("   - Final Total (after discounts): $finalTotal");
    debugPrint("   - Option: $option");

    if (option == "Advance") {
      return finalTotal * 0.5; // 50% of final total
    } else {
      return finalTotal; // 100% of final total
    }
  }

  /// Calculate payable amount (rounded for payment)
  int calculatePayableAmount(String option, bool isSupercoinsApplied) {
    double displayAmount = calculateDisplayAmount(option);

    debugPrint("💰 PAYABLE AMOUNT CALCULATION:");
    debugPrint("   - Display Amount: $displayAmount");
    debugPrint("   - Option: $option");

    // Round up and ensure minimum of 1
    int payableAmount = displayAmount.ceil();
    return payableAmount >= 1 ? payableAmount : 1;
  }

  /// Get display amount (for UI)
  double getDisplayAmount(String option, bool isSupercoinsApplied) {
    return calculateDisplayAmount(option);
  }

  void _debugCompletePaymentFlow() {
    debugPrint(
        "\n🔍 ==================== COMPLETE PAYMENT FLOW DEBUG ====================");

    // 1. Controller Values
    debugPrint("\n📊 CONTROLLER VALUES:");
    debugPrint("   - Price Per Hour: ${controller.pricePerHour.value}");
    debugPrint("   - Slots: ${controller.slots.value}");
    debugPrint("   - Platform Fee: ${controller.platformFee.value}");
    debugPrint("   - Actual Total: ${controller.actualTotal.value}");
    debugPrint("   - Controller Total: ${controller.total.value}");
    debugPrint("   - Controller Advance: ${controller.advance.value}");

    // 2. Discount Values
    debugPrint("\n💸 DISCOUNT VALUES:");
    debugPrint("   - Coupon Discount: ${controller.getCouponDiscount()}");
    debugPrint(
        "   - Supercoin Applied: ${controller.isSupercoinsApplied.value} (Used: ${controller.getCoinsToDeduct()} coins)");
    debugPrint(
        "   - Supercoin Discount: ${controller.getSupercoinDiscountValue()}");

    // 3. Calculated Values
    debugPrint("\n🧮 CALCULATED VALUES:");
    double baseTotal = calculateBaseTotal();
    double totalDiscount = calculateTotalDiscount();
    double finalTotal = calculateFinalTotal();

    debugPrint("   - Base Total (from controller): $baseTotal");
    debugPrint("   - Total Discount: $totalDiscount");
    debugPrint("   - Final Total: $finalTotal");

    // 4. Display Amounts
    debugPrint("\n💳 DISPLAY AMOUNTS:");
    double advanceDisplay = calculateDisplayAmount("Advance");
    double fullDisplay = calculateDisplayAmount("Full");

    debugPrint("   - Advance Display: $advanceDisplay");
    debugPrint("   - Full Display: $fullDisplay");

    // 5. Payable Amounts
    debugPrint("\n💰 PAYABLE AMOUNTS:");
    int advancePayable =
        calculatePayableAmount("Advance", controller.isSupercoinsApplied.value);
    int fullPayable =
        calculatePayableAmount("Full", controller.isSupercoinsApplied.value);

    debugPrint("   - Advance Payable: $advancePayable");
    debugPrint("   - Full Payable: $fullPayable");
    debugPrint("   - Current Amount Variable: $amount");
    debugPrint("   - Selected Option: $_selectedOption");

    debugPrint("\n🔍 ==================== END DEBUG ====================\n");
  }

  /// Recalculate amount when options change
  void _recalculateAmount() {
    if (!mounted) return;

    debugPrint("🔄 Recalculating amount...");
    debugPrint("   - Selected Option: $_selectedOption");
    debugPrint("   - Base Total: ${calculateBaseTotal()}");
    debugPrint("   - Coupon Discount: ${controller.getCouponDiscount()}");
    debugPrint(
        "   - Supercoin Discount: ${controller.getSupercoinDiscountValue()}");
    debugPrint("   - Total Discount: ${calculateTotalDiscount()}");
    debugPrint("   - Final Total: ${calculateFinalTotal()}");

    setState(() {
      amount = calculatePayableAmount(
          _selectedOption, controller.isSupercoinsApplied.value);
    });

    debugPrint("💰 Final Payable Amount: $amount");
  }

  // ==================== PAYMENT METHODS ====================

  /// Safe notification method
  void showPaymentNotification(String message, bool isError) {
    Get.snackbar(
      isError ? 'Payment Failed' : 'Payment Successful',
      message,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: isError ? Colors.red.shade600 : Colors.green.shade600,
      colorText: Colors.white,
      duration: Duration(seconds: isError ? 4 : 3),
      margin: EdgeInsets.all(10),
      borderRadius: 10,
      icon: Icon(
        isError ? Icons.error_outline : Icons.check_circle,
        color: Colors.white,
      ),
    );
  }

  /// Initiate online payment process
  void initiatePayment() async {
    debugPrint("🚀 Starting online payment process...");

    _debugPaymentFlow();

    if (mounted) {
      setState(() {
        isLoading = true;
      });
    } else {
      isLoading = true;
    }

    try {
      debugPrint("💰 Validating payment amount: $amount");
      if (amount <= 0) {
        debugPrint("❌ Invalid payment amount: $amount");
        showPaymentNotification(
            "Invalid payment amount. Please try again.", true);
        _safeSetState(() => isLoading = false);
        return;
      }

      debugPrint("📞 Fetching user contact number...");
      String? phoneNumber = await getUserPhoneNumber(currentUser.uid);

      if (phoneNumber == null) {
        debugPrint("❌ Failed to fetch user contact number");
        showPaymentNotification("Failed to fetch user contact number", true);
        _safeSetState(() => isLoading = false);
        return;
      }

      debugPrint("✅ User Contact Number: $phoneNumber");
      debugPrint("💳 Payment Amount: $amount");

      debugPrint("🔄 Creating Cashfree order...");
      final orderResponse = await createCashfreeOrder(
          amount.toDouble(), currentUser.uid, userEmail, phoneNumber);

      if (orderResponse == null) {
        debugPrint("❌ Failed to create Cashfree order");
        _safeSetState(() => isLoading = false);
        return;
      }

      debugPrint("✅ Order ID: ${orderResponse.order_id}");
      debugPrint("✅ Payment Session ID: ${orderResponse.payment_session_id}");

      var session = CFSessionBuilder()
          .setEnvironment(CFEnvironment.PRODUCTION)
          .setOrderId(orderResponse.order_id)
          .setPaymentSessionId(orderResponse.payment_session_id)
          .build();

      var cfWebCheckout =
          CFWebCheckoutPaymentBuilder().setSession(session).build();
      var cfPaymentGateway = CFPaymentGatewayService();

      cfPaymentGateway.setCallback((orderId) {
        debugPrint("✅ Payment Successful: $orderId");
        isLoading = false;
        _handlePaymentSuccess(orderId);
      }, (error, orderId) {
        debugPrint("❌ Payment Failed: $error");
        isLoading = false;
        _handlePaymentError(error, orderId);
      });

      debugPrint("🎯 Initiating payment gateway...");
      cfPaymentGateway.doPayment(cfWebCheckout);
    } catch (e) {
      debugPrint("❌ Payment Gateway Error: $e");
      isLoading = false;
      _handlePaymentError(e, null);
    }
  }

  /// Safe state update method
  void _safeSetState(VoidCallback fn) {
    if (mounted) {
      setState(fn);
    } else {
      fn();
    }
  }

  // ==================== NAVIGATION METHODS ====================

  /// Fetch turf document from Firestore
  Future<DocumentSnapshot?> _fetchTurfDocument(String turfId) async {
    try {
      debugPrint("🔄 Fetching turf document for ID: $turfId");

      List<String> possibleCollections = ['turfs', 'Turfs'];

      for (String collection in possibleCollections) {
        try {
          DocumentSnapshot snapshot = await FirebaseFirestore.instance
              .collection(collection)
              .doc(turfId)
              .get();

          if (snapshot.exists) {
            debugPrint("✅ Found turf document in collection: $collection");
            return snapshot;
          } else {
            debugPrint("❌ Turf not found in collection: $collection");
          }
        } catch (e) {
          debugPrint("❌ Error checking collection $collection: $e");
        }
      }

      if (widget.tName.isNotEmpty) {
        debugPrint("🔍 Searching turf by name: ${widget.tName}");
        for (String collection in possibleCollections) {
          try {
            QuerySnapshot query = await FirebaseFirestore.instance
                .collection(collection)
                .where('turf_name', isEqualTo: widget.tName)
                .limit(1)
                .get();

            if (query.docs.isNotEmpty) {
              debugPrint("✅ Found turf by name in collection: $collection");
              return query.docs.first;
            }
          } catch (e) {
            debugPrint("❌ Error searching by name in $collection: $e");
          }
        }
      }

      debugPrint("❌ Turf document not found in any collection");
      return null;
    } catch (e) {
      debugPrint("❌ Error fetching turf document: $e");
      return null;
    }
  }

  /// Safe navigation method
  Future<void> _safeNavigateToSuccess(
      bool isOwner, DocumentSnapshot? turfSnapshot) async {
    try {
      debugPrint("🚀 Navigating to success screen...");

      if (mounted) {
        setState(() => isLoading = false);
      } else {
        isLoading = false;
      }

      String turfSize = widget.turfSize;

      await Get.off(
        () => BookingSuccessfulScreen(
          isOwner: isOwner,
          userType: userType,
          turfId: widget.turfId,
          turfSize: turfSize,
          turfSnapshot: turfSnapshot,
          bookingDetails: {
            'turfName': widget.tName,
            'turfLocation': widget.tLocation,
            'selectedDate': widget.selectedDate,
            'slotList': widget.slotList,
            'pricePerHour': widget.pricePerHour,
          },
        ),
        transition: Transition.cupertino,
        duration: Duration(milliseconds: 300),
      );

      debugPrint("✅ Navigation to success screen completed");
    } catch (e) {
      debugPrint("❌ Error navigating to success screen: $e");
      Get.offAll(() => UserMainScreen());
    }
  }

  // ==================== PAYMENT HANDLERS ====================

  /// Handle offline payment - UPDATED FOR MULTI-SESSION SUPPORT
  void _handleOfflinePayment() async {
    debugPrint("🔧 Starting offline payment process...");
    debugPrint("📋 Total sessions with slots: ${sessionSlotsMap.length}");

    _safeSetState(() => isLoading = true);

    try {
      List<dynamic> mycodes = getCouponCode();
      int totalAmount = controller.total.value.round();
      int paidAmount = amount;
      int pendingAmount = totalAmount - paidAmount;

      BookingHistory booking = getValue(
        widget.turfId,
        controller.slots.value.round().toString(),
        controller.pricePerHour.value.round().toString(),
        totalAmount.toString(),
        paidAmount.toString(),
        userEmail,
        "Offline_mode",
        mycodes,
        isAdvance,
        pendingAmount.toString(),
      );

      // Step 1: Update slots for ALL sessions
      await _updateSlotsForAllSessions(
        turfId: widget.turfId,
        documentId: widget.selectedDate,
        userEmail: userEmail,
      );

      // Step 2: Store booking data
      await bookingService.createBooking(booking);

      // Step 3: Store payment data
      await storePaymentData(
          booking.paymentId, booking.totalAmount, booking.paidAmount);

      // Update supercoins if applied
      if (controller.isSupercoinsApplied.value) {
        controller.updateSupercoinsInFirestore();
      }

      // Earn 20 Supercoins
      await _earnSupercoins(userEmail, supercoinsEarnedPerBooking);

      // Fetch turf document for navigation
      DocumentSnapshot? turfSnapshot = await _fetchTurfDocument(widget.turfId);

      debugPrint("🎉 Offline booking completed successfully!");

      _safeNavigateToSuccess(userType == "Owner", turfSnapshot);
    } catch (e) {
      debugPrint("❌ Error in offline payment handler: $e");
      showPaymentNotification(
          "Error processing booking: ${e.toString()}", true);
      _safeSetState(() => isLoading = false);
    }
  }

  /// Handle payment success - UPDATED FOR MULTI-SESSION SUPPORT
  void _handlePaymentSuccess(String? orderId) async {
    try {
      _safeSetState(() => isLoading = true);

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

      // Update slots for ALL sessions
      await _updateSlotsForAllSessions(
        turfId: widget.turfId,
        documentId: widget.selectedDate,
        userEmail: userEmail,
      );

      await bookingService.createBooking(booking);
      await storePaymentData(orderId, booking.totalAmount, booking.paidAmount);

      // Update supercoins after successful payment
      if (controller.isSupercoinsApplied.value) {
        controller.updateSupercoinsInFirestore();
      }

      // Earn 20 coins
      await _earnSupercoins(userEmail, supercoinsEarnedPerBooking);

      // Fetch turf document for navigation
      DocumentSnapshot? turfSnapshot = await _fetchTurfDocument(widget.turfId);

      _safeNavigateToSuccess(false, turfSnapshot);
    } catch (e) {
      debugPrint("❌ Error in payment success handler: $e");
      showPaymentNotification(
          "Error processing payment. Please contact support.", true);
      _safeSetState(() => isLoading = false);
    }
  }

  /// CRITICAL FIX: Update slots for ALL sessions
  Future<void> _updateSlotsForAllSessions({
    required String turfId,
    required String documentId,
    required String userEmail,
  }) async {
    try {
      final slotRef = FirebaseFirestore.instance
          .collection('Turfs')
          .doc(turfId)
          .collection('Slots')
          .doc(documentId);

      final snapshot = await slotRef.get();
      if (!snapshot.exists) {
        throw Exception("Slot document not found for date: $documentId");
      }

      final data = snapshot.data() as Map<String, dynamic>;
      Map<String, dynamic> updateData = {};
      int totalUpdatedSlots = 0;

      debugPrint("🔄 Updating slots for ${sessionSlotsMap.length} sessions");

      // Process each session
      for (var sessionKey in sessionSlotsMap.keys) {
        if (!data.containsKey(sessionKey)) {
          debugPrint("⚠️ Session '$sessionKey' not found in Firestore");
          continue;
        }

        if (data[sessionKey] is! List) {
          debugPrint("❌ Invalid data format for session '$sessionKey'");
          continue;
        }

        List<dynamic> sessionSlots = List.from(data[sessionKey]);
        List<Map<String, dynamic>> selectedSlots = sessionSlotsMap[sessionKey]!;
        bool hasChanges = false;

        debugPrint(
            "🎯 Processing $sessionKey with ${selectedSlots.length} slots");

        // Find and update each selected slot by time
        for (var selectedSlot in selectedSlots) {
          String selectedStartTime = selectedSlot['start_time'];
          String selectedEndTime = selectedSlot['end_time'];

          for (int i = 0; i < sessionSlots.length; i++) {
            var slot = sessionSlots[i];
            if (slot is Map<String, dynamic> &&
                slot['start_time'] == selectedStartTime &&
                slot['end_time'] == selectedEndTime) {
              // Check if slot is already booked
              if (slot['isbooked'] == true && slot['booked_by'] != userEmail) {
                throw Exception("Slot $selectedStartTime is already booked");
              }

              // Update slot status - CRITICAL: Set ishold to false
              slot['isbooked'] = true;
              slot['booked_by'] = userEmail;
              slot['selected_date'] = documentId;
              slot['booking_mode'] = (userType == "Admin" ||
                      userType == "Owner" ||
                      userType == "Manager")
                  ? "offline"
                  : "online";
              slot['ishold'] = false; // THIS IS CRITICAL - RELEASE THE HOLD
              slot['ishold_by'] = ''; // CLEAR THE HOLDER
              hasChanges = true;
              totalUpdatedSlots++;

              debugPrint(
                  "✅ Updated slot: $selectedStartTime - $selectedEndTime in $sessionKey");
              break;
            }
          }
        }

        if (hasChanges) {
          updateData[sessionKey] = sessionSlots;
        }
      }

      // Apply all updates at once
      if (updateData.isNotEmpty) {
        await slotRef.update(updateData);
        debugPrint(
            "💾 Successfully updated $totalUpdatedSlots slots across ${updateData.length} sessions");
      } else {
        debugPrint("⚠️ No changes to update");
      }
    } catch (e) {
      debugPrint("❌ Error in _updateSlotsForAllSessions: $e");
      throw e;
    }
  }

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

  // ==================== FIREBASE OPERATIONS ====================

  Future<void> storePaymentData(
      String orderId, String totalAmount, String paidAmount) async {
    try {
      await FirebaseFirestore.instance
          .collection('BookingPayments')
          .doc(orderId)
          .set({
        'orderId': orderId,
        'userId': currentUser.uid,
        'email': currentUserEmail,
        'totalAmount': totalAmount,
        'paidAmount': paidAmount,
        'turf_id': widget.turfId,
        'payment_mode': (userType == "Admin" ||
                userType == "Owner" ||
                userType == "Manager")
            ? "offline"
            : "online",
        'user_type': userType,
        'timestamp': FieldValue.serverTimestamp(),
        'status': 'completed',
      });

      debugPrint("💾 Payment data stored:");
      debugPrint("   - User Type: $userType");
      debugPrint(
          "   - Payment Mode: ${(userType == "Admin" || userType == "Owner" || userType == "Manager") ? "offline" : "online"}");
    } catch (e) {
      debugPrint("❌ Error storing payment data: $e");
      throw e;
    }
  }

  // ==================== CASHFREE PAYMENT METHODS ====================

  Future<CashfreeOrderResponse?> createCashfreeOrder(double amount,
      String customerId, String customerEmail, String customerPhone) async {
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
        showPaymentNotification(
            "Failed to create payment order. Please try again.", true);
        return null;
      }
    } catch (e) {
      debugPrint('Error creating Cashfree order: $e');
      showPaymentNotification(
          "Network error. Please check your internet connection.", true);
      return null;
    }
  }

  Future<String?> getUserPhoneNumber(String uid) async {
    try {
      QuerySnapshot userSnapshot = await FirebaseFirestore.instance
          .collection('Users')
          .where('uid', isEqualTo: uid)
          .limit(1)
          .get();

      if (userSnapshot.docs.isNotEmpty) {
        String? contactNumber = userSnapshot.docs.first.get('contact_number');
        return contactNumber;
      } else {
        return null;
      }
    } catch (e) {
      debugPrint("❌ Error fetching contact number: $e");
      return null;
    }
  }

  void _handlePaymentError(dynamic error, String? orderId) {
    debugPrint("❌ Payment error received for order: $orderId");

    isLoading = false;

    String errorMessage = _extractErrorMessage(error);

    debugPrint("❌ Payment Failed: $errorMessage");

    showPaymentNotification(errorMessage, true);
  }

  /// Extract error message from various Cashfree response types
  String _extractErrorMessage(dynamic error) {
    try {
      if (error == null) return 'Payment failed. Please try again.';

      String errorString = error.toString();

      if (errorString.contains('NOT_AVAILABLE is not a trusted source') ||
          errorString.contains('installer_package_not_approved')) {
        return 'Payment service temporarily unavailable. Please try again later or use another payment method.';
      }

      if (errorString.contains('CFErrorResponse')) {
        return 'Payment failed. Please try again.';
      }

      return 'Payment failed. Please try again.';
    } catch (e) {
      debugPrint("❌ Error extracting error message: $e");
      return 'Payment failed. Please try again.';
    }
  }

  Future<void> getUserType() async {
    try {
      debugPrint("🔍 Fetching user type for UID: ${currentUser.uid}");
      debugPrint("📧 Current user email: $currentUserEmail");

      final userDoc = await FirebaseFirestore.instance
          .collection('Users')
          .where('uid', isEqualTo: currentUser.uid)
          .limit(1)
          .get();

      if (userDoc.docs.isNotEmpty) {
        final userData = userDoc.docs.first.data();
        final fetchedUserType = userData['user_type'] ?? "User";
        final fetchedEmail = userData['email'] ?? currentUserEmail;

        debugPrint("✅ Fetched user data:");
        debugPrint("   - User Type: $fetchedUserType");
        debugPrint("   - Email: $fetchedEmail");
        debugPrint("   - Contact: ${userData['contact_number'] ?? 'Not set'}");

        _safeSetState(() {
          userType = fetchedUserType;
          contactNo = userData['contact_number'] ?? "";
          userEmail = fetchedEmail;
        });

        debugPrint("👤 Final user type set to: $userType");
      } else {
        debugPrint("❌ No user document found for UID: ${currentUser.uid}");
        _safeSetState(() => userType = "User");
      }
    } catch (e) {
      debugPrint("❌ Error fetching user type: $e");
      _safeSetState(() => userType = "User");
    }
  }

  DateTime parseDate(String dateString) {
    return DateFormat('dd-MM-yyyy').parse(dateString);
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
    // Add session information to slot data before saving
    List<Map<String, dynamic>> slotsWithSessionInfo = [];

    for (var slot in widget.slotList) {
      if (slot is Map<String, dynamic>) {
        // Find which session this slot belongs to
        for (var sessionKey in sessionSlotsMap.keys) {
          var sessionSlots = sessionSlotsMap[sessionKey]!;
          if (sessionSlots.any((s) =>
              s['start_time'] == slot['start_time'] &&
              s['end_time'] == slot['end_time'])) {
            slotsWithSessionInfo.add({
              ...slot,
              'session': sessionKey,
            });
            break;
          }
        }
      }
    }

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
      bookedSlotList: slotsWithSessionInfo, // Use slots with session info
      isAdvance: isAdvance,
      pendingAmount: pendingAmount,
    );
  }

  List<dynamic> getCouponCode() {
    List<dynamic> getcodes = [];
    if (controller.selectedCoupons.isNotEmpty) {
      for (var i = 0; i < controller.selectedCoupons.length; i++) {
        getcodes.add(controller.selectedCoupons[i].couponCode);
      }
    }
    return getcodes;
  }

  Widget _buildCoinOptionChip(BuildContext context, int coins) {
    final totalCoinsNeeded = coins;
    final discountRupees = coins * CouponController.supercoinValue;

    final isSelected = controller.isSupercoinsApplied.value &&
        controller.selectedCoinsPerSlot.value == coins;
    final isEnoughCoins = controller.totalSupercoins.value >= totalCoinsNeeded;

    return GestureDetector(
      onTap: () {
        if (isSelected) {
          controller.removeSupercoins();
        } else {
          controller.applySupercoins(coins);
        }
        _recalculateAmount();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? Colors.deepPurpleAccent.withOpacity(0.1)
              : Theme.of(context).colorScheme.surfaceContainer,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? Colors.deepPurpleAccent
                : (isEnoughCoins ? Colors.grey.shade600 : Colors.red.shade400),
            width: 2,
          ),
        ),
        child: Column(
          children: [
            Text(
              '$coins Supercoins',
              style: CustomTextStyle.bodyMedium(context).copyWith(
                fontWeight: FontWeight.bold,
                color: isSelected
                    ? Colors.deepPurpleAccent
                    : (isEnoughCoins
                        ? Theme.of(context).colorScheme.onSurface
                        : Colors.red.shade400),
                fontFamily: 'Poppins',
              ),
            ),
            Text(
              '(-₹${discountRupees.toStringAsFixed(2)})',
              style: CustomTextStyle.bodyMedium(context).copyWith(
                fontWeight: FontWeight.w600,
                color: isSelected ? Colors.green.shade600 : Colors.green,
                fontFamily: 'Poppins',
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Total: ${totalCoinsNeeded} coins',
              style: CustomTextStyle.bodySmall(context).copyWith(
                color:
                    isEnoughCoins ? Colors.grey.shade600 : Colors.red.shade400,
                fontFamily: 'Poppins',
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==================== UI BUILD METHODS ====================

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _checkConnectivity(),
      initialData: true,
      builder: (context, snapshot) {
        final isOnline = snapshot.data ?? true;

        if (!isOnline) {
          return _buildOfflineUI();
        }

        return _buildPageScreenUI(context);
      },
    );
  }

  Future<bool> _checkConnectivity() async {
    try {
      final result = await Connectivity().checkConnectivity();
      return result != ConnectivityResult.none;
    } catch (e) {
      return true;
    }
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
                    fontFamily: 'Poppins',
                  ),
            ),
            const SizedBox(height: 10),
            Text('Please check your network settings',
                style: Theme.of(context).textTheme.bodyLarge!.copyWith(
                      color: Theme.of(context).colorScheme.tertiary,
                      fontFamily: 'Poppins',
                    )),
            const SizedBox(height: 20),
            FilledButton.icon(
              icon: const Icon(Icons.refresh),
              label: const Text('Retry Connection',
                  style: TextStyle(fontFamily: 'Poppins')),
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.tertiary,
                foregroundColor: Theme.of(context).colorScheme.onTertiary,
                textStyle: const TextStyle(fontFamily: 'Poppins'),
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
              onPressed: () async {
                final result = await Connectivity().checkConnectivity();
                if (result != ConnectivityResult.none) {
                  setState(() {
                    isLoading = true;
                    controller.pricePerHour.value =
                        double.parse(widget.pricePerHour);
                    controller.slots.value = widget.slotList.length;
                    getUserType();
                    isLoading = false;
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
    double totalHours = controller.slots.value * 0.5;
    double slotPrice = controller.pricePerHour.value;
    double platformFee = controller.platformFee.value;
    double subtotal = controller.total.value;
    double couponDiscount = controller.getCouponDiscount();
    double supercoinDiscount = controller.getSupercoinDiscountValue();
    double totalDiscount = calculateTotalDiscount();
    double finalTotal = calculateFinalTotal();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.tertiary3,
        leading: BackButtonWidget(
          color: Colors.white,
        ),
        title: Text(
          'Payment Page',
          style: CustomTextStyle.titleMedium(context).copyWith(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 20,
            fontFamily: 'Poppins',
          ),
        ),
      ),
      body: isLoading
          ? const LoadingProgressIndicator()
          : Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    child: Padding(
                      padding: const EdgeInsets.all(13.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Card(
                            color: ThemeHandler.aprimaryColorWithAlpha(context),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Row(
                                    children: [
                                      widget.imageUrl == "null"
                                          ? const CircleAvatar(radius: 25)
                                          : CircleAvatar(
                                              radius: 25,
                                              backgroundImage:
                                                  NetworkImage(widget.imageUrl),
                                            ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              "${widget.tName}, ${widget.tLocation}",
                                              style: CustomTextStyle.bodyMedium(
                                                      context)
                                                  .copyWith(
                                                fontFamily: 'Poppins',
                                                fontWeight: FontWeight.bold,
                                                color: Theme.of(context)
                                                    .colorScheme
                                                    .onSurface,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              widget.selectedDate,
                                              style: CustomTextStyle.bodySmall(
                                                      context)
                                                  .copyWith(
                                                fontFamily: 'Poppins',
                                                fontWeight: FontWeight.bold,
                                                color: AppColors.gray,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  ListTile(
                                    leading: Text(
                                      'Total Hour',
                                      style: CustomTextStyle.bodyMedium(context)
                                          .copyWith(
                                        fontWeight: FontWeight.bold,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface,
                                        fontFamily: 'Poppins',
                                      ),
                                    ),
                                    trailing: Text(
                                      "${totalHours.toStringAsFixed(1)} Hour${totalHours > 1 ? 's' : ''}",
                                      style: CustomTextStyle.bodyMedium(context)
                                          .copyWith(
                                        fontWeight: FontWeight.bold,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface,
                                        fontFamily: 'Poppins',
                                      ),
                                    ),
                                  ),
                                  ListTile(
                                    leading: Text(
                                      'Slot Price',
                                      style: CustomTextStyle.bodyMedium(context)
                                          .copyWith(
                                        fontFamily: 'Poppins',
                                        fontWeight: FontWeight.bold,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface,
                                      ),
                                    ),
                                    trailing: Text(
                                      "₹${slotPrice.toStringAsFixed(2)}",
                                      style: CustomTextStyle.bodyMedium(context)
                                          .copyWith(
                                        fontWeight: FontWeight.bold,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface,
                                      ),
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.only(
                                        left: 15, right: 25),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          'Platform fee',
                                          style: CustomTextStyle.bodyMedium(
                                                  context)
                                              .copyWith(
                                            fontFamily: 'Poppins',
                                            fontWeight: FontWeight.bold,
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onSurface,
                                          ),
                                        ),
                                        Text(
                                          '₹${platformFee.toStringAsFixed(2)}',
                                          style: CustomTextStyle.bodyMedium(
                                                  context)
                                              .copyWith(
                                            fontFamily: 'Poppins',
                                            fontWeight: FontWeight.bold,
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onSurface,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (totalDiscount > 0) ...[
                                    const SizedBox(height: 8),
                                    Padding(
                                      padding: const EdgeInsets.only(
                                          left: 15, right: 25),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            'Subtotal',
                                            style: CustomTextStyle.bodyMedium(
                                                    context)
                                                .copyWith(
                                              fontFamily: 'Poppins',
                                              fontWeight: FontWeight.bold,
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .onSurface,
                                            ),
                                          ),
                                          Text(
                                            '₹${subtotal.toStringAsFixed(2)}',
                                            style: CustomTextStyle.bodyMedium(
                                                    context)
                                                .copyWith(
                                              fontFamily: 'Poppins',
                                              fontWeight: FontWeight.bold,
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .onSurface,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                  if (couponDiscount > 0) ...[
                                    const SizedBox(height: 4),
                                    Padding(
                                      padding: const EdgeInsets.only(
                                          left: 15, right: 25),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Row(
                                            children: [
                                              Icon(Icons.discount,
                                                  color: Colors.green,
                                                  size: 16),
                                              const SizedBox(width: 4),
                                              Text(
                                                'Coupon Discount',
                                                style:
                                                    CustomTextStyle.bodyMedium(
                                                            context)
                                                        .copyWith(
                                                  fontFamily: 'Poppins',
                                                  fontWeight: FontWeight.bold,
                                                  color: Colors.green[700],
                                                ),
                                              ),
                                            ],
                                          ),
                                          Text(
                                            '-₹${couponDiscount.toStringAsFixed(2)}',
                                            style: CustomTextStyle.bodyMedium(
                                                    context)
                                                .copyWith(
                                              fontFamily: 'Poppins',
                                              fontWeight: FontWeight.bold,
                                              color: Colors.orange[700],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                  if (supercoinDiscount > 0) ...[
                                    const SizedBox(height: 4),
                                    Padding(
                                      padding: const EdgeInsets.only(
                                          left: 15, right: 25),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Row(
                                            children: [
                                              Icon(Icons.stars,
                                                  color: Colors.orange,
                                                  size: 16),
                                              const SizedBox(width: 4),
                                              Text(
                                                'Supercoin Discount',
                                                style:
                                                    CustomTextStyle.bodyMedium(
                                                            context)
                                                        .copyWith(
                                                  fontFamily: 'Poppins',
                                                  fontWeight: FontWeight.bold,
                                                  color: Colors.orange[700],
                                                ),
                                              ),
                                            ],
                                          ),
                                          Text(
                                            '-₹${supercoinDiscount.toStringAsFixed(2)}',
                                            style: CustomTextStyle.bodyMedium(
                                                    context)
                                                .copyWith(
                                              fontFamily: 'Poppins',
                                              fontWeight: FontWeight.bold,
                                              color: Colors.orange[700],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 8),
                                  const Divider(color: Colors.black),
                                  ListTile(
                                    leading: Text(
                                      'Total',
                                      style: CustomTextStyle.bodyMedium(context)
                                          .copyWith(
                                        fontWeight: FontWeight.bold,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .primary,
                                        fontFamily: 'Poppins',
                                      ),
                                    ),
                                    trailing: Text(
                                      '₹${finalTotal.toStringAsFixed(2)}',
                                      style: CustomTextStyle.bodyLarge(context)
                                          .copyWith(
                                        fontWeight: FontWeight.bold,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .primary,
                                        fontFamily: 'Poppins',
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 5),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'APPLY COUPON',
                                style: CustomTextStyle.bodyMedium(context)
                                    .copyWith(
                                  fontWeight: FontWeight.bold,
                                  color:
                                      Theme.of(context).colorScheme.onSurface,
                                  fontFamily: 'Poppins',
                                ),
                              ),
                              SizedBox(
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0XFF8400D8),
                                  ),
                                  onPressed: () async {
                                    debugPrint(
                                        "🎫 Opening coupon selection screen");
                                    var selectedCoupon = await Get.to(
                                        () => const CouponSelectionScreen());

                                    if (selectedCoupon != null) {
                                      debugPrint(
                                          "✅ Coupon selected: ${selectedCoupon.couponCode}");
                                      Get.snackbar('Coupon Selected',
                                          'Code: ${selectedCoupon.couponCode}');

                                      _recalculateAmount();
                                    } else {
                                      debugPrint(
                                          "ℹ️ No coupon selected or coupon removed");
                                      _recalculateAmount();
                                    }
                                  },
                                  child: Text(
                                    'Add Coupon',
                                    style: CustomTextStyle.bodyMedium(context)
                                        .copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                      fontFamily: 'Poppins',
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Obx(
                            () => controller.selectedCoupons.isNotEmpty
                                ? Column(
                                    children: [
                                      Text(
                                        'Selected Coupons:',
                                        style:
                                            CustomTextStyle.bodyMedium(context)
                                                .copyWith(
                                          fontWeight: FontWeight.bold,
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onSurface,
                                          fontFamily: 'Poppins',
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                    ],
                                  )
                                : const SizedBox(),
                          ),
                          Text(
                            'Payment Option',
                            style:
                                CustomTextStyle.titleMedium(context).copyWith(
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).colorScheme.onSurface,
                              fontFamily: 'Poppins',
                            ),
                          ),
                          Obx(() {
                            bool isOfflineMode = (userType == "Admin" ||
                                userType == "Owner" ||
                                userType == "Manager");
                            return Column(
                              children: [
                                const SizedBox(height: 8),
                                if (!isOfflineMode) ...[
                                  _buildPaymentOption(
                                    'Advance',
                                    getDisplayAmount(
                                      'Advance',
                                      controller.isSupercoinsApplied.value,
                                    ).toStringAsFixed(2),
                                  ),
                                ],
                                const SizedBox(height: 12),
                                _buildPaymentOption(
                                    "Full",
                                    getDisplayAmount(
                                            "Full",
                                            controller
                                                .isSupercoinsApplied.value)
                                        .toStringAsFixed(2)),
                                const SizedBox(height: 10),
                              ],
                            );
                          }),
                          const SizedBox(height: 3),
                          Obx(() {
                            bool isSlotEligible = controller.slots.value >= 1;
                            int appliedCoins = controller.getCoinsToDeduct();
                            double coinsDiscount =
                                controller.getSupercoinDiscountValue();

                            String infoMessage;
                            Color infoColor;

                            if (!isSlotEligible) {
                              infoMessage =
                                  "Select at least 1 slot to apply Supercoins.";
                              infoColor = Colors.red;
                            } else if (coinsDiscount > 0) {
                              infoMessage =
                                  "Applied $appliedCoins coins (₹${coinsDiscount.toStringAsFixed(2)} discount)";
                              infoColor = Colors.green;
                            } else {
                              infoMessage =
                                  "Available: ${controller.totalSupercoins.value} coins (1 coin = ₹${CouponController.supercoinValue.toStringAsFixed(2)})";
                              infoColor = Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withOpacity(0.7);
                            }

                            return Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: ThemeHandler.aprimaryColorWithAlpha(
                                    context),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .primary
                                      .withOpacity(0.3),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'Supercoins Discount',
                                        style:
                                            CustomTextStyle.titleMedium(context)
                                                .copyWith(
                                          fontWeight: FontWeight.bold,
                                          fontFamily: 'Poppins',
                                        ),
                                      ),
                                      IconButton(
                                        icon:
                                            Icon(Icons.info_outline, size: 20),
                                        onPressed: _showSupercoinInfo,
                                        tooltip: 'Learn about Supercoins',
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Container(
                                    padding: const EdgeInsets.all(12.0),
                                    decoration: BoxDecoration(
                                      color:
                                          ThemeHandler.aprimaryColorWithAlpha(
                                              context),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .primary
                                            .withOpacity(0.3),
                                      ),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              'Available Supercoins:',
                                              style: CustomTextStyle.bodyMedium(
                                                      context)
                                                  .copyWith(
                                                fontFamily: 'Poppins',
                                                color: Theme.of(context)
                                                    .colorScheme
                                                    .onSurface,
                                              ),
                                            ),
                                            Text(
                                              '${controller.totalSupercoins.value} coins',
                                              style: CustomTextStyle.bodyMedium(
                                                      context)
                                                  .copyWith(
                                                fontFamily: 'Poppins',
                                                fontWeight: FontWeight.bold,
                                                color: Theme.of(context)
                                                    .colorScheme
                                                    .primary,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '(1 coin = ₹${CouponController.supercoinValue.toStringAsFixed(2)})',
                                          style:
                                              CustomTextStyle.bodySmall(context)
                                                  .copyWith(
                                            fontFamily: 'Poppins',
                                            color: Colors.grey[600],
                                          ),
                                        ),
                                        const SizedBox(height: 16),
                                        Text(
                                          'Select Supercoins to apply ',
                                          style: CustomTextStyle.bodyMedium(
                                                  context)
                                              .copyWith(
                                            fontFamily: 'Poppins',
                                            fontWeight: FontWeight.w600,
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onSurface,
                                          ),
                                        ),
                                        const SizedBox(height: 10),
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceEvenly,
                                          children: [
                                            _buildCoinOptionChip(context, 2),
                                            _buildCoinOptionChip(context, 4),
                                          ],
                                        ),
                                        if (coinsDiscount > 0) ...[
                                          const SizedBox(height: 16),
                                          const Divider(),
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Text(
                                                'Discount Applied:',
                                                style:
                                                    CustomTextStyle.bodyMedium(
                                                            context)
                                                        .copyWith(
                                                  fontWeight: FontWeight.bold,
                                                  color: Colors.green[700],
                                                ),
                                              ),
                                              Text(
                                                '- ₹${coinsDiscount.toStringAsFixed(2)} (${appliedCoins} coins)',
                                                style:
                                                    CustomTextStyle.bodyMedium(
                                                            context)
                                                        .copyWith(
                                                  fontWeight: FontWeight.bold,
                                                  color: Colors.green[700],
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 8),
                                          Center(
                                            child: TextButton(
                                              onPressed:
                                                  controller.removeSupercoins,
                                              child: Text(
                                                'Remove Discount',
                                                style: TextStyle(
                                                    color: Colors.red),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                ],
                              ),
                            );
                          }),
                          const SizedBox(height: 15),
                          Container(
                            padding: const EdgeInsets.all(16.0),
                            decoration: BoxDecoration(
                              color:
                                  ThemeHandler.aprimaryColorWithAlpha(context),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: Theme.of(context)
                                    .colorScheme
                                    .primary
                                    .withOpacity(0.3),
                                width: 1,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      FluentIcons.info_24_regular,
                                      color:
                                          Theme.of(context).colorScheme.primary,
                                      size: 20,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      "Cancellation Policy",
                                      style: CustomTextStyle.titleSmall(context)
                                          .copyWith(
                                        fontWeight: FontWeight.bold,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .primary,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                _buildPolicyRow(context, "More than 4 hours:",
                                    "100% refund"),
                                const SizedBox(height: 6),
                                _buildPolicyRow(context, "1 - 4 hours before:",
                                    "45% refund"),
                                const SizedBox(height: 6),
                                _buildPolicyRow(context, "0 - 1 hours before:",
                                    "0% refund"),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
      persistentFooterButtons: [
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0XFF8400D8),
            ),
            onPressed: () {
              _debugCompletePaymentFlow();
              debugPrint("🎯 Payment button pressed");
              debugPrint("💳 Selected option: $_selectedOption");
              debugPrint("💰 Amount to pay: $amount");
              debugPrint("👤 User type: $userType");
              debugPrint("📧 User email: $userEmail");
              debugPrint(
                  "🎯 Supercoins applied: ${controller.isSupercoinsApplied.value}");

              debugPrint(">>>> CASHFREE PAYMENT AMOUNT: $amount <<<<");

              bool isAdmin = userType == "Admin";
              bool isOwner = userType == "Owner";
              bool isManager = userType == "Manager";

              debugPrint("🔍 User Type Analysis:");
              debugPrint("   - Is Admin: $isAdmin");
              debugPrint("   - Is Owner: $isOwner");
              debugPrint("   - Is Manager: $isManager");

              if (isAdmin || isOwner || isManager) {
                debugPrint("🔧 Processing offline payment for $userType");
                _handleOfflinePayment();
              } else {
                debugPrint("🌐 Processing online payment for User");
                initiatePayment();
              }
            },
            child: Text(
              userType == "User" ? "Pay" : "Complete Booking",
              style: CustomTextStyle.bodyMedium(context).copyWith(
                fontWeight: FontWeight.bold,
                color: AppColors.white,
                fontFamily: 'Poppins',
                fontSize: 18,
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _showSupercoinInfo() {
    Get.dialog(
      AlertDialog(
        title: Row(
          children: [
            Icon(Icons.info_outline,
                color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 8),
            Text(
              'About Supercoins',
              style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildInfoRow('• 2 Supercoins = ₹1'),
            const SizedBox(height: 8),
            _buildInfoRow('• Earn 20 coins per booking'),
            const SizedBox(height: 8),
            _buildInfoRow('• Minimum 1 hour booking required'),
            const SizedBox(height: 8),
            _buildInfoRow('• Get instant discount on payment'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text('Got it!'),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String text) {
    return Text(
      text,
      style: TextStyle(
          fontSize: 14,
          height: 1.5,
          color: Theme.of(context).colorScheme.onSurface),
    );
  }

  Widget _buildPaymentOption(String label, String displayAmount) {
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedOption = label;
          isAdvance = label == "Advance";
          isFull = label == "Full";
        });

        _recalculateAmount();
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
              label == "Full" ? "Full payment" : "Advance",
              style: CustomTextStyle.titleSmall(context).copyWith(
                color: Theme.of(context).colorScheme.onSurface,
                fontWeight: FontWeight.bold,
              ),
            ),
            Row(
              children: [
                Text(
                  "₹$displayAmount",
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

  Widget couponCardComponent(Coupon currentCoupon) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4.0, vertical: 4.0),
      child: Container(
        width: 220,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Color(0XFF8400D8)),
          color: Theme.of(context).colorScheme.surface,
          boxShadow: [
            BoxShadow(
              color: Theme.of(context).colorScheme.shadow.withOpacity(0.1),
              spreadRadius: 1,
              blurRadius: 6,
              offset: const Offset(0, 2),
            )
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () {
                debugPrint("🗑️ Removing coupon: ${currentCoupon.couponCode}");
                controller.removeCoupon(currentCoupon);
                _recalculateAmount();
              },
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'PRE BOOK OFFER',
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            currentCoupon.type == "Flat"
                                ? 'Flat ₹${currentCoupon.discount.toStringAsFixed(2)} OFF'
                                : 'Flat ${currentCoupon.discount.toStringAsFixed(0)}% OFF',
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color:
                                      Theme.of(context).colorScheme.onSurface,
                                ),
                          ),
                          const SizedBox(height: 3),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                "Applied",
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall!
                                    .copyWith(
                                      fontWeight: FontWeight.bold,
                                      color:
                                          Theme.of(context).colorScheme.primary,
                                    ),
                              ),
                              Icon(
                                Icons.discount_rounded,
                                size: 30,
                                color: Theme.of(context).colorScheme.primary,
                              )
                            ],
                          )
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _buildPolicyRow extends StatelessWidget {
  final String condition;
  final String refund;
  final BuildContext context;
  const _buildPolicyRow(
    this.context,
    this.condition,
    this.refund,
  );

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          Icons.check_circle_outline,
          color: Colors.green.shade600,
          size: 18,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: RichText(
            text: TextSpan(
              style: CustomTextStyle.bodyMedium(context).copyWith(
                color: Theme.of(context).colorScheme.onSurface,
              ),
              children: [
                TextSpan(
                  text: "$condition ",
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                TextSpan(
                  text: refund,
                ),
              ],
            ),
          ),
        ),
      ],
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
