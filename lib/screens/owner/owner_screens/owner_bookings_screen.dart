import 'package:turf/components/loading_progress_indicator.dart';
import 'package:turf/screens/owner/widgets/turf_profile.dart';
import 'package:turf/theme/app_color.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:turf/widgets/back_button.dart';
import 'package:turf/screens/owner/owner_screens/owner_daywise_booking_screen.dart';

class MonthlyBookingReports extends StatefulWidget {
  final String turfId;
  const MonthlyBookingReports({super.key, required this.turfId});

  @override
  State<MonthlyBookingReports> createState() => _MonthlyBookingReportsState();
}

class _MonthlyBookingReportsState extends State<MonthlyBookingReports> {
  int _selectedTabIndex = 0;
  List<Map<String, dynamic>> bookingData = [];
  bool isLoading = true;
  String errorMessage = '';

  @override
  void initState() {
    super.initState();
    _fetchBookingData();
  }

  Future<void> _fetchBookingData() async {
    setState(() {
      isLoading = true;
      errorMessage = '';
    });

    final monthsToFetch = _getMonthsToFetch();
    final now = DateTime.now();
    final startDate = DateTime(now.year, now.month - monthsToFetch + 1, 1);

    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('Bookings-History')
          .where('turf_id', isEqualTo: widget.turfId)
          .where('date', isGreaterThanOrEqualTo: startDate)
          .get();

      final tempData = <Map<String, dynamic>>[];
      final monthlySlots = <String, int>{};
      final monthlyRevenue = <String, double>{};

      for (var doc in snapshot.docs) {
        final data = doc.data();

        // Parse date
        final date = (data['date'] as Timestamp?)?.toDate();
        if (date == null) {
          debugPrint("Invalid or missing date in document: ${doc.id}");
          continue;
        }

        final monthYear = '${_getMonthName(date.month)} ${date.year}';

        /// --- SLOT PARSING ---
        int totalSlots = 0;
        final rawSlots = data['no_of_slots'];

        if (rawSlots is int) {
          totalSlots = rawSlots;
        } else if (rawSlots is double) {
          totalSlots = rawSlots.toInt();
        } else if (rawSlots is String) {
          final cleaned = rawSlots.split('.').first;
          totalSlots = int.tryParse(cleaned) ?? 0;
        } else if (rawSlots is List) {
          for (var slot in rawSlots) {
            if (slot is int) {
              totalSlots += slot;
            } else if (slot is double) {
              totalSlots += slot.toInt();
            } else if (slot is String) {
              final cleaned = slot.split('.').first;
              totalSlots += int.tryParse(cleaned) ?? 0;
            }
          }
        }

        debugPrint('Parsed Slots [$monthYear] => $totalSlots');

        monthlySlots.update(
          monthYear,
          (value) => value + totalSlots,
          ifAbsent: () => totalSlots,
        );

        /// --- AMOUNT PARSING ---
        final rawAmount = data['paid_amount'];
        double parsedAmount = 0.0;
        if (rawAmount is num) {
          parsedAmount = rawAmount.toDouble();
        } else if (rawAmount is String) {
          parsedAmount = double.tryParse(rawAmount) ?? 0.0;
        }

        debugPrint('Parsed Amount [$monthYear]: $parsedAmount');

        monthlyRevenue.update(
          monthYear,
          (value) => value + parsedAmount,
          ifAbsent: () => parsedAmount,
        );
      }

      for (var entry in monthlyRevenue.entries) {
        final monthYear = entry.key;
        final amount = entry.value;
        final slots = monthlySlots[monthYear] ?? 0;
        final monthDate = _parseMonthYear(monthYear);

        tempData.add({
          'month': monthYear,
          'formattedMonth':
              '${_getMonthName(monthDate.month)} ${monthDate.year}',
          'slots': slots,
          'amount': amount,
          'formattedAmount': NumberFormat('#,##0').format(amount),
        });

        debugPrint(
            'Final Summary [$monthYear] => Slots: $slots, Revenue: $amount');
      }

      tempData.sort((a, b) {
        final aDate = _parseMonthYear(a['month'] ?? '');
        final bDate = _parseMonthYear(b['month'] ?? '');
        return bDate.compareTo(aDate);
      });

      setState(() {
        bookingData = tempData;
        isLoading = false;
      });
    } catch (e) {
      debugPrint("Error fetching booking data: $e");
      setState(() {
        isLoading = false;
        errorMessage = 'Error fetching data: ${e.toString()}';
      });
    }
  }

  int _getMonthsToFetch() {
    switch (_selectedTabIndex) {
      case 0:
        return 3;
      case 1:
        return 6;
      case 2:
        return 12;
      default:
        return 3;
    }
  }

  String _getMonthName(int month) {
    debugPrint("🗓️ Getting Month Name for: $month");
    if (month < 1 || month > 12) {
      debugPrint(
          "❌ Month Error: Invalid month number $month. Defaulting to 'Jan'.");
      return 'Jan';
    }
    return [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ][month - 1];
  }

  DateTime _parseMonthYear(String monthYear) {
    debugPrint("🗓️ Parsing MonthYear: '$monthYear'");
    final parts = monthYear.split(' ');
    if (parts.length != 2) {
      debugPrint("❌ Parse Error: Invalid parts. Defaulting to now.");
      return DateTime.now();
    }

    final monthIndex = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ].indexOf(parts[0]);

    if (monthIndex == -1) {
      debugPrint(
          "❌ Parse Error: Month '${parts[0]}' not found. Defaulting to now.");
      return DateTime.now();
    }

    final month = monthIndex + 1;
    final year = int.tryParse(parts[1]) ?? DateTime.now().year;

    debugPrint("✅ Parsed Date: $year-$month-01");
    return DateTime(year, month);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.tertiary3,
        actions: [
          TurfProfile(turfId: widget.turfId),
        ],
        leading: const BackButtonWidget(
          color: Colors.white,
        ),
        title: Text(
          'Revenue Reports',
          style: CustomTextStyle.bodyLarge(context).copyWith(
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            const SizedBox(height: 20),
            _buildTabBar(),
            const SizedBox(height: 40),
            _buildContent(),
          ],
        ),
      ),
    );
  }

  Widget _buildContent() {
    if (isLoading) {
      return const Center(child: LoadingProgressIndicator());
    }

    if (errorMessage.isNotEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Text(
            errorMessage,
            style: CustomTextStyle.bodyMedium(context).copyWith(
              color: Theme.of(context).colorScheme.error,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    if (bookingData.isEmpty) {
      return Center(
        child: Text(
          'No bookings data available',
          style: CustomTextStyle.bodyMedium(context).copyWith(
            color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
          ),
        ),
      );
    }

    return Wrap(
      spacing: 16,
      runSpacing: 24,
      alignment: WrapAlignment.center,
      children: bookingData.map((data) {
        return GestureDetector(
          onTap: () {
            Get.to(() => DailyBookingReports(
                  month: data['formattedMonth'] ?? 'N/A',
                  turfId: widget.turfId,
                ));
          },
          child: _buildCalendarCard(
            context,
            month: data['formattedMonth'] ?? 'N/A',
            slots: data['slots'].toString(),
            amount: data['formattedAmount'] ?? '0',
          ),
        );
      }).toList(),
    );
  }

  Widget _buildTabBar() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _buildTabButton('3 Months', 0),
        _buildTabButton('6 Months', 1),
        _buildTabButton('12 Months', 2),
      ],
    );
  }

  Widget _buildTabButton(String text, int index) {
    final isSelected = _selectedTabIndex == index;
    return TextButton(
      onPressed: () {
        setState(() {
          _selectedTabIndex = index;
        });
        _fetchBookingData();
      },
      style: TextButton.styleFrom(
        backgroundColor: isSelected
            ? AppColors.tertiary3
            : Theme.of(context).colorScheme.surfaceContainerHigh,
        foregroundColor: isSelected
            ? Colors.white
            : Theme.of(context).colorScheme.onSurfaceVariant,
        shape: RoundedRectangleBorder(
          side: BorderSide(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            width: 1,
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      ),
      child: Text(
        text,
        style: CustomTextStyle.bodyMedium(context).copyWith(
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          color: isSelected
              ? Colors.white
              : Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }

  Widget _buildCalendarCard(
    BuildContext context, {
    required String month,
    required String slots,
    required String amount,
  }) {
    final hours = (int.tryParse(slots) != null
        ? (int.parse(slots) / 2).toStringAsFixed(0)
        : '0');

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: 105,
          height: 100,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerHigh,
            borderRadius: const BorderRadius.only(
              bottomLeft: Radius.circular(5),
              bottomRight: Radius.circular(5),
            ),
            border: Border.all(
              color: AppColors.tertiary3,
              width: 3,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.2),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Stack(
            children: [
              // Month header
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: Container(
                  height: 28,
                  decoration: BoxDecoration(
                    color: AppColors.tertiary3,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    month,
                    style: CustomTextStyle.bodySmall(context).copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              // Hours in center
              Center(
                child: Text(
                  '$hours Hours',
                  style: CustomTextStyle.titleMedium(context).copyWith(
                    color: Theme.of(context).colorScheme.onSecondaryContainer,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              // Amount at bottom
              Positioned(
                bottom: 10,
                left: 0,
                right: 0,
                child: Text(
                  '₹$amount',
                  textAlign: TextAlign.center,
                  style: CustomTextStyle.titleMedium(context).copyWith(
                    fontWeight: FontWeight.w500,
                    fontSize: 16,
                    color: Theme.of(context).colorScheme.onSecondaryContainer,
                  ),
                ),
              ),
            ],
          ),
        ),
        // Top decorative elements
        Positioned(
          top: -15,
          left: 10,
          child: Container(
            height: 25,
            width: 20,
            decoration: BoxDecoration(
              color: AppColors.tertiary3,
            ),
          ),
        ),
        Positioned(
          top: -15,
          right: 10,
          child: Container(
            height: 25,
            width: 20,
            decoration: BoxDecoration(
              color: AppColors.tertiary3,
            ),
          ),
        ),
      ],
    );
  }
}
