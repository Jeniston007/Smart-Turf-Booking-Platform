import 'package:turf/components/loading_progress_indicator.dart';
import 'package:turf/screens/admin/templates/user_template.dart';
import 'package:turf/screens/owner/owner_screens/booking_details_screen.dart';
import 'package:turf/screens/owner/owner_screens/slot_bookings/slot_bookings_screen_controller.dart';
import 'package:turf/screens/owner/widgets/turf_profile.dart';
import 'package:turf/theme/app_color.dart';
import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:turf/widgets/back_button.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

class BookedSlotsScreen extends StatelessWidget {
  final String turfId;
  final DateTime date;
  final String formattedDate;

  const BookedSlotsScreen({
    super.key,
    required this.turfId,
    required this.date,
    required this.formattedDate,
  });

  // Cancellation logic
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

  // Release slots logic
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
          'Revenue',
          style: CustomTextStyle.bodyLarge(context).copyWith(
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        actions: [
          TurfProfile(
            turfId: turfId,
          )
        ],
      ),
      body: Column(
        children: [
          // Tab Filter Section
          Container(
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              border: Border(
                bottom: BorderSide(
                  color: Theme.of(context).colorScheme.outline.withOpacity(0.1),
                ),
              ),
            ),
            child: Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              child: Row(
                children: [
                  Text(
                    'Filter:',
                    style: CustomTextStyle.bodyMedium(context).copyWith(
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Obx(
                      () => SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _buildFilterTab(
                              context,
                              'All',
                              controller.selectedFilter.value == 'all',
                              onTap: () => controller.setFilter('all'),
                            ),
                            const SizedBox(width: 8),
                            _buildFilterTab(
                              context,
                              'Confirmed',
                              controller.selectedFilter.value == 'confirmed',
                              onTap: () => controller.setFilter('confirmed'),
                            ),
                            const SizedBox(width: 8),
                            _buildFilterTab(
                              context,
                              'Pending',
                              controller.selectedFilter.value == 'pending',
                              onTap: () => controller.setFilter('pending'),
                            ),
                            const SizedBox(width: 8),
                            _buildFilterTab(
                              context,
                              'Refund & Cancelled',
                              controller.selectedFilter.value == 'cancelled',
                              onTap: () => controller.setFilter('cancelled'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('Bookings-History')
                  .where('turf_id', isEqualTo: turfId)
                  .where('date',
                      isGreaterThanOrEqualTo:
                          DateTime(date.year, date.month, date.day))
                  .where('date',
                      isLessThanOrEqualTo:
                          DateTime(date.year, date.month, date.day, 23, 59, 59))
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: LoadingProgressIndicator());
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return Center(
                    child: Text(
                      'No bookings on this day',
                      style: CustomTextStyle.bodyMedium(context).copyWith(
                          color: Theme.of(context).colorScheme.onSurface),
                    ),
                  );
                }

                final bookings = snapshot.data!.docs;

                // Use Obx to make the filtered content reactive to filter changes
                return Obx(() {
                  // Filter bookings based on selected filter
                  final filteredBookings = bookings.where((booking) {
                    final data = booking.data() as Map<String, dynamic>;
                    final String status =
                        data['status']?.toString() ?? 'Confirmed';
                    final bool isAdvance = data['is_advance'] ?? false;
                    final String effectiveStatus =
                        status == 'Confirmed' && isAdvance ? 'Pending' : status;

                    switch (controller.selectedFilter.value) {
                      case 'confirmed':
                        return effectiveStatus == 'Confirmed';
                      case 'pending':
                        return effectiveStatus == 'Pending';
                      case 'cancelled':
                        return effectiveStatus == 'Cancelled' ||
                            effectiveStatus == 'Refunded';
                      case 'all':
                      default:
                        return true;
                    }
                  }).toList();

                  if (filteredBookings.isEmpty) {
                    return Center(
                      child: Text(
                        'No ${controller.selectedFilter.value} bookings',
                        style: CustomTextStyle.bodyMedium(context).copyWith(
                            color: Theme.of(context).colorScheme.onSurface),
                      ),
                    );
                  }

                  // Calculate total hours and revenue for filtered bookings
                  double totalRevenue = 0;
                  double totalHours = 0;
                  int totalSlots = 0;

                  for (var booking in filteredBookings) {
                    final data = booking.data() as Map<String, dynamic>;
                    final String status =
                        data['status']?.toString() ?? 'Confirmed';

                    // Only count revenue for confirmed and pending bookings (not cancelled/refunded)
                    if (status != 'Cancelled' && status != 'Refunded') {
                      totalRevenue += (data['paid_amount'] is num
                          ? (data['paid_amount'] as num).toDouble()
                          : double.tryParse(
                                  data['paid_amount']?.toString() ?? '0') ??
                              0);
                    }

                    if (data['booked_slots'] != null &&
                        data['booked_slots'] is List) {
                      final bookedSlots = data['booked_slots'] as List;
                      totalSlots += bookedSlots.length;

                      for (var slot in bookedSlots) {
                        if (slot is Map) {
                          try {
                            final startTimeStr = slot['start_time']?.toString();
                            final endTimeStr = slot['end_time']?.toString();

                            if (startTimeStr != null && endTimeStr != null) {
                              final startTime =
                                  DateFormat.jm().parse(startTimeStr);
                              final endTime = DateFormat.jm().parse(endTimeStr);
                              final duration =
                                  endTime.difference(startTime).inHours;
                              totalHours += duration > 0 ? duration : 1;
                            }
                          } catch (e) {
                            totalHours += 1;
                          }
                        }
                      }
                    }
                  }

                  return Column(
                    children: [
                      // Summary Card
                      Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              vertical: 6, horizontal: 8),
                          decoration: BoxDecoration(
                              color: Theme.of(context)
                                  .colorScheme
                                  .surfaceContainer,
                              borderRadius: BorderRadius.circular(12.0),
                              border: Border.all(
                                color: Theme.of(context)
                                    .colorScheme
                                    .surfaceContainerHighest,
                              )),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                controller.formatStringToMonthDayOrdinal(
                                    formattedDate),
                                style: CustomTextStyle.bodyMedium(context)
                                    .copyWith(
                                  color:
                                      Theme.of(context).colorScheme.onSurface,
                                ),
                              ),
                              Text(
                                // Using totalSlots / 2 to calculate hours, as each slot is 30 mins
                                '${(totalSlots / 2).toStringAsFixed(1)} hrs ₹${totalRevenue.toStringAsFixed(0)}',
                                style: CustomTextStyle.bodyMedium(context)
                                    .copyWith(
                                  color:
                                      Theme.of(context).colorScheme.onSurface,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      // Bookings List
                      Flexible(
                        child: SingleChildScrollView(
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 16.0),
                            child: Container(
                              margin:
                                  const EdgeInsets.symmetric(horizontal: 16),
                              decoration: BoxDecoration(
                                color: Theme.of(context)
                                    .colorScheme
                                    .surfaceContainer,
                                borderRadius: BorderRadius.circular(12.0),
                                border: Border.all(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .surfaceContainerHighest,
                                ),
                              ),
                              child: ListView.builder(
                                physics: const NeverScrollableScrollPhysics(),
                                shrinkWrap: true,
                                itemCount: filteredBookings.length,
                                itemBuilder: (context, index) {
                                  final booking = filteredBookings[index];
                                  final data =
                                      booking.data() as Map<String, dynamic>;
                                  final bookedBy =
                                      data['user_id']?.toString() ?? 'Guest';
                                  final bookingMode = (data['payment_id'] ==
                                              "offline_mode" ||
                                          data['payment_id'] == "Offline_mode")
                                      ? 'offline'
                                      : 'online';
                                  final isHold = data['ishold'] == true;
                                  final holdBy =
                                      data['ishold_by']?.toString() ?? '';
                                  final amount = (data['total_amount'] is num
                                      ? (data['total_amount'] as num).toDouble()
                                      : double.tryParse(data['total_amount']
                                                  ?.toString() ??
                                              '0') ??
                                          0);
                                  final paidAmount = (data['paid_amount'] is num
                                      ? (data['paid_amount'] as num).toDouble()
                                      : double.tryParse(
                                              data['paid_amount']?.toString() ??
                                                  '0') ??
                                          0);

                                  // Read all possible statuses from Firestore
                                  final bool isAdvance =
                                      data['is_advance'] ?? false;
                                  final String status =
                                      data['status']?.toString() ??
                                          (isAdvance ? 'Pending' : 'Confirmed');
                                  final isCancelled = status == 'Cancelled';
                                  final isRefunded = status == 'Refunded';
                                  final isConfirmed = status == 'Confirmed';
                                  final isPending = status == 'Pending';

                                  List<Map<String, dynamic>> slots = [];
                                  if (data['booked_slots'] != null &&
                                      data['booked_slots'] is List) {
                                    slots = (data['booked_slots'] as List)
                                        .whereType<Map>()
                                        .map(
                                            (e) => Map<String, dynamic>.from(e))
                                        .toList();
                                  }

                                  return Stack(
                                    children: [
                                      GestureDetector(
                                        onTap: () {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (context) =>
                                                  BookingDetailsScreen(
                                                formatDate:
                                                    controller.formatDate,
                                                bookingId: booking.id,
                                                turfId: turfId,
                                              ),
                                            ),
                                          );
                                        },
                                        child: Container(
                                          // Background tint for cancelled/refunded
                                          color: (isCancelled || isRefunded)
                                              ? Colors.red.withOpacity(0.05)
                                              : null,
                                          child: Padding(
                                            padding: const EdgeInsets.all(16.0),
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Row(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment
                                                          .spaceBetween,
                                                  children: [
                                                    // User Name
                                                    FutureBuilder<UUser>(
                                                      future: controller
                                                          .fetchUsername(
                                                              bookedBy),
                                                      builder:
                                                          (context, snapshot) {
                                                        if (snapshot
                                                                .connectionState ==
                                                            ConnectionState
                                                                .waiting) {
                                                          return Text(
                                                            'Loading user...',
                                                            style: CustomTextStyle
                                                                    .titleMedium(
                                                                        context)
                                                                .copyWith(
                                                              fontWeight:
                                                                  FontWeight
                                                                      .bold,
                                                              color: Theme.of(
                                                                      context)
                                                                  .colorScheme
                                                                  .onSurface
                                                                  .withOpacity(
                                                                      0.5),
                                                            ),
                                                          );
                                                        }
                                                        final userName =
                                                            snapshot.data
                                                                    ?.name ??
                                                                bookedBy;
                                                        return Text(
                                                          userName,
                                                          style: CustomTextStyle
                                                                  .titleMedium(
                                                                      context)
                                                              .copyWith(
                                                            fontWeight:
                                                                FontWeight.bold,
                                                            color: Theme.of(
                                                                    context)
                                                                .colorScheme
                                                                .onSurface,
                                                          ),
                                                        );
                                                      },
                                                    ),

                                                    // 'ON HOLD' Text (if applicable)
                                                    if (isHold &&
                                                        !isCancelled &&
                                                        !isRefunded)
                                                      Text(
                                                        'ON HOLD',
                                                        style: CustomTextStyle
                                                                .bodyMedium(
                                                                    context)
                                                            .copyWith(
                                                          color: Colors
                                                              .orange[800],
                                                          fontWeight:
                                                              FontWeight.bold,
                                                        ),
                                                      ),
                                                  ],
                                                ),
                                                if (isHold &&
                                                    holdBy.isNotEmpty) ...[
                                                  const SizedBox(height: 4),
                                                  Text(
                                                    'Held by: $holdBy',
                                                    style: CustomTextStyle
                                                            .bodySmall(context)
                                                        .copyWith(
                                                      color: Colors.grey[600],
                                                    ),
                                                  ),
                                                ],
                                                const SizedBox(height: 8),
                                                // Slot List
                                                ...slots
                                                    .asMap()
                                                    .entries
                                                    .map((entry) {
                                                  final slot = entry.value;
                                                  final slotIndex = entry.key;
                                                  final startTime =
                                                      slot['start_time']
                                                              ?.toString() ??
                                                          '';
                                                  final endTime =
                                                      slot['end_time']
                                                              ?.toString() ??
                                                          '';
                                                  return Padding(
                                                    padding:
                                                        const EdgeInsets.only(
                                                            bottom: 8),
                                                    child: Row(
                                                      mainAxisAlignment:
                                                          MainAxisAlignment
                                                              .spaceBetween,
                                                      children: [
                                                        Text(
                                                          '$startTime - $endTime',
                                                          style: CustomTextStyle
                                                                  .bodyMedium(
                                                                      context)
                                                              .copyWith(
                                                                  color: Theme.of(
                                                                          context)
                                                                      .colorScheme
                                                                      .onSurface),
                                                        ),
                                                        if (slotIndex ==
                                                            slots.length - 1)
                                                          Row(
                                                            spacing: 4,
                                                            children: [
                                                              Container(
                                                                padding:
                                                                    const EdgeInsets
                                                                        .symmetric(
                                                                  horizontal: 4,
                                                                ),
                                                                decoration:
                                                                    BoxDecoration(
                                                                  borderRadius:
                                                                      BorderRadius
                                                                          .circular(
                                                                              6),
                                                                  color: AppColors
                                                                      .tertiary3,
                                                                ),
                                                                child: Text(
                                                                  '5\'s', // This seems hardcoded, which is fine if it's always 5's
                                                                  style: CustomTextStyle
                                                                          .bodyMedium(
                                                                              context)
                                                                      .copyWith(
                                                                    color: Colors
                                                                        .white,
                                                                    fontWeight:
                                                                        FontWeight
                                                                            .bold,
                                                                  ),
                                                                ),
                                                              ),
                                                              const SizedBox(
                                                                width: 16,
                                                              ),
                                                              Text(
                                                                '₹${paidAmount.toStringAsFixed(0)}',
                                                                style: CustomTextStyle
                                                                        .bodyMedium(
                                                                            context)
                                                                    .copyWith(
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .bold,
                                                                  color: Theme.of(
                                                                          context)
                                                                      .colorScheme
                                                                      .onSurface,
                                                                ),
                                                              ),
                                                              Column(
                                                                children: [
                                                                  const SizedBox(
                                                                    height: 4,
                                                                  ),
                                                                  Icon(
                                                                    FluentIcons
                                                                        .ios_arrow_rtl_24_filled,
                                                                    size: 12,
                                                                    color: Theme.of(
                                                                            context)
                                                                        .colorScheme
                                                                        .onSurface,
                                                                  ),
                                                                ],
                                                              )
                                                            ],
                                                          ),
                                                      ],
                                                    ),
                                                  );
                                                }),
                                                const SizedBox(height: 8),

                                                // Cancellation Icon
                                                if (!isCancelled && !isRefunded)
                                                  Align(
                                                    alignment:
                                                        Alignment.centerRight,
                                                    child: IconButton(
                                                      icon: const Icon(
                                                        FluentIcons
                                                            .dismiss_circle_24_filled,
                                                        color: Colors.red,
                                                        size: 28,
                                                      ),
                                                      tooltip: 'Cancel Booking',
                                                      onPressed: () =>
                                                          _handleCancellation(
                                                        context,
                                                        controller,
                                                        booking.id,
                                                        amount,
                                                      ),
                                                    ),
                                                  ),

                                                if (index !=
                                                    filteredBookings.length - 1)
                                                  Divider(
                                                    color: Theme.of(context)
                                                        .colorScheme
                                                        .surfaceContainerHighest,
                                                  )
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),

                                      // ... (keep all your existing status tag widgets)
                                      if (bookingMode == 'offline')
                                        Positioned(
                                          top: 8,
                                          left: 8,
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 10, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: AppColors.tertiary3,
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                            child: const Text(
                                              'OFFLINE',
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontSize: 10,
                                                fontWeight: FontWeight.bold,
                                                letterSpacing: 0.5,
                                              ),
                                            ),
                                          ),
                                        ),

                                      if (isCancelled)
                                        Positioned(
                                          top: 8,
                                          right: 8,
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 10, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: Colors.red,
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                            child: const Text(
                                              'CANCELLED',
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontSize: 10,
                                                fontWeight: FontWeight.bold,
                                                letterSpacing: 0.5,
                                              ),
                                            ),
                                          ),
                                        )
                                      else if (isRefunded)
                                        Positioned(
                                          top: 8,
                                          right: 8,
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 10, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: Colors.blue,
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                            child: const Text(
                                              'REFUNDED',
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontSize: 10,
                                                fontWeight: FontWeight.bold,
                                                letterSpacing: 0.5,
                                              ),
                                            ),
                                          ),
                                        )
                                      else if (isPending)
                                        Positioned(
                                          top: 8,
                                          right: 8,
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 10, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: Colors.amber[700],
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                            child: const Text(
                                              'PENDING',
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontSize: 10,
                                                fontWeight: FontWeight.bold,
                                                letterSpacing: 0.5,
                                              ),
                                            ),
                                          ),
                                        )
                                      else if (isConfirmed)
                                        Positioned(
                                          top: 8,
                                          right: 8,
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 10, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: Colors.green[600],
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                            child: const Text(
                                              'CONFIRMED',
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontSize: 10,
                                                fontWeight: FontWeight.bold,
                                                letterSpacing: 0.5,
                                              ),
                                            ),
                                          ),
                                        )
                                    ],
                                  );
                                },
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                });
              },
            ),
          ),
        ],
      ),
    );
  }

  // Helper method to build filter tabs
  Widget _buildFilterTab(
    BuildContext context,
    String text,
    bool isSelected, {
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.tertiary3
              : Theme.of(context).colorScheme.surfaceContainer,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? AppColors.tertiary3
                : Theme.of(context).colorScheme.outline.withOpacity(0.3),
          ),
        ),
        child: Text(
          text,
          style: CustomTextStyle.bodySmall(context).copyWith(
            color: isSelected
                ? Colors.white
                : Theme.of(context).colorScheme.onSurface,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}

class OfflineTagClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.lineTo(size.width * 0.3, 0); // Top edge
    path.lineTo(0, size.height * 0.3); // Diagonal cut
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}
