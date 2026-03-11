// ignore_for_file: avoid_print

import 'package:turf/components/loading_progress_indicator.dart';
import 'package:turf/screens/owner/owner_screens/slot_bookings/slots_bookings_screen.dart';
import 'package:turf/screens/owner/widgets/turf_profile.dart';
import 'package:turf/theme/app_color.dart';
import 'package:flutter/material.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:turf/widgets/back_button.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class DailyBookingReports extends StatefulWidget {
  final String month;
  final String turfId;

  const DailyBookingReports(
      {super.key, required this.month, required this.turfId});

  @override
  State<DailyBookingReports> createState() => _DailyBookingReportsState();
}

class _DailyBookingReportsState extends State<DailyBookingReports> {
  late Map<int, double> dailyRevenue = {};
  late Map<int, int> dailySlots = {};
  late Map<int, double> dailyOfflineRevenue = {};
  late Map<int, int> dailyOfflineSlots = {};
  double totalRevenue = 0.0;
  int totalSlots = 0;
  int offlinerevenue = 0;
  int onlinerevenue = 0;
  double averageDailyRevenue = 0.0;
  double averageSlotRevenue = 0.0;
  int busiestDay = 0;
  double busiestDayRevenue = 0.0;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchBookingData();
  }

  Future<void> _fetchBookingData() async {
    try {
      print("=== Fetching Booking Data for Turf: ${widget.turfId} ===");

      final monthYear = widget.month.split(' ');
      final monthName = monthYear[0];
      final year = int.tryParse(monthYear[1]) ?? DateTime.now().year;
      final month = _getMonthNumber(monthName);
      final firstDay = DateTime(year, month, 1);
      final lastDay = DateTime(year, month + 1, 0);

      print("Month: $monthName ($month) | Year: $year");
      print("Date Range: $firstDay → $lastDay");

      dailyRevenue = {for (var day = 1; day <= lastDay.day; day++) day: 0.0};
      dailySlots = {for (var day = 1; day <= lastDay.day; day++) day: 0};
      dailyOfflineRevenue = {
        for (var day = 1; day <= lastDay.day; day++) day: 0.0
      };
      dailyOfflineSlots = {for (var day = 1; day <= lastDay.day; day++) day: 0};

      final querySnapshot = await FirebaseFirestore.instance
          .collection('Bookings-History')
          .where('turf_id', isEqualTo: widget.turfId)
          .where('date', isGreaterThanOrEqualTo: firstDay)
          .where('date', isLessThanOrEqualTo: lastDay)
          .get();

      print("Total Bookings Found: ${querySnapshot.docs.length}");

      for (final doc in querySnapshot.docs) {
        final data = doc.data();
        print("\n📄 Booking Doc ID: ${doc.id}");
        print("Raw Data: $data");

        final date = (data['date'] as Timestamp).toDate();
        final day = date.day;

        // Parse revenue
        double amount = 0.0;
        if (data['paid_amount'] != null) {
          if (data['paid_amount'] is num) {
            amount = (data['paid_amount'] as num).toDouble();
          } else if (data['paid_amount'] is String) {
            amount = double.tryParse(data['paid_amount'] as String) ?? 0.0;
          }
        }

        // Parse number of slots
        int slots = 0;
        if (data['no_of_slots'] != null) {
          if (data['no_of_slots'] is num) {
            slots = (data['no_of_slots'] as num).toInt();
          } else if (data['no_of_slots'] is String) {
            slots = int.tryParse(data['no_of_slots'] as String) ?? 0;
          }
        }

        // Check offline mode
        if (data['payment_id'] == 'Offline_mode') {
          print("💳 OFFLINE booking detected for Day $day");

          double offlineAmount = 0.0;
          if (data['paid_amount'] != null) {
            if (data['paid_amount'] is num) {
              offlineAmount = (data['paid_amount'] as num).toDouble();
            } else if (data['paid_amount'] is String) {
              offlineAmount =
                  double.tryParse(data['paid_amount'] as String) ?? 0.0;
            }
          }

          int offlineSlots = 0;
          if (data['no_of_slots'] != null) {
            if (data['no_of_slots'] is num) {
              offlineSlots = (data['no_of_slots'] as num).toInt();
            } else if (data['no_of_slots'] is String) {
              offlineSlots = int.tryParse(data['no_of_slots'] as String) ?? 0;
            }
          }

          dailyOfflineRevenue[day] =
              (dailyOfflineRevenue[day] ?? 0.0) + offlineAmount;
          dailyOfflineSlots[day] = (dailyOfflineSlots[day] ?? 0) + offlineSlots;

          print(
              "Offline Revenue Updated → Day $day: ₹${dailyOfflineRevenue[day]}");
          print("Offline Slots Updated → Day $day: ${dailyOfflineSlots[day]}");
        } else {}

        dailyRevenue[day] = (dailyRevenue[day] ?? 0.0) + amount;
        dailySlots[day] = (dailySlots[day] ?? 0) + slots;

        print("Revenue Updated → Day $day: ₹${dailyRevenue[day]}");
        print("Slots Updated → Day $day: ${dailySlots[day]}");
      }

      _calculateSummaryStats();
      print("✅ Summary Stats Calculated");
      print("📊 Daily Revenue: $dailyRevenue");
      print("📊 Daily Slots: $dailySlots");
      print("📊 Offline Revenue: $dailyOfflineRevenue");
      print("📊 Offline Slots: $dailyOfflineSlots");

      setState(() {
        isLoading = false;
      });
    } catch (e, stack) {
      print("❌ Error fetching data: $e");
      print(stack);
      setState(() {
        isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error fetching data: $e')),
      );
    }
  }

  int _getMonthNumber(String monthName) {
    try {
      return DateFormat('MMMM').parse(monthName).month;
    } catch (e) {
      try {
        return DateFormat('MMM').parse(monthName).month;
      } catch (e) {
        return DateTime.now().month;
      }
    }
  }

  void _calculateSummaryStats() {
    totalRevenue = dailyRevenue.values.fold(0.0, (sum, amount) => sum + amount);
    totalSlots = dailySlots.values.fold(0, (sum, slots) => sum + slots);

    final daysWithBookings =
        dailyRevenue.values.where((amount) => amount > 0).length;
    averageDailyRevenue =
        daysWithBookings > 0 ? totalRevenue / daysWithBookings : 0.0;
    averageSlotRevenue = totalSlots > 0 ? totalRevenue / totalSlots : 0.0;

    dailyRevenue.forEach((day, amount) {
      if (amount > busiestDayRevenue) {
        busiestDay = day;
        busiestDayRevenue = amount;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: AppColors.tertiary3,
        elevation: 0,
        leading: const BackButtonWidget(
          color: Colors.white,
        ),
        title: Text(
          'Revenue',
          style: CustomTextStyle.bodyLarge(context).copyWith(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          TurfProfile(turfId: widget.turfId),
        ],
      ),
      body: isLoading
          ? const Center(child: LoadingProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(8.0),
              child: Column(
                children: [
                  // _buildSummaryCards(),
                  // const SizedBox(
                  //   height: 24,
                  // ),
                  _buildCalendarView(),
                ],
              ),
            ),
    );
  }

  Widget _buildSummaryCards() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Monthly Summary',
              style: CustomTextStyle.titleMedium(context).copyWith(
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            const SizedBox(height: 12),
            _buildStatRow(
              'Total Revenue:',
              '₹${totalRevenue.toStringAsFixed(2)}',
              isHighlighted: true,
            ),
            _buildStatRow(
              'Total Slots Booked:',
              '$totalSlots slots',
            ),
            _buildStatRow(
              'Avg. Daily Revenue:',
              '₹${averageDailyRevenue.toStringAsFixed(2)}',
            ),
            _buildStatRow(
              'Avg. Revenue per Slot:',
              '₹${averageSlotRevenue.toStringAsFixed(2)}',
            ),
            _buildStatRow(
              'Busiest Day:',
              '${_getFormattedDate(busiestDay)} (₹${busiestDayRevenue.toStringAsFixed(2)})',
              isHighlighted: true,
            ),
          ],
        ),
      ),
    );
  }

  String _getFormattedDate(int day) {
    if (day == 0) return 'None';
    final monthYear = widget.month.split(' ');
    return '$day${_getDaySuffix(day)} ${monthYear[0]}';
  }

  Widget _buildStatRow(String label, String value,
      {bool isHighlighted = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: CustomTextStyle.bodyMedium(context)),
          Text(value,
              style: CustomTextStyle.bodyMedium(context).copyWith(
                fontWeight: isHighlighted ? FontWeight.bold : FontWeight.normal,
                color: isHighlighted
                    ? Theme.of(context).colorScheme.primary
                    : Colors.black87,
              )),
        ],
      ),
    );
  }

  Widget _buildCalendarView() {
    final monthYear = widget.month.split(' ');
    final monthName = monthYear[0];
    final year = int.tryParse(monthYear[1]) ?? DateTime.now().year;
    final monthNumber = _getMonthNumber(monthName);
    final firstDay = DateTime(year, monthNumber, 1);
    final lastDay = DateTime(year, monthNumber + 1, 0);
    final daysInMonth = lastDay.day;
    final startingWeekday = firstDay.weekday % 7; // Sunday = 0

    // Calculate number of rows needed
    final totalCells = startingWeekday + daysInMonth;
    final rows = (totalCells / 7).ceil();

    return Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Month header
          SizedBox(
            height: MediaQuery.sizeOf(context).height * .05,
            child: Stack(
              children: [
                Positioned(
                    left: 30,
                    top: 0,
                    child: Container(
                      height: MediaQuery.sizeOf(context).height * .05,
                      width: MediaQuery.sizeOf(context).width * .13,
                      decoration: BoxDecoration(
                          color: AppColors.tertiary3,
                          border: Border(
                              bottom: BorderSide(
                                  color:
                                      Theme.of(context).colorScheme.surface))),
                    )),
                Positioned(
                    right: 30,
                    top: 0,
                    child: Container(
                      height: MediaQuery.sizeOf(context).height * .05,
                      width: MediaQuery.sizeOf(context).width * .13,
                      decoration: BoxDecoration(
                          color: AppColors.tertiary3,
                          border: Border(
                              bottom: BorderSide(
                                  color:
                                      Theme.of(context).colorScheme.surface))),
                    )),
              ],
            ),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 8),
            color: AppColors.tertiary3,
            child: Center(
              child: Text(
                widget.month,
                style: CustomTextStyle.titleLarge(context).copyWith(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          // Weekday headers
          Container(
            color: Theme.of(context).colorScheme.onSurface,
            child: Row(
              children: ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat']
                  .map((day) => Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          margin: const EdgeInsets.all(0.5),
                          color: Theme.of(context)
                              .colorScheme
                              .surfaceContainerHigh,
                          child: Center(
                            child: Text(
                              day,
                              style: CustomTextStyle.bodyMedium(context)
                                  .copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface),
                            ),
                          ),
                        ),
                      ))
                  .toList(),
            ),
          ),
          // Calendar grid
          Expanded(
            child: ClipRRect(
              borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(12),
                  bottomRight: Radius.circular(12)),
              child: Container(
                color: Theme.of(context).colorScheme.onSurface,
                child: Column(
                  children: List.generate(rows, (rowIndex) {
                    return Expanded(
                      child: Row(
                        children: List.generate(7, (columnIndex) {
                          final dayNumber = (rowIndex * 7) +
                              columnIndex -
                              startingWeekday +
                              1;
                          final isCurrentMonth =
                              dayNumber > 0 && dayNumber <= daysInMonth;

                          if (!isCurrentMonth) {
                            return Expanded(
                              child: Container(
                                margin: const EdgeInsets.all(0.5),
                                decoration: BoxDecoration(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .surfaceContainerHigh,
                                ),
                              ),
                            );
                          }

                          // Online data
                          final hasRevenue = dailyRevenue[dayNumber]! > 0;
                          final revenue = dailyRevenue[dayNumber]!;
                          final slots = dailySlots[dayNumber]!;
                          final hours = slots / 2;

                          // Offline data
                          final hasOfflineRevenue =
                              (dailyOfflineRevenue[dayNumber] ?? 0) > 0;
                          final offlineRevenue =
                              dailyOfflineRevenue[dayNumber] ?? 0;
                          final offlineSlots =
                              dailyOfflineSlots[dayNumber] ?? 0;
                          final offlineHours = offlineSlots / 2;

                          return Expanded(
                            child: GestureDetector(
                              onTap: () => _showDayDetails(dayNumber),
                              child: Container(
                                margin: const EdgeInsets.all(0.5),
                                decoration: BoxDecoration(
                                  color: hasRevenue || hasOfflineRevenue
                                      ? const Color.fromARGB(155, 187, 104, 255)
                                      : Theme.of(context)
                                          .colorScheme
                                          .surfaceContainerHigh,
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(4.0),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      // Day number
                                      Text(
                                        dayNumber.toString(),
                                        style:
                                            CustomTextStyle.bodyMedium(context)
                                                .copyWith(
                                          color:
                                              (hasRevenue || hasOfflineRevenue)
                                                  ? Colors.white
                                                  : Colors.grey,
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),

                                      // Online data display
                                      if (hasRevenue) ...[
                                        const SizedBox(height: 2),
                                        Center(
                                          child: Text(
                                            '${hours.toStringAsFixed(0)} hrs',
                                            style: CustomTextStyle.bodyMedium(
                                                    context)
                                                .copyWith(
                                              color: Colors.white,
                                              fontSize: 9,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ),
                                        Center(
                                          child: Text(
                                            '₹${revenue.toStringAsFixed(0)}',
                                            style: CustomTextStyle.bodyMedium(
                                                    context)
                                                .copyWith(
                                              color: Colors.white,
                                              fontSize: 10,
                                            ),
                                          ),
                                        ),
                                      ],

                                      // Offline data display
                                      if (hasOfflineRevenue) ...[
                                        const SizedBox(height: 2),
                                        Center(
                                          child: Text(
                                            '${offlineHours.toStringAsFixed(0)} hrs (Offline)',
                                            style: CustomTextStyle.bodyMedium(
                                                    context)
                                                .copyWith(
                                              color: const Color.fromARGB(
                                                  255, 4, 243, 12),
                                              fontSize: 9,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ),
                                        Center(
                                          child: Text(
                                            '₹${offlineRevenue.toStringAsFixed(0)}',
                                            style: CustomTextStyle.bodyMedium(
                                                    context)
                                                .copyWith(
                                              color: const Color.fromARGB(
                                                  255, 4, 243, 12),
                                              fontSize: 10,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                    );
                  }),
                ),
              ),
            ),
          )
        ],
      ),
    );
  }

  void _showDayDetails(int day) {
    final monthYear = widget.month.split(' ');
    final monthName = monthYear[0];
    final year = int.tryParse(monthYear[1]) ?? DateTime.now().year;
    final monthNumber = _getMonthNumber(monthName);
    final date = DateTime(year, monthNumber, day);
    final formattedDate = DateFormat('MMMM d, y').format(date);

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => BookedSlotsScreen(
          turfId: widget.turfId,
          date: date,
          formattedDate: formattedDate,
        ),
      ),
    );
  }

  String _getDaySuffix(int day) {
    if (day >= 11 && day <= 13) return 'th';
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
}
