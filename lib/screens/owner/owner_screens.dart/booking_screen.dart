import 'package:turf/components/loading_progress_indicator.dart';
import 'package:turf/components/network_check/network_status_helper.dart';
import 'package:turf/components/network_check/network_widget.dart';
import 'package:turf/screens/admin/templates/booking_template.dart';
import 'package:turf/screens/admin/templates/turf_template.dart';
import 'package:turf/screens/owner/owner_screens.dart/block_slots.dart';
import 'package:turf/screens/owner/widgets/calender_booking_view.dart';
import 'package:turf/screens/user/booking/user_booking_screen.dart';
import 'package:turf/theme/app_color.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:turf/theme/gradiant_elevated_button.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_charts/charts.dart';

class OwnerBookingScreen extends StatefulWidget {
  const OwnerBookingScreen({super.key, required this.turf});
  final TurfTemplate turf;

  @override
  State<OwnerBookingScreen> createState() => _OwnerBookingScreenState();
}

class _OwnerBookingScreenState extends State<OwnerBookingScreen> {
  late Future<List<BookingHistory>> _bookingHistoryFuture;
  int? currentExpandedIndex;
  DateTimeRange? _selectedDateRange;
  final bool _showGraphs = false;

  Future<List<BookingHistory>> _fetchBookingHistory() async {
    try {
      Query bookingHistoryQuery = FirebaseFirestore.instance
          .collection('Bookings-History')
          .where('turf_id', isEqualTo: widget.turf.docId.id);

      // Apply date range filter if selected
      if (_selectedDateRange != null) {
        bookingHistoryQuery = bookingHistoryQuery
            .where('date', isGreaterThanOrEqualTo: _selectedDateRange!.start)
            .where('date', isLessThanOrEqualTo: _selectedDateRange!.end);
      }

      final bookingHistoryRef = await bookingHistoryQuery.get();

      // Sort the documents locally by date
      final docs = bookingHistoryRef.docs;
      docs.sort((a, b) {
        final dateA = a['date'] as Timestamp?;
        final dateB = b['date'] as Timestamp?;
        return dateB!.compareTo(dateA!); // Descending order
      });

      return Future.wait(docs.map((doc) => BookingHistory.fromFirestore(doc)));
    } catch (e) {
      print('Error fetching booking history: $e');
      return [];
    }
  }

  @override
  void initState() {
    super.initState();
    _bookingHistoryFuture = _fetchBookingHistory();
    // Initialize with last 30 days range
    final endDate = DateTime.now();
    final startDate = endDate.subtract(const Duration(days: 30));
    _selectedDateRange = DateTimeRange(start: startDate, end: endDate);
  }

  Future<void> _selectDateRange(BuildContext context) async {
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDateRange: _selectedDateRange,
    );
    if (picked != null && picked != _selectedDateRange) {
      setState(() {
        _selectedDateRange = picked;
        _bookingHistoryFuture = _fetchBookingHistory();
      });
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
    final isTablet = MediaQuery.of(context).size.width > 600;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          backgroundColor: AppColors.tertiary3,
          title: Text(
            'Bookings',
            style: CustomTextStyle.titleMedium(context).copyWith(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
          actions: [
            Row(
              children: [
                IconButton(
                  color: Colors.white,
                  onPressed: () {
                    // Navigate to BlockSlotsScreen
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => BlockSlotsScreen(
                          turfId: widget
                              .turf.docId, // Use the docId from TurfTemplate
                          turfSize: widget.turf
                              .turfSize, // Use the turfSize from TurfTemplate Now this should work
                        ),
                      ),
                    );
                  },
                  icon: Icon(Icons.block_outlined),
                ),
                IconButton(
                    color: Colors.white,
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => UserBookingScreen(
                            turfId: widget.turf.docId,
                            turfSize: widget.turf.turfSize,
                          ),
                        ),
                      );
                    },
                    icon: const Icon(
                      Icons.add,
                      color: Colors.white,
                    )),
              ],
            )
          ],
          bottom: const TabBar(
            tabs: [
              Tab(
                icon: Icon(
                  Icons.calendar_month,
                  color: Colors.white,
                ),
              ),
              Tab(
                icon: Icon(
                  Icons.list,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            //Calender
            RefreshIndicator(
              onRefresh: () async {
                setState(() {
                  _bookingHistoryFuture = _fetchBookingHistory();
                });
                await _bookingHistoryFuture;
              },
              child: FutureBuilder<List<BookingHistory>>(
                future: _bookingHistoryFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: LoadingProgressIndicator());
                  } else if (snapshot.hasError) {
                    return Center(child: Text('Error: ${snapshot.error}'));
                  } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
                    return const Center(
                        child: Text('No booking history found.'));
                  }

                  return CalendarBookingView(
                    turfDocid: widget.turf.docId,
                    bookings: snapshot.data!,
                    onRefresh: () {
                      setState(() {
                        _bookingHistoryFuture = _fetchBookingHistory();
                      });
                    },
                  );
                },
              ),
            ),
            //List
            RefreshIndicator(
              onRefresh: () async {
                setState(() {
                  _bookingHistoryFuture = _fetchBookingHistory();
                });
                await _bookingHistoryFuture;
              },
              child: FutureBuilder<List<BookingHistory>>(
                future: _bookingHistoryFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: LoadingProgressIndicator());
                  } else if (snapshot.hasError) {
                    return Center(
                      child: Text(
                        'Error: ${snapshot.error}',
                        style: CustomTextStyle.bodyMedium(context).copyWith(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    );
                  } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'No booking history found.',
                            style: CustomTextStyle.bodyMedium(context).copyWith(
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                          ),
                          if (_selectedDateRange != null)
                            Text(
                              'Date range: ${DateFormat('MMM dd, yyyy').format(_selectedDateRange!.start)} - ${DateFormat('MMM dd, yyyy').format(_selectedDateRange!.end)}',
                              style:
                                  CustomTextStyle.bodySmall(context).copyWith(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurface
                                    .withOpacity(0.7),
                              ),
                            ),
                        ],
                      ),
                    );
                  }

                  final bookingHistory = snapshot.data!;
                  final today = DateTime.now();
                  final todayDate =
                      DateTime(today.year, today.month, today.day);

                  // Calculate overall totals
                  double overallOnlineTotalAmount = 0.0;
                  int overallOnlineBookingCount = 0;
                  double overallOfflineTotalAmount = 0.0;
                  int overallOfflineBookingCount = 0;

                  // Filter bookings for today
                  final todayBookings = bookingHistory.where((booking) {
                    final bookingDate = DateTime(
                      booking.date!.toDate().year,
                      booking.date!.toDate().month,
                      booking.date!.toDate().day,
                    );
                    return bookingDate == todayDate;
                  }).toList();

                  // Calculate today's progress
                  double todayOnlineTotalAmount = 0.0;
                  int todayOnlineAdvancePayCount = 0;
                  int todayOnlineFullPayCount = 0;

                  double todayOfflineTotalAmount = 0.0;
                  int todayOfflineAdvancePayCount = 0;
                  int todayOfflineFullPayCount = 0;

                  // Prepare data for charts
                  Map<String, double> monthlyOnlineData = {};
                  Map<String, double> monthlyOfflineData = {};
                  Map<String, double> dailyOnlineData = {};
                  Map<String, double> dailyOfflineData = {};

                  for (var booking in bookingHistory) {
                    final bookingDate = booking.date!.toDate();
                    final monthKey = DateFormat('MMM yyyy').format(bookingDate);
                    final dayKey = DateFormat('MMM dd').format(bookingDate);

                    if (booking.paymentId != 'Offline_mode') {
                      overallOnlineTotalAmount +=
                          double.parse(booking.totalAmount);
                      overallOnlineBookingCount++;

                      // Monthly data
                      monthlyOnlineData[monthKey] =
                          (monthlyOnlineData[monthKey] ?? 0) +
                              double.parse(booking.totalAmount);

                      // Daily data
                      dailyOnlineData[dayKey] = (dailyOnlineData[dayKey] ?? 0) +
                          double.parse(booking.totalAmount);

                      // Today's data
                      final bookingDateOnly = DateTime(
                        bookingDate.year,
                        bookingDate.month,
                        bookingDate.day,
                      );
                      if (bookingDateOnly == todayDate) {
                        todayOnlineTotalAmount +=
                            double.parse(booking.totalAmount);
                        if (booking.isAdvance) {
                          todayOnlineAdvancePayCount++;
                        } else {
                          todayOnlineFullPayCount++;
                        }
                      }
                    } else if ((booking.paymentId) == 'Offline_mode') {
                      overallOfflineTotalAmount +=
                          double.parse(booking.totalAmount);
                      overallOfflineBookingCount++;

                      // Monthly data
                      monthlyOfflineData[monthKey] =
                          (monthlyOfflineData[monthKey] ?? 0) +
                              double.parse(booking.totalAmount);

                      // Daily data
                      dailyOfflineData[dayKey] =
                          (dailyOfflineData[dayKey] ?? 0) +
                              double.parse(booking.totalAmount);

                      // Today's data
                      final bookingDateOnly = DateTime(
                        bookingDate.year,
                        bookingDate.month,
                        bookingDate.day,
                      );
                      if (bookingDateOnly == todayDate) {
                        todayOfflineTotalAmount +=
                            double.parse(booking.totalAmount);
                        if (booking.isAdvance) {
                          todayOfflineAdvancePayCount++;
                        } else {
                          todayOfflineFullPayCount++;
                        }
                      }
                    }
                  }

                  // Filter out today's date from uniqueDates
                  List<DateTime> uniqueDates = bookingHistory
                      .map((e) => e.date!.toDate())
                      .map((dateTime) =>
                          DateTime(dateTime.year, dateTime.month, dateTime.day))
                      .toSet()
                      .toList();

                  uniqueDates.remove(todayDate); // Remove today's date
                  uniqueDates.sort((a, b) => b.compareTo(a));

                  if (_showGraphs) {
                    return _buildAnalyticsView(
                      context,
                      isTablet,
                      monthlyOnlineData: monthlyOnlineData,
                      monthlyOfflineData: monthlyOfflineData,
                      dailyOnlineData: dailyOnlineData,
                      dailyOfflineData: dailyOfflineData,
                      overallOnlineTotalAmount: overallOnlineTotalAmount,
                      overallOfflineTotalAmount: overallOfflineTotalAmount,
                      overallOnlineBookingCount: overallOnlineBookingCount,
                      overallOfflineBookingCount: overallOfflineBookingCount,
                    );
                  }

                  return ListView(
                    padding: const EdgeInsets.symmetric(
                        vertical: 16, horizontal: 16),
                    children: [
                      // Overall Summary Card
                      Card(
                        elevation: 4,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.summarize,
                                      color: AppColors.primary),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Overall',
                                    style: CustomTextStyle.bodyLarge(context)
                                        .copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface,
                                    ),
                                  ),
                                  const Spacer(),
                                  if (_selectedDateRange != null)
                                    GradientButton(
                                        onPressed: () =>
                                            _selectDateRange(context),
                                        widget: Text(
                                          '${DateFormat('MMM dd').format(_selectedDateRange!.start)} - ${DateFormat('MMM dd').format(_selectedDateRange!.end)}',
                                        ))
                                ],
                              ),
                              const SizedBox(height: 16),
                              Row(
                                children: [
                                  Expanded(
                                    child: _summaryCard(
                                      context,
                                      'Online Total',
                                      '₹ ${overallOnlineTotalAmount.toStringAsFixed(2)}',
                                      'Bookings: $overallOnlineBookingCount',
                                      Theme.of(context).colorScheme.primary,
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: _summaryCard(
                                      context,
                                      'Offline Total',
                                      '₹ ${overallOfflineTotalAmount.toStringAsFixed(2)}',
                                      'Bookings: $overallOfflineBookingCount',
                                      Theme.of(context).colorScheme.primary,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Center(
                                child: _summaryCard(
                                  context,
                                  'Grand Total',
                                  '₹ ${(overallOnlineTotalAmount + overallOfflineTotalAmount).toStringAsFixed(2)}',
                                  'Total Bookings: ${overallOnlineBookingCount + overallOfflineBookingCount}',
                                  Theme.of(context).colorScheme.primary,
                                  width: isTablet ? 400 : 250,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Today's Progress Section
                      Card(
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
                                'Today\'s Bookings',
                                style:
                                    CustomTextStyle.bodyLarge(context).copyWith(
                                  fontWeight: FontWeight.bold,
                                  color:
                                      Theme.of(context).colorScheme.onSurface,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(8.0),
                                  child: Column(
                                    children: [
                                      Row(
                                        children: [
                                          const Icon(
                                            FluentIcons.money_20_filled,
                                            color: AppColors.primary,
                                          ),
                                          const SizedBox(width: 8),
                                          Text('Total Amount',
                                              style: CustomTextStyle.bodyMedium(
                                                      context)
                                                  .copyWith(
                                                fontWeight: FontWeight.bold,
                                                color: Theme.of(context)
                                                    .colorScheme
                                                    .onSurface,
                                              )),
                                        ],
                                      ),
                                      Center(
                                        child: Text(
                                          '₹ ${todayOnlineTotalAmount + todayOfflineTotalAmount}',
                                          style: CustomTextStyle.titleMedium(
                                                  context)
                                              .copyWith(
                                                  fontWeight: FontWeight.bold,
                                                  color: Theme.of(context)
                                                      .colorScheme
                                                      .primary),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              // Online Booking Progress
                              Row(
                                children: [
                                  Icon(Icons.online_prediction_rounded,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .primary),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Online Booking',
                                    style: CustomTextStyle.bodyMedium(context)
                                        .copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface,
                                    ),
                                  ),
                                ],
                              ),
                              Padding(
                                padding: const EdgeInsets.only(left: 16.0),
                                child: Column(
                                  children: [
                                    _bookingDetailRow(
                                      context,
                                      'Total Amount',
                                      '₹ $todayOnlineTotalAmount',
                                      color:
                                          Theme.of(context).colorScheme.primary,
                                    ),
                                    _bookingDetailRow(
                                      context,
                                      'Advance Payment',
                                      todayOnlineAdvancePayCount.toString(),
                                    ),
                                    _bookingDetailRow(
                                      context,
                                      'Full Payment',
                                      todayOnlineFullPayCount.toString(),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),
                              // Offline Booking Progress
                              Row(
                                children: [
                                  Icon(Icons.offline_share_rounded,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .primary),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Offline Booking',
                                    style: CustomTextStyle.bodyMedium(context)
                                        .copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface,
                                    ),
                                  ),
                                ],
                              ),
                              Padding(
                                padding: const EdgeInsets.only(left: 16.0),
                                child: Column(
                                  children: [
                                    _bookingDetailRow(
                                      context,
                                      'Total Amount',
                                      '₹ $todayOfflineTotalAmount',
                                      color:
                                          Theme.of(context).colorScheme.primary,
                                    ),
                                    _bookingDetailRow(
                                      context,
                                      'Advance Payment',
                                      todayOfflineAdvancePayCount.toString(),
                                    ),
                                    _bookingDetailRow(
                                      context,
                                      'Full Payment',
                                      todayOfflineFullPayCount.toString(),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 8),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Expandable Tiles for Other Dates
                      ListView.builder(
                        itemCount: uniqueDates.length,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemBuilder: (context, index) {
                          double onlineTotalAmount = 0.0;
                          int onlineAdvancePayCount = 0;
                          int onlineFullPayCount = 0;
                          double offlineTotalAmount = 0.0;
                          int offlineAdvancePayCount = 0;
                          int offlineFullPayCount = 0;

                          final date = uniqueDates[index];

                          for (var booking in bookingHistory) {
                            final bookingDate = DateTime(
                              booking.date!.toDate().year,
                              booking.date!.toDate().month,
                              booking.date!.toDate().day,
                            );
                            if (bookingDate == date) {
                              if (booking.bookedSlotList[0]['booking_mode'] ==
                                  'online') {
                                onlineTotalAmount +=
                                    double.parse(booking.totalAmount);
                                if (booking.isAdvance) {
                                  onlineAdvancePayCount++;
                                } else {
                                  onlineFullPayCount++;
                                }
                              } else if (booking.bookedSlotList[0]
                                      ['booking_mode'] ==
                                  'offline') {
                                offlineTotalAmount +=
                                    double.parse(booking.totalAmount);
                                if (booking.isAdvance) {
                                  offlineAdvancePayCount++;
                                } else {
                                  offlineFullPayCount++;
                                }
                              }
                            }
                          }

                          return ExpandableTile(
                            isExpanded: currentExpandedIndex == index,
                            onExpand: () {
                              setState(() {
                                currentExpandedIndex =
                                    currentExpandedIndex == index
                                        ? null
                                        : index;
                              });
                            },
                            title:
                                Text(DateFormat('MMMM dd, yyyy').format(date)),
                            subtitle: Text(
                              getWeekName(date.millisecondsSinceEpoch),
                              style:
                                  CustomTextStyle.bodyMedium(context).copyWith(
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                            children: [
                              const Divider(
                                color: AppColors.gray,
                                thickness: 0.3,
                                height: 16,
                              ),
                              Row(
                                children: [
                                  Icon(Icons.online_prediction_rounded,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .primary),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Online Booking',
                                    style: CustomTextStyle.bodyMedium(context)
                                        .copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface,
                                    ),
                                  ),
                                ],
                              ),
                              _bookingDetailRow(
                                context,
                                'Total Amount',
                                '₹ $onlineTotalAmount',
                                color: Theme.of(context).colorScheme.primary,
                              ),
                              _bookingDetailRow(
                                context,
                                'Advance Payment',
                                onlineAdvancePayCount.toString(),
                              ),
                              _bookingDetailRow(
                                context,
                                'Full Payment',
                                onlineFullPayCount.toString(),
                              ),
                              Row(
                                children: [
                                  Icon(Icons.offline_share_rounded,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .primary),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Offline Booking',
                                    style: CustomTextStyle.bodyMedium(context)
                                        .copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface,
                                    ),
                                  ),
                                ],
                              ),
                              _bookingDetailRow(
                                context,
                                'Total Amount',
                                '₹ $offlineTotalAmount',
                                color: Theme.of(context).colorScheme.primary,
                              ),
                              _bookingDetailRow(
                                context,
                                'Advance Payment',
                                offlineAdvancePayCount.toString(),
                              ),
                              _bookingDetailRow(
                                context,
                                'Full Payment',
                                offlineFullPayCount.toString(),
                              ),
                            ],
                          );
                        },
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAnalyticsView(
    BuildContext context,
    bool isTablet, {
    required Map<String, double> monthlyOnlineData,
    required Map<String, double> monthlyOfflineData,
    required Map<String, double> dailyOnlineData,
    required Map<String, double> dailyOfflineData,
    required double overallOnlineTotalAmount,
    required double overallOfflineTotalAmount,
    required int overallOnlineBookingCount,
    required int overallOfflineBookingCount,
  }) {
    // Prepare chart data
    final monthlyChartData = [
      _ChartData('Online', overallOnlineTotalAmount,
          Theme.of(context).colorScheme.primary),
      _ChartData('Offline', overallOfflineTotalAmount,
          Theme.of(context).colorScheme.primaryContainer),
    ];

    final monthlyTrendData = [
      for (var entry in monthlyOnlineData.entries)
        _TimeSeriesData(entry.key, entry.value, 'Online'),
      for (var entry in monthlyOfflineData.entries)
        _TimeSeriesData(entry.key, entry.value, 'Offline'),
    ];

    final dailyTrendData = [
      for (var entry in dailyOnlineData.entries)
        _TimeSeriesData(entry.key, entry.value, 'Online'),
      for (var entry in dailyOfflineData.entries)
        _TimeSeriesData(entry.key, entry.value, 'Offline'),
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Overall Summary
          Card(
            elevation: 4,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Icon(Icons.summarize, color: AppColors.primary),
                      const SizedBox(width: 8),
                      Text(
                        'Overall Summary',
                        style: CustomTextStyle.bodyLarge(context).copyWith(
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                      const Spacer(),
                      if (_selectedDateRange != null)
                        Text(
                          '${DateFormat('MMM dd').format(_selectedDateRange!.start)} - ${DateFormat('MMM dd').format(_selectedDateRange!.end)}',
                          style: CustomTextStyle.bodySmall(context).copyWith(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withOpacity(0.7),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _summaryCard(
                          context,
                          'Online Total',
                          '₹ ${overallOnlineTotalAmount.toStringAsFixed(2)}',
                          'Bookings: $overallOnlineBookingCount',
                          Theme.of(context).colorScheme.primary,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _summaryCard(
                            context,
                            'Offline Total',
                            '₹ ${overallOfflineTotalAmount.toStringAsFixed(2)}',
                            'Bookings: $overallOfflineBookingCount',
                            Theme.of(context).colorScheme.primary),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Center(
                    child: _summaryCard(
                      context,
                      'Grand Total',
                      '₹ ${(overallOnlineTotalAmount + overallOfflineTotalAmount).toStringAsFixed(2)}',
                      'Total Bookings: ${overallOnlineBookingCount + overallOfflineBookingCount}',
                      AppColors.primary,
                      width: isTablet ? 400 : 250,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Pie Chart - Booking Distribution
          Card(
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
                    'Booking Distribution',
                    style: CustomTextStyle.bodyLarge(context).copyWith(
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: isTablet ? 400 : 300,
                    child: SfCircularChart(
                      legend: Legend(
                        isVisible: true,
                        overflowMode: LegendItemOverflowMode.wrap,
                        position: isTablet
                            ? LegendPosition.right
                            : LegendPosition.bottom,
                      ),
                      series: <CircularSeries>[
                        PieSeries<_ChartData, String>(
                          dataSource: monthlyChartData,
                          xValueMapper: (_ChartData data, _) => data.x,
                          yValueMapper: (_ChartData data, _) => data.y,
                          pointColorMapper: (_ChartData data, _) => data.color,
                          dataLabelSettings:
                              const DataLabelSettings(isVisible: true),
                          enableTooltip: true,
                        )
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Monthly Trend Chart
          Card(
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
                    'Monthly Trend',
                    style: CustomTextStyle.bodyLarge(context).copyWith(
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: isTablet ? 400 : 300,
                    child: SfCartesianChart(
                      primaryXAxis: const CategoryAxis(),
                      primaryYAxis: const NumericAxis(
                        title: AxisTitle(text: 'Amount (₹)'),
                      ),
                      legend: Legend(
                        isVisible: true,
                        position: isTablet
                            ? LegendPosition.right
                            : LegendPosition.bottom,
                      ),
                      tooltipBehavior: TooltipBehavior(enable: true),
                      series: <CartesianSeries>[
                        ColumnSeries<_TimeSeriesData, String>(
                          name: 'Online',
                          dataSource: monthlyTrendData
                              .where((d) => d.type == 'Online')
                              .toList(),
                          xValueMapper: (_TimeSeriesData sales, _) =>
                              sales.time,
                          yValueMapper: (_TimeSeriesData sales, _) =>
                              sales.amount,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        ColumnSeries<_TimeSeriesData, String>(
                          name: 'Offline',
                          dataSource: monthlyTrendData
                              .where((d) => d.type == 'Offline')
                              .toList(),
                          xValueMapper: (_TimeSeriesData sales, _) =>
                              sales.time,
                          yValueMapper: (_TimeSeriesData sales, _) =>
                              sales.amount,
                          color: Theme.of(context).colorScheme.primaryContainer,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Daily Trend Chart
          Card(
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
                    'Daily Trend',
                    style: CustomTextStyle.bodyLarge(context).copyWith(
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: isTablet ? 400 : 300,
                    child: SfCartesianChart(
                      primaryXAxis: const CategoryAxis(),
                      primaryYAxis: const NumericAxis(
                        title: AxisTitle(text: 'Amount (₹)'),
                      ),
                      legend: Legend(
                        isVisible: true,
                        position: isTablet
                            ? LegendPosition.right
                            : LegendPosition.bottom,
                      ),
                      tooltipBehavior: TooltipBehavior(enable: true),
                      series: <CartesianSeries>[
                        LineSeries<_TimeSeriesData, String>(
                          name: 'Online',
                          dataSource: dailyTrendData
                              .where((d) => d.type == 'Online')
                              .toList(),
                          xValueMapper: (_TimeSeriesData sales, _) =>
                              sales.time,
                          yValueMapper: (_TimeSeriesData sales, _) =>
                              sales.amount,
                          color: Theme.of(context).colorScheme.primary,
                          markerSettings: const MarkerSettings(isVisible: true),
                        ),
                        LineSeries<_TimeSeriesData, String>(
                          name: 'Offline',
                          dataSource: dailyTrendData
                              .where((d) => d.type == 'Offline')
                              .toList(),
                          xValueMapper: (_TimeSeriesData sales, _) =>
                              sales.time,
                          yValueMapper: (_TimeSeriesData sales, _) =>
                              sales.amount,
                          color: Theme.of(context).colorScheme.primaryContainer,
                          markerSettings: const MarkerSettings(isVisible: true),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryCard(
    BuildContext context,
    String title,
    String amount,
    String subtitle,
    Color color, {
    double? width,
  }) {
    return Container(
      width: width,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Text(
            title,
            style: CustomTextStyle.bodyMedium(context).copyWith(
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            amount,
            style: CustomTextStyle.bodyLarge(context).copyWith(
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: CustomTextStyle.bodySmall(context).copyWith(
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
            ),
          ),
        ],
      ),
    );
  }

  Widget _bookingDetailRow(
    BuildContext context,
    String initialText,
    String bookingValue, {
    Color? color,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            initialText,
            style: CustomTextStyle.bodyMedium(context).copyWith(
              fontWeight: FontWeight.w500,
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.8),
            ),
          ),
          Text(
            bookingValue,
            style: CustomTextStyle.bodyMedium(context).copyWith(
              color: color ?? Theme.of(context).colorScheme.onSurface,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  String getWeekName(int timestamp) {
    DateTime dateTimeUtc =
        DateTime.fromMillisecondsSinceEpoch(timestamp, isUtc: true);
    DateTime dateTimeLocal =
        dateTimeUtc.add(const Duration(hours: 5, minutes: 30));
    int weekday = dateTimeLocal.weekday;
    final now =
        DateTime.now().toUtc().add(const Duration(hours: 5, minutes: 30));
    final difference = dateTimeLocal.difference(now);

    if (difference.inDays.abs() < 1) {
      return 'Today';
    } else if (difference.inDays.abs() < 2) {
      return 'Yesterday';
    }

    switch (weekday) {
      case 1:
        return 'Monday';
      case 2:
        return 'Tuesday';
      case 3:
        return 'Wednesday';
      case 4:
        return 'Thursday';
      case 5:
        return 'Friday';
      case 6:
        return 'Saturday';
      case 7:
        return 'Sunday';
      default:
        return '';
    }
  }
}

class ExpandableTile extends StatefulWidget {
  final Widget title;
  final Widget subtitle;
  final List<Widget> children;
  final bool isExpanded;
  final VoidCallback onExpand;
  final EdgeInsetsGeometry? contentPadding;
  final ShapeBorder? shape;
  final ShapeBorder? expandedShape;

  const ExpandableTile({
    super.key,
    required this.title,
    required this.subtitle,
    required this.children,
    this.contentPadding,
    this.shape,
    this.expandedShape,
    required this.isExpanded,
    required this.onExpand,
  });

  @override
  State<ExpandableTile> createState() => _ExpandableTileState();
}

class _ExpandableTileState extends State<ExpandableTile>
    with SingleTickerProviderStateMixin {
  late AnimationController _expandController;
  late Animation<double> _expandAnimation;

  @override
  void initState() {
    super.initState();
    _expandController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _expandAnimation = CurvedAnimation(
      parent: _expandController,
      curve: Curves.easeInOut,
    );
    if (widget.isExpanded) {
      _expandController.forward();
    }
  }

  @override
  void didUpdateWidget(covariant ExpandableTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isExpanded != oldWidget.isExpanded) {
      if (widget.isExpanded) {
        _expandController.forward();
      } else {
        _expandController.reverse();
      }
    }
  }

  @override
  void dispose() {
    _expandController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      splashColor: Colors.transparent,
      onTap: widget.onExpand,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainer,
          borderRadius: widget.isExpanded
              ? BorderRadius.circular(12)
              : BorderRadius.circular(8),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.2),
              offset: const Offset(0, 2),
              blurRadius: 4,
              spreadRadius: 0,
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ListTile(
              contentPadding: widget.contentPadding,
              title: widget.title,
              subtitle: widget.subtitle,
              trailing: Icon(
                widget.isExpanded
                    ? Icons.keyboard_arrow_up
                    : Icons.keyboard_arrow_down,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            SizeTransition(
              sizeFactor: _expandAnimation,
              child: Padding(
                padding: widget.contentPadding ??
                    const EdgeInsets.only(
                        left: 16.0, right: 16.0, bottom: 16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: widget.children,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChartData {
  _ChartData(this.x, this.y, this.color);

  final String x;
  final double y;
  final Color color;
}

class _TimeSeriesData {
  _TimeSeriesData(this.time, this.amount, this.type);

  final String time;
  final double amount;
  final String type;
}
