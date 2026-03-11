import 'package:turf/screens/admin/templates/booking_template.dart';
import 'package:turf/screens/owner/owner_screens/booking_details_screen.dart';
import 'package:turf/screens/owner/widgets/traingle_painter.dart';
import 'package:turf/theme/app_color.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

class CalendarBookingView extends StatefulWidget {
  final DocumentSnapshot? turfDocid;
  final List<BookingHistory> bookings;
  final VoidCallback? onRefresh;

  const CalendarBookingView({
    super.key,
    required this.turfDocid,
    required this.bookings,
    this.onRefresh,
  });

  @override
  State<CalendarBookingView> createState() => _CalendarBookingViewState();
}

class _CalendarBookingViewState extends State<CalendarBookingView> {
  DateTime _selectedDate = DateTime.now();
  final ScrollController _dateScrollController = ScrollController();
  final ScrollController _timeSlotController = ScrollController();

  final Map<int, Map<String, dynamic>> _occupiedSlotsMap = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToSelectedDate();
      _scrollToCurrentTime();
    });
  }

  void _scrollToSelectedDate() {
    final index = _getDates().indexWhere((date) =>
        date.year == _selectedDate.year &&
        date.month == _selectedDate.month &&
        date.day == _selectedDate.day);

    if (index != -1) {
      final offset = index * 60.0;
      _dateScrollController.animateTo(
        offset,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  void _scrollToCurrentTime() {
    final now = DateTime.now();
    if (_selectedDate.year == now.year &&
        _selectedDate.month == now.month &&
        _selectedDate.day == now.day) {
      final hour = now.hour;
      final minute = now.minute;
      final slotIndex = hour * 2 + (minute >= 30 ? 1 : 0);
      final offset = slotIndex * 50.0;
      _timeSlotController.animateTo(
        offset,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  List<DateTime> _getDates() {
    final now = DateTime.now();
    final startDate = now.subtract(const Duration(days: 30));
    final endDate = now.add(const Duration(days: 30));

    return List.generate(
      endDate.difference(startDate).inDays,
      (i) => startDate.add(Duration(days: i)),
    );
  }

  List<BookingHistory> _getBookingsForDate(DateTime date) {
    return widget.bookings.where((booking) {
      if (booking.date == null) return false;
      final bookingDate = booking.date!.toDate();
      return bookingDate.year == date.year &&
          bookingDate.month == date.month &&
          bookingDate.day == date.day;
    }).toList();
  }

  String _formatTime(int hour, int minute) {
    final time = DateTime(2023, 1, 1, hour, minute);
    return DateFormat('h:mm a').format(time);
  }

  DateTime _parseTime(String timeStr) {
    try {
      final parts = timeStr.split(' ');
      final timeParts = parts[0].split(':');
      final hour = int.parse(timeParts[0]);
      final minute = int.parse(timeParts[1]);
      final period = parts.length > 1 ? parts[1].toLowerCase() : '';

      return DateTime(
          2023,
          1,
          1,
          period == 'pm' && hour != 12
              ? hour + 12
              : period == 'am' && hour == 12
                  ? 0
                  : hour,
          minute);
    } catch (e) {
      // Handle cases where time is not in h:mm a format (e.g., 5:30)
      if (!timeStr.contains(' ')) {
        final timeParts = timeStr.split(':');
        if (timeParts.length == 2) {
          final hour = int.tryParse(timeParts[0]) ?? 0;
          final minute = int.tryParse(timeParts[1]) ?? 0;
          return DateTime(2023, 1, 1, hour, minute);
        }
      }
      return DateTime(2023, 1, 1, 0, 0);
    }
  }

  List<DateTime> _getTimeSlots() {
    final slots = <DateTime>[];
    for (int hour = 0; hour < 24; hour++) {
      slots.add(DateTime(2023, 1, 1, hour, 0));
      slots.add(DateTime(2023, 1, 1, hour, 30));
    }
    return slots;
  }

  // --- New Booking Block Logic to Consolidate Cards (Issue 1 & 2) ---

  // Map to store which time slot index is occupied by which booking and how many slots it covers

  void _generateOccupiedSlotsMap(
      List<BookingHistory> bookings, List<DateTime> allTimeSlots) {
    _occupiedSlotsMap.clear();

    for (final booking in bookings) {
      // Convert status to lowercase to ensure we catch 'Cancelled', 'cancelled', 'CANCELLED'
      final String status = booking.status?.toLowerCase() ?? '';

      // FIX: If status is cancelled or refunded, SKIP this booking completely.
      // This ensures no card is drawn for this booking.
      if (status == 'cancelled' || status == 'refunded') {
        continue;
      }

      if (booking.bookedSlotList.isNotEmpty) {
        final startTimeStr = booking.bookedSlotList.first['start_time'];
        final startOfBooking = _parseTime(startTimeStr);
        final endTimeStr = booking.bookedSlotList.last['end_time'];
        final endOfBooking = _parseTime(endTimeStr);

        final durationInMinutes =
            endOfBooking.difference(startOfBooking).inMinutes;
        final durationSlots = (durationInMinutes / 30).round();

        final startIndex = allTimeSlots.indexWhere((time) =>
            time.hour == startOfBooking.hour &&
            time.minute == startOfBooking.minute);

        if (startIndex != -1) {
          _occupiedSlotsMap[startIndex] = {
            'booking': booking,
            'durationSlots': durationSlots,
          };
          for (int i = 1; i < durationSlots; i++) {
            _occupiedSlotsMap[startIndex + i] = {'covered': true};
          }
        }
      }
    }
  }

  // Helper to determine the consolidated height
  int _calculateSlotHeight(BookingHistory booking) {
    if (booking.bookedSlotList.isEmpty) return 0;

    final startTimeStr = booking.bookedSlotList.first['start_time'];
    final start = _parseTime(startTimeStr);

    final endTimeStr = booking.bookedSlotList.last['end_time'];
    final end = _parseTime(endTimeStr);

    final minutes = end.difference(start).inMinutes;
    // Each row in the UI represents a 30-minute slot, which is 70.0 height
    return (minutes / 30).round();
  }

  Widget _buildBookingContainer(
      BuildContext context, BookingHistory booking, int durationSlots) {
    // Fix the online check - compare with actual payment ID patterns
    final isOnline = booking.paymentId.isNotEmpty &&
        booking.paymentId.toLowerCase() != 'offline_mode' &&
        booking.paymentId != 'offline';

    final color = isOnline ? AppColors.tertiary3 : Colors.green;
    final darkColor = isOnline ? Colors.purple[400]! : Colors.green[400]!;

    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final startTimeStr = booking.bookedSlotList.first['start_time'] ?? '';
    final endTimeStr = booking.bookedSlotList.last['end_time'] ?? '';

    final actualHeight = durationSlots * 70.0;

    return GestureDetector(
      onTap: () async {
        final detailDate = DateFormat('d MMMM y').format(_selectedDate);

        await Get.to(() => BookingDetailsScreen(
              bookingId: booking.id,
              turfId: widget.turfDocid!.id,
              formatDate: detailDate,
            ));

        widget.onRefresh?.call();
      },
      child: Container(
        height: actualHeight,
        margin: const EdgeInsets.only(right: 8),
        decoration: BoxDecoration(
          color: color,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(6),
            bottomLeft: Radius.circular(6),
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              bottom: 0,
              child: Padding(
                padding: const EdgeInsets.all(8.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      booking.userId,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      '$startTimeStr - $endTimeStr',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Colors.white,
                          ),
                    ),
                    Text(
                      '₹${booking.totalAmount}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    // Add booking mode indicator
                    Container(
                      margin: const EdgeInsets.only(top: 4),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        isOnline ? 'Online' : 'Offline',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Colors.white,
                              fontSize: 10,
                            ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
                right: 0,
                top: 0,
                bottom: 0,
                child: Container(
                  height: actualHeight,
                  width: 15,
                  color: colors.surface,
                )),
            Positioned(
              right: 0,
              top: 0,
              bottom: 0,
              child: CustomPaint(
                size: Size(15, actualHeight),
                painter: TrianglePainter(color: darkColor),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dates = _getDates();
    final todayBookings = _getBookingsForDate(_selectedDate);
    final timeSlots = _getTimeSlots();

    // Generate the map defining occupied slots and their blocks
    _generateOccupiedSlotsMap(todayBookings, timeSlots);

    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Column(
        children: [
          // Month/year header
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              DateFormat('MMMM yyyy').format(_selectedDate),
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: colors.onSurface,
              ),
            ),
          ),
          const SizedBox(height: 10),

          // Date selector
          SizedBox(
            height: 50,
            child: ListView.builder(
              controller: _dateScrollController,
              scrollDirection: Axis.horizontal,
              itemCount: dates.length,
              itemBuilder: (context, index) {
                final date = dates[index];
                final isSelected = date.year == _selectedDate.year &&
                    date.month == _selectedDate.month &&
                    date.day == _selectedDate.day;
                final hasBookings = _getBookingsForDate(date).isNotEmpty;
                final isToday = date.year == DateTime.now().year &&
                    date.month == DateTime.now().month &&
                    date.day == DateTime.now().day;

                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedDate = date;
                      _scrollToCurrentTime();
                    });
                  },
                  child: Container(
                    width: 50,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.tertiary3
                          : isToday
                              ? colors.primary.withAlpha(100)
                              : colors.surface,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: hasBookings
                            ? colors.primary.withAlpha(100)
                            : Colors.transparent,
                        width: 2,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          DateFormat('EEE').format(date).substring(0, 1),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurface,
                          ),
                        ),
                        Text(
                          date.day.toString(),
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colors.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          // Booking type legend
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TextButton.icon(
                icon: const Icon(
                  Icons.radio_button_checked_rounded,
                  color: Colors.green,
                  size: 15,
                ),
                label: Text(
                  "Offline Booking",
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colors.onSurface,
                  ),
                ),
                onPressed: null,
              ),
              TextButton.icon(
                icon: const Icon(
                  Icons.radio_button_checked_rounded,
                  color: AppColors.tertiary3,
                  size: 15,
                ),
                label: Text(
                  "Online Booking",
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colors.onSurface,
                  ),
                ),
                onPressed: null,
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Time slots with bookings
          Expanded(
            child: ListView.builder(
              controller: _timeSlotController,
              itemCount: timeSlots.length,
              itemBuilder: (context, index) {
                final slotTime = timeSlots[index];
                final timeLabel = _formatTime(slotTime.hour, slotTime.minute);

                final occupiedData = _occupiedSlotsMap[index];

                final isCoveredByBlock = occupiedData?['covered'] == true;
                final isStartOfBookingBlock = occupiedData?['booking'] != null;

                // --- FIX 1: Skip rendering row content for intermediate slots ---
                if (isCoveredByBlock) {
                  return const SizedBox.shrink();
                }

                final isCurrentSlot =
                    _selectedDate.year == DateTime.now().year &&
                        _selectedDate.month == DateTime.now().month &&
                        _selectedDate.day == DateTime.now().day &&
                        slotTime.hour == DateTime.now().hour &&
                        slotTime.minute <= DateTime.now().minute &&
                        DateTime.now().minute < slotTime.minute + 30;

                // Determine height of the row: full height for the starting block,
                // fixed height for empty slots.
                final durationSlots = isStartOfBookingBlock
                    ? occupiedData!['durationSlots'] as int
                    : 1;

                final rowHeight = durationSlots * 70.0;

                return Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: SizedBox(
                    height: rowHeight,
                    child: Container(
                      decoration: BoxDecoration(
                        color: isCurrentSlot
                            ? colors.primary.withAlpha(30)
                            : Colors.transparent,
                        border: Border(
                          left: BorderSide(
                            color: isCurrentSlot
                                ? colors.primary
                                : Colors.transparent,
                            width: 3,
                          ),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SizedBox(
                            width: 80,
                            child: Padding(
                              padding: const EdgeInsets.only(left: 8.0),
                              child: Text(
                                timeLabel,
                                style: theme.textTheme.labelLarge?.copyWith(
                                  color: colors.onSurface,
                                ),
                              ),
                            ),
                          ),

                          // Render the consolidated block if it's the start
                          if (isStartOfBookingBlock)
                            Expanded(
                              child: _buildBookingContainer(
                                  context,
                                  occupiedData!['booking'] as BookingHistory,
                                  occupiedData['durationSlots'] as int),
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// import 'package:turf/screens/admin/templates/booking_template.dart';
// import 'package:turf/screens/owner/widgets/traingle_painter.dart';
// import 'package:turf/theme/app_color.dart';
// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:flutter/material.dart';
// import 'package:intl/intl.dart';

// class CalendarBookingView extends StatefulWidget {
//   final DocumentSnapshot? turfDocid;
//   final List<BookingHistory> bookings;

//   const CalendarBookingView({
//     super.key,
//     required this.turfDocid,
//     required this.bookings,
//   });

//   @override
//   State<CalendarBookingView> createState() => _CalendarBookingViewState();
// }

// class _CalendarBookingViewState extends State<CalendarBookingView> {
//   DateTime _selectedDate = DateTime.now();
//   final ScrollController _dateScrollController = ScrollController();
//   final ScrollController _timeSlotController = ScrollController();

//   @override
//   void initState() {
//     super.initState();
//     WidgetsBinding.instance.addPostFrameCallback((_) {
//       _scrollToSelectedDate();
//       _scrollToCurrentTime();
//     });
//   }

//   void _scrollToSelectedDate() {
//     final index = _getDates().indexWhere((date) =>
//         date.year == _selectedDate.year &&
//         date.month == _selectedDate.month &&
//         date.day == _selectedDate.day);

//     if (index != -1) {
//       final offset = index * 60.0;
//       _dateScrollController.animateTo(
//         offset,
//         duration: const Duration(milliseconds: 300),
//         curve: Curves.easeInOut,
//       );
//     }
//   }

//   void _scrollToCurrentTime() {
//     final now = DateTime.now();
//     if (_selectedDate.year == now.year &&
//         _selectedDate.month == now.month &&
//         _selectedDate.day == now.day) {
//       final hour = now.hour;
//       final minute = now.minute;
//       final slotIndex = hour * 2 + (minute >= 30 ? 1 : 0);
//       final offset = slotIndex * 50.0;
//       _timeSlotController.animateTo(
//         offset,
//         duration: const Duration(milliseconds: 300),
//         curve: Curves.easeInOut,
//       );
//     }
//   }

//   List<DateTime> _getDates() {
//     final now = DateTime.now();
//     final startDate = now.subtract(const Duration(days: 30));
//     final endDate = now.add(const Duration(days: 30));

//     return List.generate(
//       endDate.difference(startDate).inDays,
//       (i) => startDate.add(Duration(days: i)),
//     );
//   }

//   List<BookingHistory> _getBookingsForDate(DateTime date) {
//     return widget.bookings.where((booking) {
//       if (booking.date == null) return false;
//       final bookingDate = booking.date!.toDate();
//       return bookingDate.year == date.year &&
//           bookingDate.month == date.month &&
//           bookingDate.day == date.day;
//     }).toList();
//   }

//   String _formatTime(int hour, int minute) {
//     final time = DateTime(2023, 1, 1, hour, minute);
//     return DateFormat('h:mm a').format(time);
//   }

//   DateTime _parseTime(String timeStr) {
//     try {
//       final parts = timeStr.split(' ');
//       final timeParts = parts[0].split(':');
//       final hour = int.parse(timeParts[0]);
//       final minute = int.parse(timeParts[1]);
//       final period = parts[1].toLowerCase();

//       return DateTime(
//           2023,
//           1,
//           1,
//           period == 'pm' && hour != 12
//               ? hour + 12
//               : period == 'am' && hour == 12
//                   ? 0
//                   : hour,
//           minute);
//     } catch (e) {
//       return DateTime(2023, 1, 1, 0, 0);
//     }
//   }

//   List<DateTime> _getTimeSlots() {
//     final slots = <DateTime>[];
//     for (int hour = 0; hour < 24; hour++) {
//       slots.add(DateTime(2023, 1, 1, hour, 0));
//       slots.add(DateTime(2023, 1, 1, hour, 30));
//     }
//     return slots;
//   }

//   Map<DateTime, BookingHistory?> _getSlotBookingsMap(
//       List<BookingHistory> bookings, List<DateTime> slots) {
//     final slotBookings = <DateTime, BookingHistory?>{};

//     for (final booking in bookings) {
//       for (final slot in booking.bookedSlotList) {
//         if (slot['isbooked'] || slot['ishold']) {
//           final start = _parseTime(slot['start_time']);

//           // Create a new BookingHistory with only that slot
//           slotBookings[start] = BookingHistory(
//             id: booking.id,
//             date: booking.date,
//             turfId: booking.turfId,
//             noOfSlots: booking.noOfSlots,
//             pricePerHour: booking.pricePerHour,
//             totalAmount: booking.totalAmount,
//             paidAmount: booking.paidAmount,
//             userId: booking.userId,
//             paymentId: booking.paymentId,
//             usedCoupon: booking.usedCoupon,
//             bookedSlotList: [slot], // Only the current slot
//             isAdvance: booking.isAdvance,
//             pendingAmount: booking.pendingAmount,
//           );
//         }
//       }
//     }

//     return slotBookings;
//   }

//   int _calculateSlotHeight(BookingHistory booking) {
//     final slot = booking.bookedSlotList.first;
//     final start = _parseTime(slot['start_time']);
//     final end = _parseTime(slot['end_time']);
//     final minutes = end.difference(start).inMinutes;
//     return (minutes / 30).round(); // Each slot = 30 mins
//   }

//   Widget _buildBookingContainer(BookingHistory booking, int durationSlots) {
//     final isOnline = booking.paymentId != 'Offline_mode';
//     final color = isOnline ? AppColors.tertiary3 : Colors.green;
//     final darkColor = isOnline ? Colors.purple[400]! : Colors.green[400]!;
//     final theme = Theme.of(context);
//     final colors = theme.colorScheme;
//     return Container(
//       height: durationSlots * 50.0,
//       margin: const EdgeInsets.only(right: 8),
//       decoration: BoxDecoration(
//         color: color,
//         borderRadius: const BorderRadius.only(
//           topLeft: Radius.circular(6),
//           bottomLeft: Radius.circular(6),
//         ),
//       ),
//       child: Stack(
//         children: [
//           Positioned(
//             left: 0,
//             right: 0,
//             top: 0,
//             bottom: 0,
//             child: Padding(
//               padding: const EdgeInsets.all(8.0),
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 mainAxisAlignment: MainAxisAlignment.center,
//                 children: [
//                   Text(
//                     booking.userId,
//                     style: Theme.of(context).textTheme.bodyMedium?.copyWith(
//                           color: Colors.white,
//                           fontWeight: FontWeight.bold,
//                         ),
//                   ),
//                   Text(
//                     '₹${booking.totalAmount}',
//                     style: Theme.of(context).textTheme.bodySmall?.copyWith(
//                           color: Colors.white,
//                         ),
//                   ),
//                 ],
//               ),
//             ),
//           ),
//           Positioned(
//               right: 0,
//               top: 0,
//               bottom: 0,
//               child: Container(
//                 height: 50,
//                 width: 15,
//                 color: colors.surface,
//               )),
//           Positioned(
//             right: 0,
//             top: 0,
//             bottom: 0,
//             child: CustomPaint(
//               size: const Size(15, 15),
//               painter: TrianglePainter(color: darkColor),
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   @override
//   Widget build(BuildContext context) {
//     final dates = _getDates();
//     final todayBookings = _getBookingsForDate(_selectedDate);
//     final timeSlots = _getTimeSlots();
//     final slotBookings = _getSlotBookingsMap(todayBookings, timeSlots);
//     final theme = Theme.of(context);
//     final colors = theme.colorScheme;

//     return Padding(
//       padding: const EdgeInsets.all(8.0),
//       child: Column(
//         children: [
//           // Month/year header
//           Align(
//             alignment: Alignment.centerLeft,
//             child: Text(
//               DateFormat('MMMM yyyy').format(_selectedDate),
//               style: theme.textTheme.labelLarge?.copyWith(
//                 fontWeight: FontWeight.bold,
//                 color: colors.onSurface,
//               ),
//             ),
//           ),
//           const SizedBox(height: 10),

//           // Date selector
//           SizedBox(
//             height: 50,
//             child: ListView.builder(
//               controller: _dateScrollController,
//               scrollDirection: Axis.horizontal,
//               itemCount: dates.length,
//               itemBuilder: (context, index) {
//                 final date = dates[index];
//                 final isSelected = date.year == _selectedDate.year &&
//                     date.month == _selectedDate.month &&
//                     date.day == _selectedDate.day;
//                 final hasBookings = _getBookingsForDate(date).isNotEmpty;
//                 final isToday = date.year == DateTime.now().year &&
//                     date.month == DateTime.now().month &&
//                     date.day == DateTime.now().day;

//                 return GestureDetector(
//                   onTap: () {
//                     setState(() {
//                       _selectedDate = date;
//                       _scrollToCurrentTime();
//                     });
//                   },
//                   child: Container(
//                     width: 50,
//                     margin: const EdgeInsets.symmetric(horizontal: 4),
//                     decoration: BoxDecoration(
//                       color: isSelected
//                           ? AppColors.tertiary3
//                           : isToday
//                               ? colors.primary.withAlpha(100)
//                               : colors.surface,
//                       borderRadius: BorderRadius.circular(8),
//                       border: Border.all(
//                         color: hasBookings
//                             ? colors.primary.withAlpha(100)
//                             : Colors.transparent,
//                         width: 2,
//                       ),
//                     ),
//                     child: Column(
//                       mainAxisAlignment: MainAxisAlignment.center,
//                       children: [
//                         Text(
//                           DateFormat('EEE').format(date).substring(0, 1),
//                           style: theme.textTheme.bodySmall?.copyWith(
//                             color: colors.onSurface,
//                           ),
//                         ),
//                         Text(
//                           date.day.toString(),
//                           style: theme.textTheme.titleMedium?.copyWith(
//                             fontWeight: FontWeight.bold,
//                             color: colors.onSurface,
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),
//                 );
//               },
//             ),
//           ),

//           // Booking type legend
//           Row(
//             mainAxisAlignment: MainAxisAlignment.center,
//             children: [
//               TextButton.icon(
//                 icon: const Icon(
//                   Icons.radio_button_checked_rounded,
//                   color: Colors.green,
//                   size: 15,
//                 ),
//                 label: Text(
//                   "Offline Booking",
//                   style: theme.textTheme.labelMedium?.copyWith(
//                     color: colors.onSurface,
//                   ),
//                 ),
//                 onPressed: null,
//               ),
//               TextButton.icon(
//                 icon: const Icon(
//                   Icons.radio_button_checked_rounded,
//                   color: Colors.purple,
//                   size: 15,
//                 ),
//                 label: Text(
//                   "Online Booking",
//                   style: theme.textTheme.labelMedium?.copyWith(
//                     color: colors.onSurface,
//                   ),
//                 ),
//                 onPressed: null,
//               ),
//             ],
//           ),
//           const SizedBox(height: 10),

//           // Time slots with bookings
//           Expanded(
//             child: ListView.builder(
//               controller: _timeSlotController,
//               itemCount: timeSlots.length,
//               itemBuilder: (context, index) {
//                 final slotTime = timeSlots[index];
//                 final timeLabel = _formatTime(slotTime.hour, slotTime.minute);
//                 final isCurrentSlot =
//                     _selectedDate.year == DateTime.now().year &&
//                         _selectedDate.month == DateTime.now().month &&
//                         _selectedDate.day == DateTime.now().day &&
//                         slotTime.hour == DateTime.now().hour &&
//                         slotTime.minute <= DateTime.now().minute &&
//                         DateTime.now().minute < slotTime.minute + 30;

//                 final booking = slotBookings[slotTime];
//                 final isStartOfSlot = booking != null &&
//                     _parseTime(booking.bookedSlotList.firstWhere(
//                           (s) => s['isbooked'] || s['ishold'],
//                           orElse: () => booking.bookedSlotList.first,
//                         )['start_time']) ==
//                         slotTime;

//                 return Padding(
//                   padding: const EdgeInsets.all(8.0),
//                   child: SizedBox(
//                     height: 70,
//                     child: Container(
//                       decoration: BoxDecoration(
//                         color: isCurrentSlot
//                             ? colors.primary.withAlpha(30)
//                             : Colors.transparent,
//                         border: Border(
//                           left: BorderSide(
//                             color: isCurrentSlot
//                                 ? colors.primary
//                                 : Colors.transparent,
//                             width: 3,
//                           ),
//                         ),
//                       ),
//                       child: Row(
//                         crossAxisAlignment: CrossAxisAlignment.stretch,
//                         children: [
//                           SizedBox(
//                             width: 80,
//                             child: Padding(
//                               padding: const EdgeInsets.only(left: 8.0),
//                               child: Text(
//                                 timeLabel,
//                                 style: theme.textTheme.labelLarge?.copyWith(
//                                   color: colors.onSurface,
//                                 ),
//                               ),
//                             ),
//                           ),
//                           if (isStartOfSlot)
//                             Expanded(
//                               child: _buildBookingContainer(
//                                   booking, _calculateSlotHeight(booking)),
//                             ),
//                         ],
//                       ),
//                     ),
//                   ),
//                 );
//               },
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }
