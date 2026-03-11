import 'package:turf/components/loading_progress_indicator.dart';
import 'package:turf/screens/admin/templates/booking_template.dart';
import 'package:turf/screens/owner/owner_screens/slot_bookings/slot_bookings_screen_controller.dart';
import 'package:turf/theme/app_color.dart';
import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:turf/widgets/back_button.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

class BookingDetailsScreen extends StatelessWidget {
  final String formatDate;
  final String bookingId;
  final String turfId;

  const BookingDetailsScreen({
    super.key,
    required this.bookingId,
    required this.turfId,
    required this.formatDate,
  });

  Future<String> fetchTime(Timestamp time) async {
    final dateTime = time.toDate();
    return DateFormat('hh:mm a').format(dateTime);
  }

  String formatTimestampToReadableDate(Timestamp timestamp) {
    final date = timestamp.toDate();
    final day = date.day;
    final month = DateFormat.MMMM().format(date);
    final weekday = DateFormat.EEEE().format(date);

    // Get ordinal suffix
    String getDaySuffix(int day) {
      if (day >= 11 && day <= 13) {
        return 'th';
      }
      switch (day % 10) {
        case 1:
          return 'st';
        case 2:
          return 'nd';
        case 3:
          return 'rd';
        default:
          return 'th';
      }
    }

    return '$month $day${getDaySuffix(day)}, $weekday';
  }

  String _determineBookingMode(Map<String, dynamic> booking) {
    print('🔍 BOOKING MODE DEBUG for booking: ${booking['id'] ?? 'unknown'}');

    // 🔥 PRIORITY 1: Check payment_id FIRST (MOST IMPORTANT)
    final paymentId = booking['payment_id']?.toString() ?? '';
    print('✓ Checking payment_id: "$paymentId"');

    // Case-insensitive check for offline indicators
    if (paymentId.toLowerCase() == 'offline_mode' ||
        paymentId.toLowerCase().contains('offline')) {
      print('→ Result: OFFLINE (payment_id contains "offline")');
      return 'offline';
    }

    // Empty or null payment_id means offline
    if (paymentId.isEmpty || paymentId.toLowerCase() == 'null') {
      print('→ Result: OFFLINE (empty payment_id)');
      return 'offline';
    }

    // Has valid payment ID = online
    if (paymentId.isNotEmpty && paymentId.toLowerCase() != 'null') {
      print('→ Result: ONLINE (has valid payment_id)');
      return 'online';
    }

    // Priority 2: Check booked_slots array for booking_mode field
    if (booking['booked_slots'] != null && booking['booked_slots'] is List) {
      final slots = booking['booked_slots'] as List;
      if (slots.isNotEmpty && slots[0] is Map) {
        final firstSlot = slots[0] as Map;
        if (firstSlot.containsKey('booking_mode')) {
          final mode = firstSlot['booking_mode']?.toString().toLowerCase();
          print('✓ Found booking_mode in slot: $mode');
          if (mode == 'online' || mode == 'offline') {
            return mode!;
          }
        }
      }
    }

    // Priority 3: Check payment_mode field
    if (booking.containsKey('payment_mode') &&
        booking['payment_mode'] != null) {
      final mode = booking['payment_mode']?.toString().toLowerCase() ?? '';
      print('✓ Found payment_mode: $mode');
      if (mode == 'online' || mode == 'offline') {
        return mode;
      }
    }

    // Default fallback
    print('→ Result: ONLINE (default fallback)');
    return 'online';
  }

  String getBookingMode(BookingHistory booking) {
    print('=== Checking booking mode for: ${booking.id} ===');

    // 🔥 PRIORITY 1: Check payment_id FIRST
    final paymentId = booking.paymentId.toString() ?? '';
    print('✓ Checking payment_id: "$paymentId"');

    // Case-insensitive check
    if (paymentId.toLowerCase() == 'offline_mode' ||
        paymentId.toLowerCase().contains('offline')) {
      print('→ OFFLINE (payment_id)');
      return 'offline';
    }

    // Empty means offline
    if (paymentId.isEmpty || paymentId.toLowerCase() == 'null') {
      print('→ OFFLINE (empty payment_id)');
      return 'offline';
    }

    // Has valid payment ID = online
    if (paymentId.isNotEmpty && paymentId.toLowerCase() != 'null') {
      print('→ ONLINE (valid payment_id)');
      return 'online';
    }

    // Priority 2: Check booked_slots array
    if (booking.bookedSlotList.isNotEmpty) {
      final firstSlot = booking.bookedSlotList[0];
      if (firstSlot.containsKey('booking_mode')) {
        final mode = firstSlot['booking_mode']?.toString().toLowerCase();
        if (mode == 'online' || mode == 'offline') {
          print('✓ Using slot booking_mode: $mode');
          return mode!;
        }
      }
    }

    // Priority 3: Check payment_mode field
    if (booking.paymentMode != null && booking.paymentMode!.isNotEmpty) {
      final mode = booking.paymentMode!.toLowerCase();
      if (mode == 'online' || mode == 'offline') {
        print('✓ Using payment_mode: $mode');
        return mode;
      }
    }

    print('→ ONLINE (default)');
    return 'online';
  }

  // Cancellation logic - Same as in BookedSlotsScreen
  Future<void> _handleCancellation(
      BuildContext context,
      SlotBookingsScreenController controller,
      String bookingId,
      double totalAmount) async {
    final finePercentage = 0.20;
    final fineAmount = totalAmount * finePercentage;
    final refundAmount = totalAmount - fineAmount;

    final result = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          title: Text(
            'Confirm Cancellation',
            style: CustomTextStyle.bodyMedium(context).copyWith(
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
            ),
          ),
          content: SingleChildScrollView(
            child: ListBody(
              children: <Widget>[
                Text(
                  'Are you sure you want to cancel this booking?',
                  style: CustomTextStyle.bodyMedium(context).copyWith(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withOpacity(0.7),
                  ),
                ),
                const SizedBox(height: 16),
                _buildAmountRow(
                  context,
                  'Total Paid',
                  totalAmount,
                  Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
                ),
                _buildAmountRow(context, 'Cancellation Fine ($finePercentage%)',
                    fineAmount, Colors.red),
                Divider(color: Theme.of(context).colorScheme.onSurface),
                _buildAmountRow(
                    context, 'Amount to Refund', refundAmount, Colors.green),
                const SizedBox(height: 8),
                Text(
                  'This action cannot be undone.',
                  style: CustomTextStyle.bodySmall(context)
                      .copyWith(color: Colors.red),
                ),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(
              child: Text(
                'NO, KEEP IT',
                style: CustomTextStyle.bodyMedium(context)
                    .copyWith(color: AppColors.tertiary3),
              ),
              onPressed: () {
                Navigator.of(context).pop(false);
              },
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.tertiary3,
              ),
              child: Text(
                'YES, CANCEL',
                style: CustomTextStyle.bodyMedium(context)
                    .copyWith(color: Colors.white),
              ),
              onPressed: () {
                Navigator.of(context).pop(true);
              },
            ),
          ],
        );
      },
    );

    if (result == true) {
      try {
        await FirebaseFirestore.instance
            .collection('Bookings-History')
            .doc(bookingId)
            .update({
          'status': 'Cancelled',
          'cancellation_fine': fineAmount,
          'refund_amount': refundAmount,
          'cancelled_at': FieldValue.serverTimestamp(),
        });

        await _releaseBookedSlotsForBooking(bookingId);

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Booking $bookingId cancelled successfully!'),
            backgroundColor: Colors.green,
          ),
        );

        // Navigate back after successful cancellation
        Navigator.of(context).pop();
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to cancel booking: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // Release slots logic - Same as in BookedSlotsScreen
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
    } catch (_) {
      // Swallow errors
    }
  }

  // Helper widget for dialog
  Widget _buildAmountRow(
      BuildContext context, String label, double amount, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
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
            '₹${amount.toStringAsFixed(2)}',
            style: CustomTextStyle.bodyMedium(context).copyWith(
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final SlotBookingsScreenController controller =
        Get.put(SlotBookingsScreenController());
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.tertiary3,
        leading: const BackButtonWidget(
          color: Colors.white,
        ),
        title: Text(
          'Booking Details',
          style: CustomTextStyle.bodyLarge(context).copyWith(
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        // Add Cancel Button in AppBar for active bookings
        actions: [
          StreamBuilder<DocumentSnapshot>(
            stream: FirebaseFirestore.instance
                .collection('Bookings-History')
                .doc(bookingId)
                .snapshots(),
            builder: (context, snapshot) {
              if (!snapshot.hasData || !snapshot.data!.exists) {
                return const SizedBox();
              }

              final booking = snapshot.data!.data() as Map<String, dynamic>;
              final status = booking['status']?.toString() ?? 'Active';
              final isCancelled = status == 'Cancelled';
              final isRefunded = status == 'Refunded';
              final totalAmount =
                  double.tryParse(booking['total_amount']?.toString() ?? '0') ??
                      0;

              // Show cancel button only for active bookings
              if (!isCancelled && !isRefunded) {
                return IconButton(
                  icon: const Icon(
                    FluentIcons.dismiss_circle_24_filled,
                    color: Colors.white,
                  ),
                  tooltip: 'Cancel Booking',
                  onPressed: () => _handleCancellation(
                    context,
                    controller,
                    bookingId,
                    totalAmount,
                  ),
                );
              }

              return const SizedBox();
            },
          ),
        ],
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('Bookings-History')
            .doc(bookingId)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: LoadingProgressIndicator());
          }

          if (!snapshot.hasData || !snapshot.data!.exists) {
            return Center(
              child: Text(
                'Booking not found',
                style: CustomTextStyle.bodyMedium(context),
              ),
            );
          }

          final booking = snapshot.data!.data() as Map<String, dynamic>;
          final time = (booking['date'] as Timestamp).toDate();
          final formattedDate = DateFormat('d MMMM y').format(time);

          // Get all slots for this booking
          List<Map<String, dynamic>> slots = [];
          if (booking['booked_slots'] != null &&
              booking['booked_slots'] is List) {
            slots = (booking['booked_slots'] as List)
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList();
          }

          // Parse amounts
          final paidAmount =
              double.tryParse(booking['paid_amount']?.toString() ?? '0') ?? 0;
          final pendingAmount =
              double.tryParse(booking['pending_amount']?.toString() ?? '0') ??
                  0;
          final totalAmount =
              double.tryParse(booking['total_amount']?.toString() ?? '0') ?? 0;
          final pricePerHour =
              double.tryParse(booking['price_per_hour']?.toString() ?? '0') ??
                  0;

          // Other fields
          final isAdvance = booking['is_advance'] == true;
          final isHold = booking['ishold'] == true;
          final holdBy = booking['ishold_by']?.toString() ?? '';
          final userId = booking['user_id']?.toString() ?? '';
          final bookedBy = booking['booked_by']?.toString() ?? '';

          // Status field
          final status = booking['status']?.toString() ?? 'Active';
          final isCancelled = status == 'Cancelled';
          final isRefunded = status == 'Refunded';
          final cancellationFine = double.tryParse(
                  booking['cancellation_fine']?.toString() ?? '0') ??
              0;
          final refundAmount =
              double.tryParse(booking['refund_amount']?.toString() ?? '0') ?? 0;

          final bookingMode = _determineBookingMode(booking);

          // Debug print
          print('=== FULL BOOKING DATA ===');
          print('Payment ID: ${booking['payment_id']}');
          print('Payment Mode: ${booking['payment_mode']}');
          if (booking['booked_slots'] != null &&
              (booking['booked_slots'] as List).isNotEmpty) {
            print('First Slot: ${(booking['booked_slots'] as List)[0]}');
          }
          print('=== END BOOKING DATA ===');

          print('🔍 BOOKING MODE DEBUG:');
          print('Payment ID: ${booking['payment_id']}');
          print('Payment Mode Field: ${booking['payment_mode']}');
          print('Calculated Mode: $bookingMode');
          if (slots.isNotEmpty && slots[0].containsKey('booking_mode')) {
            print('Slot booking_mode: ${slots[0]['booking_mode']}');
          }

          return FutureBuilder(
            future: controller.fetchUsername(userId),
            builder: (context, snapshot) {
              final user = snapshot.data;
              if (user == null) {
                return const Center(child: LoadingProgressIndicator());
              }
              return SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    // Status Card
                    if (isCancelled)
                      Card(
                        color: Colors.red.withOpacity(0.1),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: const BorderSide(
                                width: 1.0,
                                style: BorderStyle.solid,
                                color: Colors.red)),
                        child: Padding(
                          padding: const EdgeInsets.all(12.0),
                          child: Center(
                            child: Text(
                              'Booking Status: CANCELLED',
                              style:
                                  CustomTextStyle.bodyLarge(context).copyWith(
                                fontWeight: FontWeight.bold,
                                color: Colors.red,
                              ),
                            ),
                          ),
                        ),
                      ),
                    if (isRefunded)
                      Card(
                        color: Colors.blue.withOpacity(0.1),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: const BorderSide(
                                width: 1.0,
                                style: BorderStyle.solid,
                                color: Colors.blue)),
                        child: Padding(
                          padding: const EdgeInsets.all(12.0),
                          child: Center(
                            child: Text(
                              'Booking Status: REFUNDED',
                              style:
                                  CustomTextStyle.bodyLarge(context).copyWith(
                                fontWeight: FontWeight.bold,
                                color: Colors.blue,
                              ),
                            ),
                          ),
                        ),
                      ),
                    if (isCancelled || isRefunded) const SizedBox(height: 16),

                    // Booking Info Card
                    Card(
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(
                                width: 0.5,
                                style: BorderStyle.solid,
                                color: Theme.of(context)
                                    .colorScheme
                                    .surfaceContainerHighest)),
                        child: Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: Center(
                            child: FutureBuilder(
                              future: fetchTime(booking['date']),
                              builder: (context, snapshot) {
                                final time = snapshot.data;
                                if (time == null) {
                                  return const Center(
                                      child: LoadingProgressIndicator());
                                }
                                return Text(
                                  'Booked by ${user.name} on $formattedDate at $time',
                                  style: CustomTextStyle.bodySmall(context)
                                      .copyWith(
                                    color:
                                        Theme.of(context).colorScheme.onSurface,
                                  ),
                                );
                              },
                            ),
                          ),
                        )),
                    const SizedBox(height: 16),

                    // User Info Card
                    Card(
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(
                              width: 0.5,
                              style: BorderStyle.solid,
                              color: Theme.of(context)
                                  .colorScheme
                                  .surfaceContainerHighest)),
                      child: Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(50),
                              child: CircleAvatar(
                                child: Image.network(
                                  user.profilePicUrl.isNotEmpty
                                      ? user.profilePicUrl
                                      : 'https://i.pinimg.com/736x/65/1c/6d/651c6da502353948bdc929f02da2b8e0.jpg',
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(width: 8),
                                Text(
                                  user.name,
                                  style: CustomTextStyle.bodyMedium(context)
                                      .copyWith(
                                    color:
                                        Theme.of(context).colorScheme.onSurface,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  user.contactNumber.isNotEmpty
                                      ? user.contactNumber
                                      : 'No contact provided',
                                  style: CustomTextStyle.bodyMedium(context)
                                      .copyWith(
                                    color:
                                        Theme.of(context).colorScheme.onSurface,
                                  ),
                                ),
                              ],
                            )
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Booking Details Card
                    Card(
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(
                              width: 0.5,
                              style: BorderStyle.solid,
                              color: Theme.of(context)
                                  .colorScheme
                                  .surfaceContainerHighest)),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            vertical: 16.0, horizontal: 8.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildCardDetailRow(
                              context,
                              icon: FluentIcons.calendar_24_filled,
                              data: booking['date'] != null
                                  ? formatTimestampToReadableDate(
                                      booking['date'] as Timestamp)
                                  : 'Date is not available',
                            ),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.start,
                              children: [
                                const Icon(
                                  FluentIcons.clock_24_filled,
                                  size: 30,
                                  color: AppColors.tertiary3,
                                ),
                                const SizedBox(width: 12),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    ...slots.asMap().entries.map((entry) {
                                      final slot = entry.value;
                                      final startTime =
                                          slot['start_time']?.toString() ?? '';
                                      final endTime =
                                          slot['end_time']?.toString() ?? '';
                                      return Text(
                                        '$startTime - $endTime',
                                        style:
                                            CustomTextStyle.bodyMedium(context)
                                                .copyWith(
                                                    color: Theme.of(context)
                                                        .colorScheme
                                                        .onSurface),
                                      );
                                    }),
                                  ],
                                ),
                                const Spacer(),
                                Text(
                                  '₹${totalAmount.toStringAsFixed(0)}',
                                  style: CustomTextStyle.bodyMedium(context)
                                      .copyWith(
                                    fontWeight: FontWeight.bold,
                                    color:
                                        Theme.of(context).colorScheme.onSurface,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(6),
                                    color: AppColors.tertiary3,
                                  ),
                                  child: Text(
                                    '5\'s',
                                    style: CustomTextStyle.bodyMedium(context)
                                        .copyWith(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Text('.1 court',
                                    style: CustomTextStyle.bodyMedium(context)
                                        .copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface,
                                    )),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Icon(
                                  isHold
                                      ? FluentIcons.pause_circle_24_filled
                                      : bookingMode == 'online'
                                          ? Icons.online_prediction_rounded
                                          : Icons.offline_share_rounded,
                                  size: 30,
                                  color: isHold
                                      ? Colors.orange
                                      : bookingMode == 'online'
                                          ? Theme.of(context)
                                              .colorScheme
                                              .primary
                                          : Theme.of(context)
                                              .colorScheme
                                              .secondary,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        isHold
                                            ? 'On Hold'
                                            : bookingMode == 'online'
                                                ? 'Online Booking'
                                                : 'Offline Booking',
                                        style:
                                            CustomTextStyle.bodyMedium(context)
                                                .copyWith(
                                          color: isHold
                                              ? Colors.orange[800]
                                              : bookingMode == 'online'
                                                  ? Theme.of(context)
                                                      .colorScheme
                                                      .primary
                                                  : Theme.of(context)
                                                      .colorScheme
                                                      .secondary,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      // Add debug info (remove after testing)
                                      // Text(
                                      //   'Payment ID: ${booking['payment_id'] ?? 'N/A'}',
                                      //   style: CustomTextStyle.bodySmall(context).copyWith(
                                      //     color: Colors.grey,
                                      //     fontSize: 10,
                                      //   ),
                                      // ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: isHold
                                        ? Colors.orange.withOpacity(0.15)
                                        : bookingMode == 'online'
                                            ? Theme.of(context)
                                                .colorScheme
                                                .primaryContainer
                                            : Theme.of(context)
                                                .colorScheme
                                                .secondaryContainer,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: isHold
                                          ? Colors.orange
                                          : bookingMode == 'online'
                                              ? Theme.of(context)
                                                  .colorScheme
                                                  .primary
                                              : Theme.of(context)
                                                  .colorScheme
                                                  .secondary,
                                      width: 1.5,
                                    ),
                                  ),
                                  child: Text(
                                    isHold
                                        ? 'HOLD'
                                        : bookingMode == 'online'
                                            ? 'ONLINE'
                                            : 'OFFLINE',
                                    style: CustomTextStyle.bodySmall(context)
                                        .copyWith(
                                      color: isHold
                                          ? Colors.orange[800]
                                          : bookingMode == 'online'
                                              ? Theme.of(context)
                                                  .colorScheme
                                                  .primary
                                              : Theme.of(context)
                                                  .colorScheme
                                                  .secondary,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 11,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ),
                              ],
                            )
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Payment Details Card
                    Card(
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(
                              width: 0.5,
                              style: BorderStyle.solid,
                              color: Theme.of(context)
                                  .colorScheme
                                  .surfaceContainerHighest)),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            vertical: 16.0, horizontal: 12.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Header
                            Row(
                              children: [
                                const Icon(
                                  FluentIcons.payment_24_filled,
                                  color: AppColors.tertiary3,
                                  size: 24,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'Payment Details',
                                  style: CustomTextStyle.bodyLarge(context)
                                      .copyWith(
                                    fontWeight: FontWeight.bold,
                                    color:
                                        Theme.of(context).colorScheme.onSurface,
                                  ),
                                ),
                              ],
                            ),
                            const Divider(height: 24),

                            // Payment Method Badge
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      bookingMode == 'online'
                                          ? Icons.credit_card
                                          : Icons.money,
                                      size: 20,
                                      color: bookingMode == 'online'
                                          ? Theme.of(context)
                                              .colorScheme
                                              .primary
                                          : Theme.of(context)
                                              .colorScheme
                                              .secondary,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      'Payment Mode',
                                      style: CustomTextStyle.bodyMedium(context)
                                          .copyWith(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface
                                            .withOpacity(0.8),
                                      ),
                                    ),
                                  ],
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: bookingMode == 'online'
                                        ? Theme.of(context)
                                            .colorScheme
                                            .primaryContainer
                                        : Theme.of(context)
                                            .colorScheme
                                            .secondaryContainer,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: bookingMode == 'online'
                                          ? Theme.of(context)
                                              .colorScheme
                                              .primary
                                          : Theme.of(context)
                                              .colorScheme
                                              .secondary,
                                      width: 1,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        bookingMode == 'online'
                                            ? Icons.online_prediction_rounded
                                            : Icons.offline_share_rounded,
                                        size: 14,
                                        color: bookingMode == 'online'
                                            ? Theme.of(context)
                                                .colorScheme
                                                .primary
                                            : Theme.of(context)
                                                .colorScheme
                                                .secondary,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        bookingMode == 'online'
                                            ? 'Online'
                                            : 'Offline',
                                        style:
                                            CustomTextStyle.bodySmall(context)
                                                .copyWith(
                                          color: bookingMode == 'online'
                                              ? Theme.of(context)
                                                  .colorScheme
                                                  .primary
                                              : Theme.of(context)
                                                  .colorScheme
                                                  .secondary,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),

                            // Payment Status Badge (Advance/Full)
                            if (isAdvance || pendingAmount > 0)
                              Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: isAdvance
                                      ? Colors.orange.withOpacity(0.1)
                                      : Colors.green.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: isAdvance
                                        ? Colors.orange
                                        : Colors.green,
                                    width: 1,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      isAdvance
                                          ? FluentIcons.warning_24_filled
                                          : FluentIcons
                                              .checkmark_circle_24_filled,
                                      size: 16,
                                      color: isAdvance
                                          ? Colors.orange
                                          : Colors.green,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      isAdvance
                                          ? 'Advance Payment'
                                          : 'Full Payment',
                                      style: CustomTextStyle.bodySmall(context)
                                          .copyWith(
                                        color: isAdvance
                                            ? Colors.orange[800]
                                            : Colors.green[800],
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                            // Grand Total
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('Grand Total',
                                    style: CustomTextStyle.bodyMedium(context)
                                        .copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface,
                                      fontWeight: FontWeight.w600,
                                    )),
                                Text(
                                  '₹${totalAmount.toStringAsFixed(2)}',
                                  style: CustomTextStyle.bodyLarge(context)
                                      .copyWith(
                                    fontWeight: FontWeight.bold,
                                    color:
                                        Theme.of(context).colorScheme.primary,
                                  ),
                                ),
                              ],
                            ),
                            const Divider(height: 20),

                            // Paid Amount
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    const Icon(
                                      FluentIcons.checkmark_circle_24_filled,
                                      size: 18,
                                      color: Colors.green,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      'Paid Amount',
                                      style: CustomTextStyle.bodyMedium(context)
                                          .copyWith(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface
                                            .withOpacity(0.8),
                                      ),
                                    ),
                                  ],
                                ),
                                Text(
                                  '₹${paidAmount.toStringAsFixed(2)}',
                                  style: CustomTextStyle.bodyMedium(context)
                                      .copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.green[700],
                                  ),
                                ),
                              ],
                            ),

                            // Pending Amount (if any)
                            if (pendingAmount > 0) ...[
                              const SizedBox(height: 12),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(
                                        FluentIcons.warning_24_filled,
                                        size: 18,
                                        color: Colors.orange,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        'Pending Amount',
                                        style:
                                            CustomTextStyle.bodyMedium(context)
                                                .copyWith(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onSurface
                                              .withOpacity(0.8),
                                        ),
                                      ),
                                    ],
                                  ),
                                  Text(
                                    '₹${pendingAmount.toStringAsFixed(2)}',
                                    style: CustomTextStyle.bodyMedium(context)
                                        .copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: Colors.orange[700],
                                    ),
                                  ),
                                ],
                              ),
                            ],

                            // Cancellation/Refund Details
                            if (isCancelled || isRefunded) ...[
                              const Divider(height: 24),
                              if (isCancelled)
                                _buildPaymentRow(context, 'Cancellation Fine',
                                    cancellationFine, Colors.red),
                              if (isCancelled || isRefunded) ...[
                                const SizedBox(height: 8),
                                _buildPaymentRow(context, 'Refund Amount',
                                    refundAmount, Colors.green),
                              ],
                            ],
                          ],
                        ),
                      ),
                    ),

                    // Cancel Button at Bottom (Alternative to AppBar button)
                    if (!isCancelled && !isRefunded) ...[
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          icon: const Icon(
                            FluentIcons.dismiss_circle_24_filled,
                            color: Colors.white,
                          ),
                          label: Text(
                            'Cancel Booking',
                            style: CustomTextStyle.bodyMedium(context).copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: () => _handleCancellation(
                            context,
                            controller,
                            bookingId,
                            totalAmount,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildDetailRowWithIcon(
    BuildContext context,
    IconData icon,
    String label,
    String value,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          Icon(
            icon,
            size: 20,
            color: Colors.grey[600],
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: CustomTextStyle.bodyMedium(context).copyWith(
              color: Colors.grey[600],
            ),
          ),
          const Spacer(),
          Text(
            value,
            style: CustomTextStyle.bodyMedium(context).copyWith(
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCardDetailRow(BuildContext context,
      {required IconData icon, required String data}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.start,
      children: [
        Icon(
          icon,
          size: 30,
          color: AppColors.tertiary3,
        ),
        const SizedBox(width: 12),
        Text(
          data,
          style: CustomTextStyle.bodyMedium(context).copyWith(
            color: Theme.of(context).colorScheme.onSurface,
          ),
        )
      ],
    );
  }

  Widget _buildPaymentRow(
    BuildContext context,
    String label,
    double value,
    Color color,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: CustomTextStyle.bodyMedium(context).copyWith(
              color: Colors.grey[600],
            ),
          ),
          Text(
            '₹${value.toStringAsFixed(2)}',
            style: CustomTextStyle.bodyMedium(context).copyWith(
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
