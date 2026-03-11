// ignore_for_file: deprecated_member_use

import 'dart:async';
import 'dart:convert';
import 'package:turf/components/loading_progress_indicator.dart';
import 'package:turf/components/network_check/network_status_helper.dart';
import 'package:turf/components/network_check/network_widget.dart';
import 'package:turf/theme/app_color.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:http/http.dart' as http;
import 'package:turf/theme/app_text_theme.dart';
import 'package:turf/widgets/back_button.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_cashfree_pg_sdk/api/cfpayment/cfwebcheckoutpayment.dart';
import 'package:flutter_cashfree_pg_sdk/api/cfpaymentgateway/cfpaymentgatewayservice.dart';
import 'package:flutter_cashfree_pg_sdk/api/cfsession/cfsession.dart';
import 'package:flutter_cashfree_pg_sdk/utils/cfenums.dart';
import 'package:intl/intl.dart';

class BookingDetailScreen extends StatefulWidget {
  final Map<String, dynamic> booking;

  const BookingDetailScreen({super.key, required this.booking});

  @override
  State<BookingDetailScreen> createState() => _BookingDetailScreenState();
}

class _BookingDetailScreenState extends State<BookingDetailScreen> {
  bool _isProcessing = false;
  final currentUser = FirebaseAuth.instance.currentUser!;
  double pendingAmount = 0.0;
  double paidAmount = 0.0; // Use this for refund calculations
  bool isWithin48HourCutoff = false;
  bool isBookingTimePassed = false;
  bool isBookingSlotCompleted = false;
  final TextEditingController _refundAmountController = TextEditingController();
  final TextEditingController _refundNoteController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _calculateAmounts();
    _checkBookingTimeCutoff();
    _checkIfBookingTimePassed();
    _checkIfBookingSlotCompleted();

    // Debug logging
    print('=== REFUND DEBUG INFO ===');
    print('Booking Status: ${widget.booking["status"]}');
    print('Paid Amount: $paidAmount');
    print('Is Booking Time Passed: $isBookingTimePassed');
    print('Refund Status: ${widget.booking["refund_status"]}');
    print('========================');

    _updateRefundController();
  }

  @override
  void dispose() {
    _refundAmountController.dispose();
    _refundNoteController.dispose();
    super.dispose();
  }

  void _updateRefundController() {
    final potentialRefund = widget.booking['potential_refund_amount'];
    // Use the safely-parsed paidAmount from _calculateAmounts
    if (widget.booking['status'] == 'Cancelled' && potentialRefund != null) {
      _refundAmountController.text =
          (potentialRefund as num).toStringAsFixed(2);
    } else {
      _refundAmountController.text = paidAmount.toStringAsFixed(2);
    }
    _refundNoteController.text =
        'Refund for booking ${widget.booking['id'] ?? ''}';
  }

  // This function checks for the 48-hour *warning*
  void _checkBookingTimeCutoff() {
    // We use _getBookingStartTime to be precise
    final DateTime eventStartTime = _getBookingStartTime();
    final DateTime currentTime = DateTime.now();
    final difference = eventStartTime.difference(currentTime);

    setState(() {
      isWithin48HourCutoff = difference.inHours <= 48;
    });
  }

  // --- CORRECTED FUNCTION ---
  void _checkIfBookingTimePassed() {
    final DateTime eventStartTime = _getBookingStartTime();
    final DateTime currentTime = DateTime.now();

    // Set true if current time is AT or AFTER the event start time
    setState(() {
      isBookingTimePassed = !currentTime.isBefore(eventStartTime);
    });
  }

  // --- Robust helper to parse time strings ---
  DateTime? _parseSlotTime(String? timeStr, DateTime bookingDate) {
    if (timeStr == null) return null;
    try {
      String T = timeStr.replaceAll(' ', '').toUpperCase();
      bool isPM = T.contains('PM');
      T = T
          .replaceAll('AM', '')
          .replaceAll('PM', ''); // "1:30" or "9:00" or "21:00"

      final timeParts = T.split(':');
      if (timeParts.length < 2) return null; // Invalid format

      int hour = int.parse(timeParts[0]);
      int minute = int.parse(timeParts[1]);

      if (isPM && hour != 12) {
        hour += 12;
      }
      if (!isPM && hour == 12) {
        // Handle 12:XX AM (midnight)
        hour = 0;
      }

      return DateTime(
        bookingDate.year,
        bookingDate.month,
        bookingDate.day,
        hour,
        minute,
      );
    } catch (e) {
      print('Error parsing slot time ($timeStr): $e');
      return null;
    }
  }

  // --- Helper to get the full time range ---
  Map<String, DateTime?> _getBookingTimeRange() {
    final bookingDate = (widget.booking['date'] as Timestamp).toDate();
    // This relies on 'booked_slots' being passed from the previous screen
    final bookedSlots = widget.booking['booked_slots'] as List<dynamic>?;

    DateTime earliestStartTime = DateTime(2099, 12, 31);
    DateTime latestEndTime = DateTime(1970);

    if (bookedSlots == null || bookedSlots.isEmpty) {
      return {'start': null, 'end': null};
    }

    for (final slot in bookedSlots) {
      final startTime =
          _parseSlotTime(slot['start_time'] as String?, bookingDate);
      final endTime = _parseSlotTime(slot['end_time'] as String?, bookingDate);

      if (startTime != null && startTime.isBefore(earliestStartTime)) {
        earliestStartTime = startTime;
      }
      if (endTime != null && endTime.isAfter(latestEndTime)) {
        latestEndTime = endTime;
      }
    }

    if (earliestStartTime.year == 2099) {
      // No valid start time found
      return {'start': null, 'end': null};
    }

    return {'start': earliestStartTime, 'end': latestEndTime};
  }

  // --- UPDATED to use new helper ---
  void _checkIfBookingSlotCompleted() {
    final timeRange = _getBookingTimeRange();
    final latestEndTime = timeRange['end'];

    if (latestEndTime == null) {
      setState(() {
        isBookingSlotCompleted = false;
      });
      return;
    }

    final currentTime = DateTime.now();
    setState(() {
      isBookingSlotCompleted = currentTime.isAfter(latestEndTime);
    });
  }

  void _calculateAmounts() {
    try {
      final totalRaw = widget.booking['total_price'];
      final paidRaw = widget.booking['paid_amount'];

      // Safely convert to double whether the input is num or string
      final total = totalRaw is num
          ? totalRaw.toDouble()
          : double.tryParse(totalRaw.toString()) ?? 0.0;
      final paid = paidRaw is num
          ? paidRaw.toDouble()
          : double.tryParse(paidRaw.toString()) ?? 0.0;

      setState(() {
        pendingAmount = total - paid;
        paidAmount = paid; // Store the safely parsed paid amount
        debugPrint('Pending Amount: $pendingAmount');
        debugPrint('Paid Amount: $paidAmount');
      });
    } catch (e) {
      print('Error calculating amounts: $e');
    }
  }

  // --- UPDATED to use new helper ---
  DateTime _getBookingStartTime() {
    final bookingDate = (widget.booking['date'] as Timestamp).toDate();
    final timeRange = _getBookingTimeRange();
    final startTime = timeRange['start'];

    if (startTime == null) {
      debugPrint(
          "⚠️ _getBookingStartTime: No valid slot times found, defaulting to start of day.");
      return DateTime(bookingDate.year, bookingDate.month, bookingDate.day);
    }

    debugPrint(
        "✅ _getBookingStartTime: Earliest booking time found: $startTime");
    return startTime;
  }

  final String cloudFunctionUrl =
      'https://us-central1-turf.cloudfunctions.net/createOrderToken';

  Future<void> _updateBookingStatus() async {
    try {
      await FirebaseFirestore.instance
          .collection('Bookings-History')
          .doc(widget.booking['id'])
          .update({
        'status': 'Confirmed',
        'is_advance': false,
        'payment_status': 'Paid',
        'paid_amount': widget.booking['total_price'],
        'pending_amount': 0.0,
        'updated_at': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to update booking: ${e.toString()}');
    }
  }

  Map<String, dynamic> _calculateRefundAtCancellation(
      {DateTime? cancellationTime}) {
    // Use provided cancellation time, or current time if cancelling now
    final DateTime cancelTime = cancellationTime ?? DateTime.now();
    final DateTime eventStartTime = _getBookingStartTime();

    print("===========================================");
    print("🔍 DEBUG: _calculateRefundAtCancellation CALLED");
    print("  [1] Cancellation Time: $cancelTime");
    print("  [2] Booking Start:     $eventStartTime");

    // Calculate duration from cancellation time to booking start
    final Duration difference = eventStartTime.difference(cancelTime);
    print("  [3] Raw Duration:      $difference");

    // Calculate total minutes for precise calculation
    final int totalMinutes = difference.inMinutes;
    final double totalHoursPrecise = totalMinutes / 60.0;
    final int totalHours = totalMinutes ~/ 60;
    final int remainingMinutes = totalMinutes % 60;

    print("  [4] Total Minutes:     $totalMinutes");
    print("  [5] Total Hours:       ${totalHoursPrecise.toStringAsFixed(2)}");
    print("  [6] Paid Amount:       $paidAmount");
    print("-------------------------------------------");

    double calculatedRefund = 0.0;
    double refundPercentage = 0.0;
    String policyApplied = "No refund applicable.";
    String timeBracket = "";

    // Apply refund policy based on MINUTES until booking
    if (difference.isNegative) {
      // Booking time has already passed at cancellation
      calculatedRefund = 0.0;
      refundPercentage = 0.0;
      policyApplied = "Booking time has passed - No refund";
      timeBracket = "Booking time passed";
      print("  [7] POLICY HIT: Booking time has passed");
    } else if (totalMinutes >= 240) {
      // 4 hours = 240 minutes
      // More than or equal to 4 hours before booking
      calculatedRefund = paidAmount * 1.00; // 100%
      refundPercentage = 1.00;
      policyApplied = "100% refund (Cancel 4+ hours before)";
      timeBracket = "4+ hours before";
      print("  [7] POLICY HIT: >= 4 hours. ($totalMinutes >= 240 minutes)");
    } else if (totalMinutes >= 60) {
      // 1 hour = 60 minutes
      // 1 - 3 hours before booking (60-239 minutes)
      calculatedRefund = paidAmount * 0.45; // 45%
      refundPercentage = 0.45;
      policyApplied = "45% refund (Cancel 1-3 hours before)";
      timeBracket = "1-3 hours before";
      print("  [7] POLICY HIT: 1-3 hours. ($totalMinutes >= 60 minutes)");
    } else if (totalMinutes > 0) {
      // Less than 1 hour before booking (1-59 minutes)
      calculatedRefund = 0.0; // 0%
      refundPercentage = 0.0;
      policyApplied = "0% refund (Cancel less than 1 hour before)";
      timeBracket = "Less than 1 hour before";
      print("  [7] POLICY HIT: < 1 hour. ($totalMinutes < 60 minutes)");
    } else {
      // Edge case: exactly at booking time
      calculatedRefund = 0.0;
      refundPercentage = 0.0;
      policyApplied = "No refund - Booking time has passed";
      timeBracket = "Booking time passed";
      print("  [7] POLICY HIT: Exactly at booking time");
    }

    print("-------------------------------------------");
    print("  [8] Policy Applied:    $policyApplied");
    print(
        "  [9] Refund Percentage: ${(refundPercentage * 100).toStringAsFixed(0)}%");
    print("  [10] FINAL REFUND:     $calculatedRefund");
    print("===========================================");

    return {
      'amount': calculatedRefund,
      'message': policyApplied,
      'percentage': refundPercentage,
      'time_bracket': timeBracket,
      'hours_until_booking': totalHours,
      'minutes_until_booking': totalMinutes,
      'remaining_minutes': remainingMinutes,
      'is_past_booking': difference.isNegative,
      'detailed_timing': '${totalHours}h ${remainingMinutes}m until booking',
      'total_minutes_precise': totalMinutes,
      'cancellation_time': cancelTime,
      'booking_start_time': eventStartTime,
    };
  }

// ============ Updated: Handle Cancel Booking ============
  void _handleCancelBooking() async {
    // Calculate refund based on CURRENT TIME (time of cancellation)
    final refundInfo = _calculateRefundAtCancellation();
    final double refundAmount = refundInfo['amount'];
    final String policyMessage = refundInfo['message'];
    final String detailedTiming = refundInfo['detailed_timing'];
    final String timeBracket = refundInfo['time_bracket'];
    final int totalMinutes = refundInfo['total_minutes_precise'] ?? 0;

    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: Text(
            'Confirm Cancellation',
            style: CustomTextStyle.bodyMedium(context).copyWith(
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Timing Information
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context)
                      .colorScheme
                      .surfaceContainerHighest
                      .withOpacity(0.3),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Time Until Booking:',
                      style: CustomTextStyle.bodySmall(context).copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      detailedTiming,
                      style: CustomTextStyle.bodyMedium(context).copyWith(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '($timeBracket) - $totalMinutes minutes total',
                      style: CustomTextStyle.bodySmall(context),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              Text(
                'Cancellation Policy:',
                style: CustomTextStyle.titleSmall(context).copyWith(
                  fontWeight: FontWeight.bold,
                  color:
                      Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
                ),
              ),
              const SizedBox(height: 8),
              _buildPolicyRow(
                  context, '4+ hours (240+ minutes):', '100% refund'),
              _buildPolicyRow(
                  context, '1-3 hours (60-239 minutes):', '45% refund'),
              _buildPolicyRow(context, '0-1 hour (0-59 minutes):', '0% refund'),

              const Divider(height: 24),

              Text(
                'Based on current timing, your refund will be:',
                style: CustomTextStyle.bodyMedium(context).copyWith(
                  color:
                      Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '₹${refundAmount.toStringAsFixed(2)}',
                style: CustomTextStyle.titleLarge(context).copyWith(
                  fontWeight: FontWeight.bold,
                  color: refundAmount > 0
                      ? Colors.green
                      : Theme.of(context).colorScheme.error,
                ),
              ),
              Text(
                policyMessage,
                style: CustomTextStyle.bodySmall(context).copyWith(
                  color:
                      Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              child: const Text('No'),
              onPressed: () => Navigator.of(dialogContext).pop(),
            ),
            ElevatedButton(
              child: const Text('Yes, Cancel'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.error,
                foregroundColor: Theme.of(context).colorScheme.onError,
              ),
              onPressed: () {
                Navigator.of(dialogContext).pop();
                _processCancellation(refundAmount);
              },
            ),
          ],
        );
      },
    );
  }

  Future<void> _processCancellation(double calculatedRefundAmount) async {
    setState(() => _isProcessing = true);
    try {
      // Get the cancellation time
      final DateTime cancellationTime = DateTime.now();

      // Calculate refund info at the moment of cancellation
      final refundInfo = _calculateRefundAtCancellation(
        cancellationTime: cancellationTime,
      );

      // 1. Update Firestore with cancellation details
      await FirebaseFirestore.instance
          .collection('Bookings-History')
          .doc(widget.booking['id'])
          .update({
        'status': 'Cancelled',
        'cancelled_at': FieldValue.serverTimestamp(),
        'updated_at': FieldValue.serverTimestamp(),
        'potential_refund_amount': calculatedRefundAmount,
        'refund_status': 'Not Initiated',
        'refund_note': "Refund for ${refundInfo['message'] ?? 'booking'}",
        'refund_calculation_details': {
          'cancellation_time': cancellationTime.toIso8601String(),
          'booking_start_time':
              refundInfo['booking_start_time'].toIso8601String(),
          'minutes_until_booking': refundInfo['minutes_until_booking'],
          'time_bracket': refundInfo['time_bracket'],
          'refund_percentage': refundInfo['percentage'],
          'paid_amount': paidAmount,
          'refund_amount': calculatedRefundAmount,
        }
      });

      // 2. Release the slots
      await _releaseBookedSlotsForBooking(widget.booking['id']);

      _showSuccessSnackbar(
          'Booking cancelled. You will be returned to the list.');

      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      _showErrorSnackbar('Failed to cancel booking: ${e.toString()}');
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  Future<void> _releaseBookedSlotsForBooking(String bookingId) async {
    try {
      final bookingDoc = await FirebaseFirestore.instance
          .collection('Bookings-History')
          .doc(bookingId)
          .get();
      if (!bookingDoc.exists) return;

      final data = bookingDoc.data() as Map<String, dynamic>;
      final String turfId = data['turf_id']?.toString() ?? '';
      final Timestamp? ts = data['date'] as Timestamp?;
      if (turfId.isEmpty || ts == null) return;

      final DateTime date = ts.toDate();
      final String docId = DateFormat('dd-MM-yyyy').format(date);

      final List<dynamic> bookedSlots = (data['booked_slots'] is List)
          ? List<dynamic>.from(data['booked_slots'])
          : <dynamic>[];
      if (bookedSlots.isEmpty) return;

      final Set<String> timeKeys = bookedSlots
          .map((s) => s is Map
              ? '${s['start_time']?.toString() ?? ''}|${s['end_time']?.toString() ?? ''}'
              : '')
          .where((k) => k.contains('|'))
          .toSet();

      final slotRef = FirebaseFirestore.instance
          .collection('Turfs')
          .doc(turfId)
          .collection('Slots')
          .doc(docId);

      final slotSnap = await slotRef.get();
      if (!slotSnap.exists) return;
      final slotData = slotSnap.data() as Map<String, dynamic>;

      bool anyChanges = false;
      for (final sessionKey in ['Twilight', 'Morning', 'Noon', 'Evening']) {
        if (!slotData.containsKey(sessionKey) || slotData[sessionKey] is! List)
          continue;
        final List<dynamic> sessionSlots =
            List<dynamic>.from(slotData[sessionKey]);
        bool sessionChanged = false;
        for (int i = 0; i < sessionSlots.length; i++) {
          final slot = sessionSlots[i] as Map<dynamic, dynamic>;
          final String key =
              '${slot['start_time']?.toString() ?? ''}|${slot['end_time']?.toString() ?? ''}';
          if (timeKeys.contains(key)) {
            slot['isbooked'] = false;
            slot['booked_by'] = '';
            slot['ishold'] = false;
            slot['ishold_by'] = '';
            sessionSlots[i] = slot;
            sessionChanged = true;
          }
        }
        if (sessionChanged) {
          await slotRef.update({sessionKey: sessionSlots});
          anyChanges = true;
        }
      }

      if (anyChanges) {
        await slotRef.update({'last_updated': FieldValue.serverTimestamp()});
      }
    } catch (e) {
      // Ignore failures for slot release to not block UI
    }
  }

  Future<void> _handlePayment(String? orderId) async {
    setState(() => _isProcessing = true);
    try {
      await _updateBookingStatus();
      _showSuccessSnackbar('Payment processed successfully');
      Navigator.pop(context, true);
    } catch (e) {
      _showErrorSnackbar('Payment failed: ${e.toString()}');
    } finally {
      setState(() => _isProcessing = false);
    }
  }

  Future<String?> getUserPhoneNumber() async {
    try {
      final userSnapshot = await FirebaseFirestore.instance
          .collection('Users')
          .where('email', isEqualTo: currentUser.email)
          .limit(1)
          .get();

      if (userSnapshot.docs.isEmpty) {
        throw Exception('No user found with this email');
      }

      final contactNumber = userSnapshot.docs.first.get('contact_number');
      if (contactNumber == null) {
        throw Exception('Contact number not found');
      }

      return contactNumber.toString();
    } catch (e) {
      _showErrorSnackbar('Failed to fetch contact number: ${e.toString()}');
      return null;
    }
  }

  Future<String?> fetchOrderToken(
      double amount, String customerId, String email, String phone) async {
    try {
      final response = await http.post(
        Uri.parse(cloudFunctionUrl),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "amount": amount,
          "customer_id": customerId,
          "customer_email": email,
          "customer_phone": phone,
        }),
      );

      if (response.statusCode != 200) {
        throw Exception(
            'Server responded with status code: ${response.statusCode}');
      }

      final data = jsonDecode(response.body);
      if (data["payment_session_id"] == null) {
        throw Exception('Payment session ID not received');
      }

      return data["payment_session_id"];
    } catch (e) {
      _showErrorSnackbar('Failed to fetch order token: ${e.toString()}');
      return null;
    }
  }

  Future<void> initiatePayment() async {
    setState(() => _isProcessing = true);
    try {
      // If the display/pending amount is zero or less than or equal to 0.49,
      // show an error and do not call the payment gateway.
      if (pendingAmount <= 0.49) {
        _showErrorSnackbar(
            'Payment failed, invalid payment amount please try again later');
        setState(() => _isProcessing = false);
        return;
      }

      final phoneNumber = await getUserPhoneNumber();
      if (phoneNumber == null) return;

      final sessionId = await fetchOrderToken(
          pendingAmount, currentUser.uid, currentUser.email!, phoneNumber);
      if (sessionId == null) return;

      final session = CFSessionBuilder()
          .setEnvironment(CFEnvironment.PRODUCTION)
          .setOrderId('order_${DateTime.now().millisecondsSinceEpoch}')
          .setPaymentSessionId(sessionId)
          .build();

      final cfWebCheckout =
          CFWebCheckoutPaymentBuilder().setSession(session).build();

      final cfPaymentGateway = CFPaymentGatewayService();

      cfPaymentGateway.setCallback(
        (orderId) {
          _handlePayment(orderId);
        },
        (error, orderId) {
          _showErrorSnackbar('Payment failed: $error');
          setState(() => _isProcessing = false);
        },
      );

      cfPaymentGateway.doPayment(cfWebCheckout);
    } catch (e) {
      _showErrorSnackbar('Payment error: ${e.toString()}');
      setState(() => _isProcessing = false);
    }
  }

  // This function now reads the correct amount from the controller
  Future<void> _initiateRefund() async {
    setState(() => _isProcessing = true);
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw Exception('User not authenticated. Please login again.');
      }

      // Get the cancellation time from Firestore
      final bookingDoc = await FirebaseFirestore.instance
          .collection('Bookings-History')
          .doc(widget.booking['id'])
          .get();

      if (!bookingDoc.exists) {
        throw Exception('Booking not found');
      }

      final bookingData = bookingDoc.data() as Map<String, dynamic>;
      final Timestamp? cancelledAtTimestamp =
          bookingData['cancelled_at'] as Timestamp?;

      if (cancelledAtTimestamp == null) {
        throw Exception('Cancellation time not found');
      }

      // Calculate refund based on the ORIGINAL cancellation time
      final DateTime cancellationTime = cancelledAtTimestamp.toDate();
      final refundInfo = _calculateRefundAtCancellation(
        cancellationTime: cancellationTime,
      );

      final double amountToRefund = refundInfo['amount'];

      if (amountToRefund <= 0) {
        _showErrorSnackbar(
            'No refund amount available based on cancellation policy.');
        setState(() => _isProcessing = false);
        return;
      }

      final idToken = await user.getIdToken();

      // 1. Initiate the refund via Cloud Function
      final response = await http.post(
        Uri.parse('https://us-central1-turf.cloudfunctions.net/initiateRefund'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $idToken',
        },
        body: jsonEncode({
          'orderId': widget.booking['payment_id'],
          'refundAmount': amountToRefund,
          'refundNote':
              'Refund for booking ${widget.booking['id']} - ${refundInfo['message']}',
        }),
      );

      final responseData = jsonDecode(response.body);

      if (response.statusCode != 200) {
        throw Exception(responseData['message'] ?? 'Failed to process refund');
      }

      // 2. Update Firestore document
      await FirebaseFirestore.instance
          .collection('Bookings-History')
          .doc(widget.booking['id'])
          .update({
        'status': 'Refunded',
        'refund_initiated': true,
        'refund_id': responseData['refund_id'],
        'refund_status': responseData['refund_status'],
        'refund_amount': amountToRefund,
        'refund_response': responseData,
        'refund_initiated_at': FieldValue.serverTimestamp(),
        'updated_at': FieldValue.serverTimestamp(),
        'refund_calculation_used': {
          'cancellation_time': cancellationTime.toIso8601String(),
          'minutes_until_booking': refundInfo['minutes_until_booking'],
          'refund_percentage': refundInfo['percentage'],
          'policy_applied': refundInfo['message'],
        }
      });

      _showSuccessSnackbar('Refund initiated successfully!');
      Navigator.pop(context, true);
    } catch (e) {
      _showErrorSnackbar('Refund error: ${e.toString()}');
    } finally {
      setState(() => _isProcessing = false);
    }
  }

  void _showSuccessSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _showErrorSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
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
                  setState(() {});
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPageScreenUI(BuildContext context) {
    final statusColor = _getStatusColor(widget.booking["status"]);
    final statusIcon = _getStatusIcon(widget.booking["status"]);

    // Updated logic for showing pay button:
    // Allow payment if there is a pending amount, regardless of time
    final showPayButton = widget.booking["status"] != "Cancelled" &&
        widget.booking["status"] != "Refunded" &&
        pendingAmount > 0;

    // --- CORRECTED LOGIC ---
    // Show cancel ONLY IF the booking START time has NOT passed
    final showCancelButton = widget.booking["status"] != "Cancelled" &&
        widget.booking["status"] != "Refunded" &&
        !isBookingTimePassed; // <-- Use our corrected variable

    // Use the safe paidAmount variable
    final bool wasPaid = paidAmount > 0;
    final showRefundButton = widget.booking["status"] == "Cancelled";

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: Column(
        children: [
          Expanded(
            child: CustomScrollView(
              slivers: [
                SliverAppBar(
                  backgroundColor: AppColors.tertiary3,
                  expandedHeight: 120,
                  floating: false,
                  pinned: true,
                  flexibleSpace: FlexibleSpaceBar(
                    title: Text(
                      'Booking Details',
                      style: CustomTextStyle.titleMedium(context).copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    background: Container(
                      decoration: const BoxDecoration(
                        color: AppColors.tertiary3,
                      ),
                    ),
                  ),
                  leading: const BackButtonWidget(
                    color: Colors.white,
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      children: [
                        _buildHeaderCard(context, statusColor, statusIcon),
                        const SizedBox(height: 16),
                        _buildPaymentSummaryCard(context),
                        const SizedBox(height: 16),
                        if (widget.booking["status"] == "Refunded" ||
                            widget.booking["status"] ==
                                "Cancelled") // Show for both
                          _buildRefundDetailsCard(context),
                        const SizedBox(height: 16),
                        _buildCustomerDetailsCard(context),
                        const SizedBox(height: 16),

                        // --- CORRECTED LOGIC ---
                        // if (widget.booking["user_booked_slots"] != null &&
                        //     widget.booking["user_booked_slots"].isNotEmpty) ...[
                        //   _buildBookedSlotsCard(context),
                        //   const SizedBox(height: 16),
                        // ],

                        if (widget.booking["special_instructions"] != null &&
                            widget.booking["special_instructions"]
                                .toString()
                                .isNotEmpty) ...[
                          _buildSpecialInstructionsCard(context),
                          const SizedBox(height: 16),
                        ],

                        // --- CORRECTED LOGIC ---
                        // Show the warning card if the booking START time has passed
                        // AND there is no pending payment (if pending payment exists, we show payment UI instead)
                        if (isBookingTimePassed &&
                            !showPayButton && // Add this check
                            widget.booking["status"] != "Cancelled" &&
                            widget.booking["status"] != "Refunded")
                          _buildSlotCompletedWarningCard(context),

                        if (showPayButton &&
                            isBookingTimePassed) // Removed !isBookingSlotCompleted check
                          _buildTimePassedButCanPayCard(context),

                        // Show 48-hour warning only if the cancel button is also visible
                        if (showCancelButton && isWithin48HourCutoff)
                          _buildTimeWarningCard(context),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (showPayButton || showCancelButton || showRefundButton)
            _buildActionButtons(
              context,
              showPayButton: showPayButton,
              showCancelButton: showCancelButton,
              showRefundButton: showRefundButton,
              wasPaid: wasPaid,
            ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: CustomTextStyle.bodySmall(context).copyWith(
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: CustomTextStyle.bodyMedium(context).copyWith(
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPolicyRow(BuildContext context, String timing, String refund) {
    return Row(
      children: [
        Icon(
          Icons.access_time,
          size: 16,
          color: Theme.of(context).colorScheme.primary.withOpacity(0.7),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            timing,
            style: CustomTextStyle.bodyMedium(context).copyWith(
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.8),
            ),
          ),
        ),
        Text(
          refund,
          style: CustomTextStyle.bodyMedium(context).copyWith(
            fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
      ],
    );
  }

// Update the _buildActionButtons method to handle paidAmount = 0 case
  Widget _buildActionButtons(
    BuildContext context, {
    required bool showPayButton,
    required bool showCancelButton,
    required bool showRefundButton,
    required bool wasPaid,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          top: BorderSide(
            color: Theme.of(context).dividerColor,
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          if (showCancelButton)
            Expanded(
              child: OutlinedButton(
                onPressed: _isProcessing ? null : _handleCancelBooking,
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  side: BorderSide(
                    color: Theme.of(context).colorScheme.error,
                  ),
                ),
                child: _isProcessing
                    ? const LoadingProgressIndicator()
                    : Text(
                        'Cancel Booking',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
              ),
            ),
          if (showCancelButton && (showPayButton || showRefundButton))
            const SizedBox(width: 12),
          if (showPayButton)
            Expanded(
              child: ElevatedButton(
                onPressed: _isProcessing ? null : initiatePayment,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: _isProcessing
                    ? const LoadingProgressIndicator()
                    : Text(
                        'Pay ₹${pendingAmount.toStringAsFixed(2)}',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onPrimary,
                        ),
                      ),
              ),
            ),

          // REFUND BUTTON SECTION - Show for all cancelled bookings to display proper messaging
          if (widget.booking["status"] == "Cancelled")
            Expanded(
              child: _buildRefundButtonSection(context),
            ),
        ],
      ),
    );
  }

  Widget _buildRefundButtonSection(BuildContext context) {
    print('=== REFUND BUTTON DEBUG ===');
    print('Paid Amount: $paidAmount');
    print('Is Booking Time Passed: $isBookingTimePassed');
    print('Booking Status: ${widget.booking["status"]}');
    print('Refund Status: ${widget.booking["refund_status"]}');

    // Always show refund information for cancelled bookings
    return FutureBuilder<Map<String, dynamic>>(
      future: _checkRefundEligibility(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return ElevatedButton(
            onPressed: null,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.grey,
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
            child: const LoadingProgressIndicator(),
          );
        }

        final eligibility = snapshot.data ?? {};
        final bool isEligible = eligibility['is_eligible'] ?? false;
        final String message = eligibility['message'] ?? '';
        final double refundAmount = eligibility['refund_amount'] ?? 0.0;

        // Always show the refund button, but with different states
        return Column(
          children: [
            Container(
              width: double.infinity,
              margin: const EdgeInsets.symmetric(horizontal: 10),
              child: ElevatedButton(
                onPressed: () {
                  if (isEligible) {
                    _showRefundConfirmationDialog(context, eligibility);
                  } else {
                    _showRefundNotAvailableDialog(context, message: message);
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                      isEligible ? Colors.blue : Colors.grey.withOpacity(0.5),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: Text(
                  isEligible
                      ? 'Request Refund (₹${refundAmount.toStringAsFixed(2)})'
                      : 'Refund Not Available',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

// Updated method to show refund not available dialog with better messaging
  void _showRefundNotAvailableDialog(BuildContext context,
      {String message = ''}) {
    final DateTime bookingStartTime = _getBookingStartTime();
    final DateTime currentTime = DateTime.now();

    String defaultMessage = 'Refund is not available for this booking. ';

    // Determine the specific reason
    String specificReason = '';

    if (paidAmount <= 0) {
      specificReason = 'No payment was made for this booking.';
    } else if (isBookingTimePassed) {
      specificReason =
          'The booking time has already passed. Refunds are only available for future bookings.';
    } else if (message
        .contains('Booking was cancelled after the booking time had passed')) {
      specificReason =
          'This booking was cancelled after the scheduled booking time had already passed.';
    } else if (message
        .contains('No refund available based on cancellation policy')) {
      specificReason =
          'Based on the cancellation timing, no refund is available per the cancellation policy.';
    } else {
      specificReason = message.isNotEmpty
          ? message
          : 'Please check the cancellation policy for more details.';
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(
              Icons.error_outline,
              color: Theme.of(context).colorScheme.error,
              size: 24,
            ),
            const SizedBox(width: 8),
            Text(
              'Refund Not Available',
              style: TextStyle(
                color: Theme.of(context).colorScheme.error,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              specificReason,
              style: CustomTextStyle.bodyMedium(context),
            ),
            const SizedBox(height: 16),

            // Show timing information (only if booking time is relevant)
            if (paidAmount > 0) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context)
                      .colorScheme
                      .surfaceContainerHighest
                      .withOpacity(0.3),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Booking Details:',
                      style: CustomTextStyle.bodySmall(context).copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _buildInfoRow(
                        context,
                        'Booking Time:',
                        DateFormat('MMM dd, yyyy - hh:mm a')
                            .format(bookingStartTime)),
                    _buildInfoRow(
                        context,
                        'Current Time:',
                        DateFormat('MMM dd, yyyy - hh:mm a')
                            .format(currentTime)),
                    _buildInfoRow(context, 'Paid Amount:',
                        '₹${paidAmount.toStringAsFixed(2)}'),
                    _buildInfoRow(context, 'Status:',
                        'Booking time has ${isBookingTimePassed ? 'passed' : 'not passed'}'),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Cancellation Policy reminder (only if payment was made)
            if (paidAmount > 0) ...[
              Text(
                'Cancellation Policy:',
                style: CustomTextStyle.bodySmall(context).copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              _buildPolicyRow(context, "4+ hours before:", "100% refund"),
              _buildPolicyRow(context, "1-3 hours before:", "45% refund"),
              _buildPolicyRow(context, "0-1 hour before:", "0% refund"),
              const SizedBox(height: 8),
              Text(
                'Refunds are only available for future bookings cancelled within policy timing.',
                style: CustomTextStyle.bodySmall(context).copyWith(
                  color:
                      Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
                ),
              ),
            ] else ...{
              const SizedBox(height: 8),
              Text(
                'Since no payment was made, there is no amount to refund.',
                style: CustomTextStyle.bodySmall(context).copyWith(
                  color:
                      Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
                ),
              ),
            },
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

// Updated eligibility check method
  Future<Map<String, dynamic>> _checkRefundEligibility() async {
    try {
      // First check if paid amount is 0
      if (paidAmount <= 0) {
        return {
          'is_eligible': false,
          'message': 'No payment was made for this booking',
          'refund_amount': 0.0,
        };
      }

      // Then check if booking time has passed (current time check)
      if (isBookingTimePassed) {
        return {
          'is_eligible': false,
          'message': 'Booking time has passed - refund not available',
          'refund_amount': 0.0,
        };
      }

      // Get cancellation time from Firestore
      final bookingDoc = await FirebaseFirestore.instance
          .collection('Bookings-History')
          .doc(widget.booking['id'])
          .get();

      if (!bookingDoc.exists) {
        return {
          'is_eligible': false,
          'message': 'Booking not found',
          'refund_amount': 0.0,
        };
      }

      final bookingData = bookingDoc.data() as Map<String, dynamic>;
      final Timestamp? cancelledAtTimestamp =
          bookingData['cancelled_at'] as Timestamp?;

      if (cancelledAtTimestamp == null) {
        return {
          'is_eligible': false,
          'message': 'Cancellation time not found',
          'refund_amount': 0.0,
        };
      }

      // Calculate refund based on CANCELLATION TIME
      final DateTime cancellationTime = cancelledAtTimestamp.toDate();
      final refundInfo = _calculateRefundAtCancellation(
        cancellationTime: cancellationTime,
      );

      final double calculatedRefund = refundInfo['amount'];
      final bool wasPastBookingAtCancellation = refundInfo['is_past_booking'];
      final String policyMessage = refundInfo['message'];

      if (wasPastBookingAtCancellation) {
        return {
          'is_eligible': false,
          'message': 'Booking was cancelled after the booking time had passed',
          'refund_amount': 0.0,
          'cancellation_time': cancellationTime,
          'policy_message': policyMessage,
        };
      }

      if (calculatedRefund <= 0) {
        return {
          'is_eligible': false,
          'message': 'No refund available based on cancellation policy',
          'refund_amount': 0.0,
          'cancellation_time': cancellationTime,
          'policy_message': policyMessage,
        };
      }

      return {
        'is_eligible': true,
        'message': 'Refund available based on cancellation timing',
        'refund_amount': calculatedRefund,
        'cancellation_time': cancellationTime,
        'policy_message': policyMessage,
        'refund_info': refundInfo,
      };
    } catch (e) {
      return {
        'is_eligible': false,
        'message': 'Error checking refund eligibility',
        'refund_amount': 0.0,
      };
    }
  }

// Updated refund confirmation dialog method
  void _showRefundConfirmationDialog(
      BuildContext context, Map<String, dynamic> eligibility) {
    final double calculatedRefund = eligibility['refund_amount'] ?? 0.0;
    final String policyMessage = eligibility['policy_message'] ?? '';
    final DateTime cancellationTime =
        eligibility['cancellation_time'] ?? DateTime.now();
    final Map<String, dynamic> refundInfo = eligibility['refund_info'] ?? {};

    final int totalMinutes = refundInfo['total_minutes_precise'] ?? 0;
    final int hoursUntilBooking = refundInfo['hours_until_booking'] ?? 0;
    final int remainingMinutes = refundInfo['remaining_minutes'] ?? 0;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          'Confirm Refund Request',
          style: CustomTextStyle.titleMedium(context).copyWith(
            color: Theme.of(context).colorScheme.primary,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Booking Information
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context)
                      .colorScheme
                      .surfaceContainerHighest
                      .withOpacity(0.3),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Booking Details',
                      style: CustomTextStyle.titleSmall(context).copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _buildInfoRow(
                        context, 'Booking ID:', widget.booking['id'] ?? 'N/A'),
                    _buildInfoRow(context, 'Turf Name:',
                        widget.booking['turf_name'] ?? 'N/A'),
                    _buildInfoRow(
                        context,
                        'Booking Date:',
                        DateFormat('MMM dd, yyyy').format(
                          (widget.booking['date'] as Timestamp).toDate(),
                        )),
                    _buildInfoRow(
                        context,
                        'Cancelled At:',
                        DateFormat('MMM dd, yyyy - hh:mm a')
                            .format(cancellationTime)),
                    _buildInfoRow(context, 'Paid Amount:',
                        '₹${paidAmount.toStringAsFixed(2)}'),
                  ],
                ),
              ),

              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 16),

              // Refund Policy
              Text(
                'Cancellation Policy:',
                style: CustomTextStyle.titleSmall(context).copyWith(
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 12),
              _buildPolicyRow(
                  context, "4+ hours (240+ minutes):", "100% refund"),
              const SizedBox(height: 6),
              _buildPolicyRow(
                  context, "1-3 hours (60-239 minutes):", "45% refund"),
              const SizedBox(height: 6),
              _buildPolicyRow(context, "0-1 hour (0-59 minutes):", "0% refund"),

              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 16),

              // Calculated Refund Information
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: Colors.green.withOpacity(0.3),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Time Until Booking (at cancellation):',
                      style: CustomTextStyle.bodyMedium(context).copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '${hoursUntilBooking}h ${remainingMinutes}m (${totalMinutes} minutes total)',
                      style: CustomTextStyle.bodyLarge(context).copyWith(
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Policy Applied:',
                      style: CustomTextStyle.bodyMedium(context).copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      policyMessage,
                      style: CustomTextStyle.bodyMedium(context).copyWith(
                        color: Colors.green,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Divider(),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Refund Amount:',
                          style: CustomTextStyle.titleMedium(context).copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          '₹${calculatedRefund.toStringAsFixed(2)}',
                          style: CustomTextStyle.titleLarge(context).copyWith(
                            fontWeight: FontWeight.bold,
                            color: Colors.green,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${(refundInfo['percentage'] * 100).toStringAsFixed(0)}% of paid amount',
                      style: CustomTextStyle.bodySmall(context).copyWith(
                        color: Colors.green,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Refund Note
              Text(
                'Refund Note:',
                style: CustomTextStyle.bodyMedium(context).copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context)
                      .colorScheme
                      .surfaceContainerHighest
                      .withOpacity(0.3),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Refund for booking ${widget.booking['id'] ?? ''} - $policyMessage',
                  style: CustomTextStyle.bodyMedium(context),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Cancel',
              style: TextStyle(
                color: Theme.of(context).colorScheme.error,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _initiateRefund();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.primary,
            ),
            child: Text(
              'Confirm Refund Request',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderCard(
      BuildContext context, Color statusColor, IconData statusIcon) {
    String statusText = widget.booking["status"] ?? "Unknown";
    if (statusText == "Cancelled" &&
        widget.booking["refund_status"] != null &&
        widget.booking["refund_status"] != "Not Initiated") {
      statusText = widget.booking["refund_status"];
      statusColor = _getStatusColor(statusText);
      statusIcon = _getStatusIcon(statusText);
    } else if (statusText == "Cancelled" &&
        widget.booking['potential_refund_amount'] != null) {
      statusText = "Cancelled";
    }

    // --- NEW LOGIC TO GET AND FORMAT TIME RANGE ---
    final DateTime bookingDate = (widget.booking["date"] as Timestamp).toDate();
    final timeRange = _getBookingTimeRange();
    final earliestSlotTime = timeRange['start'];
    final latestSlotTime = timeRange['end'];

    // Format the date part
    final String dateString = DateFormat('EEEE, MMMM d, y').format(bookingDate);

    final String displayDateTime;
    // Check if we have valid times
    if (earliestSlotTime != null && latestSlotTime != null) {
      final String startTimeString =
          DateFormat('hh:mm a').format(earliestSlotTime);
      final String endTimeString = DateFormat('hh:mm a').format(latestSlotTime);
      displayDateTime = "$dateString ($startTimeString - $endTimeString)";
    } else {
      displayDateTime = dateString; // Default if no slot time found
    }

    // Get cancellation time for header display
    String? cancelledAtHeader;
    if (widget.booking["status"] == "Cancelled" &&
        widget.booking["cancelled_at"] != null) {
      final Timestamp cancelledAt = widget.booking["cancelled_at"];
      cancelledAtHeader =
          DateFormat('MMM dd, yyyy - hh:mm a').format(cancelledAt.toDate());
    }
    // --- END OF NEW LOGIC ---

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    widget.booking["turf_name"] ?? "Turf Booking",
                    style: CustomTextStyle.titleMedium(context).copyWith(
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: statusColor,
                      width: 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(statusIcon, size: 16, color: statusColor),
                      const SizedBox(width: 4),
                      Text(
                        statusText,
                        style: CustomTextStyle.bodySmall(context).copyWith(
                          color: statusColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              displayDateTime,
              style: CustomTextStyle.bodyMedium(context).copyWith(
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
              ),
            ),

            // Show cancellation time in header if cancelled
            if (cancelledAtHeader != null) ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(
                    Icons.cancel,
                    size: 14,
                    color: Colors.red,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Cancelled on $cancelledAtHeader',
                    style: CustomTextStyle.bodySmall(context).copyWith(
                      color: Colors.red,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ],

            const Divider(height: 24),
            if (widget.booking["turf_address"] != null) ...[
              Row(
                children: [
                  Icon(
                    Icons.location_on,
                    size: 20,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.booking['turf_address'] ?? "Address not available",
                      style: CustomTextStyle.bodyMedium(context),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentSummaryCard(BuildContext context) {
    // Safely parse values for display, using 0 as default
    final pricePerHour =
        double.tryParse(widget.booking['price_per_hour']?.toString() ?? '0') ??
            0.0;
    final noOfSlots =
        int.tryParse(widget.booking['no_of_slots']?.toString() ?? '0') ?? 0;
    final totalPrice =
        double.tryParse(widget.booking['total_price']?.toString() ?? '0') ??
            0.0;
    // paidAmount is already a safe double from initState

    // --- NEW LOGIC ADDED ---
    final timeRange = _getBookingTimeRange();
    final earliestSlotTime = timeRange['start'];
    final latestSlotTime = timeRange['end'];

    String displayTimeRange = "Not available";
    if (earliestSlotTime != null && latestSlotTime != null) {
      final String startTimeString =
          DateFormat('hh:mm a').format(earliestSlotTime);
      final String endTimeString = DateFormat('hh:mm a').format(latestSlotTime);
      displayTimeRange = "$startTimeString - $endTimeString";
    }

    // Get cancellation time if booking is cancelled
    String? cancelledAtDisplay;
    if (widget.booking["status"] == "Cancelled" &&
        widget.booking["cancelled_at"] != null) {
      final Timestamp cancelledAt = widget.booking["cancelled_at"];
      cancelledAtDisplay =
          DateFormat('MMM dd, yyyy - hh:mm a').format(cancelledAt.toDate());
    }
    // --- END OF NEW LOGIC ---

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Payment Summary',
              style: CustomTextStyle.titleSmall(context).copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),

            // Slot Timing
            _buildSummaryRow(
              context,
              'Slot Timing',
              displayTimeRange,
            ),

            // Cancelled Timing - Only show if booking is cancelled
            if (cancelledAtDisplay != null) ...[
              const SizedBox(height: 8),
              _buildCancelledTimingRow(context, cancelledAtDisplay),
            ],

            _buildSummaryRow(
              context,
              'Price per Hour',
              '₹${pricePerHour.toStringAsFixed(2)}',
            ),
            _buildSummaryRow(
              context,
              'No. of Slots',
              noOfSlots.toString(),
            ),
            _buildSummaryRow(
              context,
              'Total Amount',
              '₹${totalPrice.toStringAsFixed(2)}',
            ),
            const Divider(height: 24),
            _buildSummaryRow(
              context,
              'Paid Amount',
              '₹${paidAmount.toStringAsFixed(2)}',
              isHighlighted: true,
              highlightColor: Colors.green,
            ),
            _buildSummaryRow(
              context,
              'Pending Amount',
              '₹${pendingAmount.toStringAsFixed(2)}',
              isHighlighted: true,
              highlightColor: pendingAmount > 0 ? Colors.orange : Colors.green,
            ),
            const SizedBox(height: 12),
            if (widget.booking["payment_id"] != null) ...[
              _buildDetailRow(
                context,
                icon: Icons.receipt,
                label: 'Payment ID',
                value: widget.booking['payment_id'],
              ),
            ],
            _buildDetailRow(
              context,
              icon: _getStatusIcon(widget.booking["status"]),
              label: 'Status',
              value: widget.booking["status"] ?? "Unknown",
              valueColor: _getStatusColor(widget.booking["status"]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCancelledTimingRow(BuildContext context, String cancelledTime) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.red.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: Colors.red.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.cancel,
            size: 16,
            color: Colors.red,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Cancelled At',
                  style: CustomTextStyle.bodySmall(context).copyWith(
                    color: Colors.red,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  cancelledTime,
                  style: CustomTextStyle.bodyMedium(context).copyWith(
                    color: Colors.red,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSlotCompletedWarningCard(BuildContext context) {
    return Card(
      color: Colors.red[50],
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: Colors.red.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          children: [
            const Icon(
              Icons.error_outline,
              color: Colors.red,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Booking time has passed. Payment and cancellation are no longer available.',
                style: CustomTextStyle.bodyMedium(context).copyWith(
                  color: Colors.red[800],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimePassedButCanPayCard(BuildContext context) {
    return Card(
      color: Colors.amber[50],
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: Colors.amber.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          children: [
            const Icon(
              Icons.access_time,
              color: Colors.amber,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Booking time has passed',
                    style: CustomTextStyle.bodyMedium(context).copyWith(
                      color: Colors.amber[800],
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Please clear the pending amount.',
                    style: CustomTextStyle.bodySmall(context).copyWith(
                      color: Colors.amber[800],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimeWarningCard(BuildContext context) {
    return Card(
      color: Colors.orange[50],
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: Colors.orange.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          children: [
            const Icon(
              Icons.warning_amber_rounded,
              color: Colors.orange,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Booking is within 48 hours. Please review the cancellation policy before proceeding.',
                style: CustomTextStyle.bodyMedium(context).copyWith(
                  color: Colors.orange[800],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _getStatusColor(String? status) {
    switch (status?.toLowerCase()) {
      case "confirmed":
        return Colors.green;
      case "cancelled":
        return Colors.red;
      case "pending":
        return Colors.amber;
      case "refunded":
        return Colors.blue;
      case "success":
        return Colors.green;
      case "failed":
        return Colors.red;
      case "processing":
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  IconData _getStatusIcon(String? status) {
    switch (status) {
      case "Confirmed":
        return Icons.check_circle;
      case "Cancelled":
        return Icons.cancel;
      case "Pending":
        return Icons.access_time;
      case "Refunded":
        return Icons.currency_exchange;
      case "Processing":
        return Icons.hourglass_top;
      case "Failed":
        return Icons.error;
      case "Success":
        return Icons.check_circle_outline;
      default:
        return Icons.hourglass_empty;
    }
  }

  Widget _buildCustomerDetailsCard(BuildContext context) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Customer Information',
              style: CustomTextStyle.titleSmall(context).copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            _buildDetailRow(
              context,
              icon: Icons.person,
              label: 'User ID',
              value: widget.booking['user_id'] ?? "Not available",
            ),
            if (widget.booking['customer_name'] != null) ...[
              _buildDetailRow(
                context,
                icon: Icons.person_outline,
                label: 'Name',
                value: widget.booking['customer_name'],
              ),
            ],
            if (widget.booking['customer_contact'] != null) ...[
              _buildDetailRow(
                context,
                icon: Icons.phone,
                label: 'Contact',
                value: widget.booking['customer_contact'],
              ),
            ],
            if (widget.booking['customer_email'] != null) ...[
              _buildDetailRow(
                context,
                icon: Icons.email,
                label: 'Email',
                value: widget.booking['customer_email'],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildRefundDetailsCard(BuildContext context) {
    final bookingId = widget.booking['id'];

    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance
          .collection('Bookings-History')
          .doc(bookingId)
          .get(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || !snapshot.data!.exists) {
          return const SizedBox.shrink();
        }

        final data = snapshot.data!.data() as Map<String, dynamic>;
        final refundResponse = data['refund_response'] as Map<String, dynamic>?;

        if (widget.booking["status"] != "Refunded" &&
            widget.booking["status"] != "Cancelled") {
          return const SizedBox.shrink();
        }

        // Show this card if a refund has been processed OR if it's cancelled and awaiting refund
        if (refundResponse == null && widget.booking["status"] != "Cancelled") {
          return const SizedBox.shrink();
        }

        final refundAmount = data["refund_amount"] ??
            data['potential_refund_amount'] ??
            paidAmount;

        return Card(
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          margin: const EdgeInsets.only(bottom: 16),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.currency_exchange, color: Colors.blue),
                    const SizedBox(width: 8),
                    Text(
                      'Refund Details',
                      style: CustomTextStyle.titleSmall(context).copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (refundResponse != null) ...[
                  _buildRefundDetailItem(
                    context,
                    icon: Icons.receipt,
                    label: 'Refund ID',
                    value: refundResponse["data"]?["refund_id"]?.toString() ??
                        data["refund_id"]?.toString() ??
                        'Not available',
                  ),
                  _buildRefundDetailItem(
                    context,
                    icon: Icons.payment,
                    label: 'Payment ID',
                    value:
                        refundResponse["data"]?["cf_payment_id"]?.toString() ??
                            data["payment_id"]?.toString() ??
                            'Not available',
                  ),
                ],
                _buildRefundDetailItem(
                  context,
                  icon: Icons.attach_money,
                  label: 'Refund Amount',
                  value: '₹${refundAmount.toStringAsFixed(2)}',
                  valueColor: Colors.green,
                ),
                if (refundResponse?["data"]?["refund_initiated_at"] != null)
                  _buildRefundDetailItem(
                    context,
                    icon: Icons.calendar_today,
                    label: 'Refund Date',
                    value: _formatRefundDate(
                        refundResponse!["data"]!["refund_initiated_at"]),
                  ),
                if (data["refund_initiated_at"] != null)
                  _buildRefundDetailItem(
                    context,
                    icon: Icons.access_time,
                    label: 'Initiated At',
                    value: DateFormat('MMM dd, yyy. - hh:mm a').format(
                      (data["refund_initiated_at"] as Timestamp).toDate(),
                    ),
                  ),
                if (data["refund_status"] != null)
                  _buildRefundDetailItem(
                    context,
                    icon: Icons.info,
                    label: 'Refund Status',
                    value: data["refund_status"]?.toString() ?? 'Not available',
                    valueColor: _getStatusColor(data["refund_status"]),
                  ),
                if (data["cancelled_at"] != null)
                  _buildRefundDetailItem(
                    context,
                    icon: Icons.cancel,
                    label: 'Cancelled At',
                    value: DateFormat('MMM dd, yyyy - hh:mm a').format(
                      (data["cancelled_at"] as Timestamp).toDate(),
                    ),
                    valueColor: Colors.red,
                  ),
                const SizedBox(height: 8),
                if (data["refund_note"] != null)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Theme.of(context)
                          .colorScheme
                          .surfaceContainerHighest
                          .withOpacity(0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      data["refund_note"]?.toString() ?? '',
                      style: CustomTextStyle.bodySmall(context).copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _formatRefundDate(String dateString) {
    try {
      final dateTime = DateTime.parse(dateString);
      return DateFormat('MMM dd, yyyy - hh:mm a').format(dateTime);
    } catch (e) {
      return dateString; // Return original string if parsing fails
    }
  }

  Widget _buildRefundDetailItem(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String value,
    Color? valueColor,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            size: 20,
            color: Theme.of(context).colorScheme.primary.withOpacity(0.7),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: CustomTextStyle.bodySmall(context).copyWith(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withOpacity(0.6),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: CustomTextStyle.bodyMedium(context).copyWith(
                    fontWeight: FontWeight.w500,
                    color:
                        valueColor ?? Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSpecialInstructionsCard(BuildContext context) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Special Instructions',
              style: CustomTextStyle.titleSmall(context).copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Theme.of(context)
                    .colorScheme
                    .surfaceContainerHighest
                    .withOpacity(0.3),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                widget.booking["special_instructions"]?.toString() ?? "",
                style: CustomTextStyle.bodyMedium(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String value,
    Color? valueColor,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            size: 20,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: CustomTextStyle.bodySmall(context).copyWith(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withOpacity(0.6),
                  ),
                ),
                Text(
                  value,
                  style: CustomTextStyle.bodyMedium(context).copyWith(
                    fontWeight: FontWeight.bold,
                    color:
                        valueColor ?? Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(
    BuildContext context,
    String label,
    String value, {
    bool isHighlighted = false,
    Color? highlightColor,
  }) {
    // Safely parse the value to apply decimal formatting
    final double numericValue = double.tryParse(value.replaceAll('₹', '')) ?? 0;
    String displayValue = value;

    // Check if the original value was a currency
    if (value.startsWith('₹')) {
      displayValue = '₹${numericValue.toStringAsFixed(2)}';
    } else {
      // If it's not currency (like 'No. of Slots'), just use the original value
      displayValue = value;
    }

    // Special case for pending amount (already formatted)
    if (label == 'Pending Amount') {
      displayValue = value;
    }

    // Special case for slot timing (not a number)
    if (label == 'Slot Timing') {
      displayValue = value;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: CustomTextStyle.bodyMedium(context).copyWith(
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
            ),
          ),
          Text(
            displayValue,
            style: CustomTextStyle.bodyMedium(context).copyWith(
              fontWeight: isHighlighted ? FontWeight.bold : FontWeight.normal,
              color: isHighlighted
                  ? highlightColor ?? Theme.of(context).colorScheme.primary
                  : Theme.of(context).colorScheme.onSurface,
              fontSize: isHighlighted
                  ? CustomTextStyle.bodyMedium(context).fontSize! + 2
                  : null,
            ),
          ),
        ],
      ),
    );
  }
}
