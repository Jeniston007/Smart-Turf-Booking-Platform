import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:url_launcher/url_launcher.dart';

class BookingHistoryScreen extends StatefulWidget {
  final String turfId;
  const BookingHistoryScreen({super.key, required this.turfId});

  @override
  _BookingHistoryScreenState createState() => _BookingHistoryScreenState();
}

class _BookingHistoryScreenState extends State<BookingHistoryScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.all(16.0),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // Summary Cards Section
                _buildSummaryCardsSection(),
                
                const SizedBox(height: 24),
                
                // Charts Section
                _buildChartsSection(),
                
                const SizedBox(height: 24),
                
                // Detailed Data Section
                _buildDetailedDataSection(),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCardsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Booking Summary',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 16),
        StreamBuilder<List<DocumentSnapshot>>(
          stream: fetchTurfsBookingStream(),
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            List<DocumentSnapshot> docs = snapshot.data!;

            return LayoutBuilder(
              builder: (context, constraints) {
                final screenWidth = constraints.maxWidth;
                final crossAxisCount = screenWidth > 1000 
                    ? 4 
                    : screenWidth > 600 
                        ? 2 
                        : 2;
                final childAspectRatio = screenWidth > 600 ? 1.2 : 1.4;

                return GridView.count(
                  crossAxisCount: crossAxisCount,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  childAspectRatio: childAspectRatio,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    // Today's Online Bookings
                    FutureBuilder<Map<String, dynamic>>(
                      future: calculateOnlineFinanceData(docs, filterByToday: true),
                      builder: (context, snapshot) {
                        return _buildSummaryCard(
                          title: "Today's Online",
                          amount: snapshot.data?['totalAmount'] ?? 0.0,
                          count: snapshot.data?['totalOnlinePayments'] ?? 0,
                          color: Colors.blue.shade100,
                          icon: Icons.online_prediction,
                          onTap: () => showPaymentDetails(
                              snapshot.data?['paymentDetails'] ?? []),
                        );
                      },
                    ),

                    // Today's Offline Bookings
                    FutureBuilder<Map<String, dynamic>>(
                      future: calculateOfflineFinanceData(docs),
                      builder: (context, snapshot) {
                        return _buildSummaryCard(
                          title: "Today's Offline",
                          amount: snapshot.data?['todayOfflineAmount'] ?? 0.0,
                          count: snapshot.data?['todayOfflinePayment'] ?? 0,
                          color: Colors.green.shade100,
                          icon: Icons.payment,
                          onTap: () => showPaymentDetails(
                              snapshot.data?['todayOfflineDetails'] ?? []),
                        );
                      },
                    ),

                    // Total Online Bookings
                    FutureBuilder<Map<String, dynamic>>(
                      future: calculateOnlineFinanceData(docs),
                      builder: (context, snapshot) {
                        return _buildSummaryCard(
                          title: "Total Online",
                          amount: snapshot.data?['totalAmount'] ?? 0.0,
                          count: snapshot.data?['totalOnlinePayments'] ?? 0,
                          color: Colors.purple.shade100,
                          icon: Icons.cloud,
                          onTap: () => showPaymentDetails(
                              snapshot.data?['paymentDetails'] ?? []),
                        );
                      },
                    ),

                    // Total Offline Bookings
                    FutureBuilder<Map<String, dynamic>>(
                      future: calculateOfflineFinanceData(docs),
                      builder: (context, snapshot) {
                        return _buildSummaryCard(
                          title: "Total Offline",
                          amount: snapshot.data?['totalOfflineAmount'] ?? 0.0,
                          count: snapshot.data?['totalOfflinePayments'] ?? 0,
                          color: Colors.orange.shade100,
                          icon: Icons.money_off,
                          onTap: () => showPaymentDetails(
                              snapshot.data?['offlinePaymentDetails'] ?? []),
                        );
                      },
                    ),
                  ],
                );
              },
            );
          },
        ),
      ],
    );
  }

  Widget _buildSummaryCard({
    required String title,
    required double amount,
    required int count,
    required Color color,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.2),
              spreadRadius: 1,
              blurRadius: 5,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 2,
                  ),
                ),
                Icon(icon, size: 20),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '₹${amount.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  '$count bookings',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade700,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChartsSection() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Weekly Booking Trends',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            LayoutBuilder(
              builder: (context, constraints) {
                final isSmallScreen = constraints.maxWidth < 800;
                
                if (isSmallScreen) {
                  // Stack charts vertically on small screens
                  return Column(
                    children: [
                      SizedBox(
                        height: 300,
                        child: _buildOnlineChart(),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        height: 300,
                        child: _buildOfflineChart(),
                      ),
                    ],
                  );
                } else {
                  // Side by side on larger screens
                  return SizedBox(
                    height: 300,
                    child: Row(
                      children: [
                        Expanded(
                          child: _buildOnlineChart(),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _buildOfflineChart(),
                        ),
                      ],
                    ),
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOnlineChart() {
    return FutureBuilder<List<ChartData>>(
      future: fetchOnlineData(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const Center(child: Text("No online booking data"));
        }

        return LayoutBuilder(
          builder: (context, constraints) {
            final double titleFontSize = constraints.maxWidth < 600 ? 14.0 : 16.0;
            final double axisTitleFontSize = constraints.maxWidth < 600 ? 11.0 : 12.0;
            final double labelFontSize = constraints.maxWidth < 600 ? 10.0 : 11.0;
            final double dataLabelFontSize = constraints.maxWidth < 600 ? 9.0 : 10.0;
            final double labelRotation = constraints.maxWidth < 600 ? -45.0 : -30.0;
            final EdgeInsets margin = constraints.maxWidth < 600
                ? const EdgeInsets.all(4)
                : const EdgeInsets.all(8);
            final double columnWidth = constraints.maxWidth < 600 ? 0.6 : 0.7;
            final double columnSpacing = constraints.maxWidth < 600 ? 0.2 : 0.1;

            return SfCartesianChart(
              margin: margin,
              plotAreaBorderWidth: 0,
              title: ChartTitle(
                text: "Online Bookings",
                textStyle: TextStyle(fontSize: titleFontSize),
              ),
              primaryXAxis: CategoryAxis(
                title: AxisTitle(
                  text: "Date",
                  textStyle: TextStyle(fontSize: axisTitleFontSize),
                ),
                labelRotation: labelRotation.toInt(),
                labelStyle: TextStyle(fontSize: labelFontSize),
                majorGridLines: const MajorGridLines(width: 0),
              ),
              primaryYAxis: NumericAxis(
                title: AxisTitle(
                  text: "Amount (₹)",
                  textStyle: TextStyle(fontSize: axisTitleFontSize),
                ),
                labelStyle: TextStyle(fontSize: labelFontSize),
                majorGridLines: const MajorGridLines(
                  width: 0.5,
                  color: Colors.grey,
                ),
              ),
              tooltipBehavior: TooltipBehavior(enable: true),
              series: <CartesianSeries>[
                ColumnSeries<ChartData, String>(
                  dataSource: snapshot.data!,
                  xValueMapper: (ChartData data, _) => data.date,
                  yValueMapper: (ChartData data, _) => data.amount,
                  color: Colors.blueAccent,
                  dataLabelSettings: DataLabelSettings(
                    isVisible: true,
                    labelAlignment: ChartDataLabelAlignment.outer,
                    textStyle: TextStyle(fontSize: dataLabelFontSize),
                  ),
                  borderRadius: BorderRadius.circular(4),
                  width: columnWidth,
                  spacing: columnSpacing,
                )
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildOfflineChart() {
    return FutureBuilder<List<ChartData>>(
      future: fetchOfflineData(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const Center(child: Text("No offline booking data"));
        }

        return LayoutBuilder(
          builder: (context, constraints) {
            final double titleFontSize = constraints.maxWidth < 600 ? 14.0 : 16.0;
            final double axisTitleFontSize = constraints.maxWidth < 600 ? 11.0 : 12.0;
            final double labelFontSize = constraints.maxWidth < 600 ? 10.0 : 11.0;
            final double dataLabelFontSize = constraints.maxWidth < 600 ? 9.0 : 10.0;
            final double labelRotation = constraints.maxWidth < 600 ? -45.0 : -30.0;
            final EdgeInsets margin = constraints.maxWidth < 600
                ? const EdgeInsets.all(4)
                : const EdgeInsets.all(8);
            final double columnWidth = constraints.maxWidth < 600 ? 0.6 : 0.7;
            final double columnSpacing = constraints.maxWidth < 600 ? 0.2 : 0.1;

            return SfCartesianChart(
              margin: margin,
              plotAreaBorderWidth: 0,
              title: ChartTitle(
                text: "Offline Bookings",
                textStyle: TextStyle(fontSize: titleFontSize),
              ),
              primaryXAxis: CategoryAxis(
                title: AxisTitle(
                  text: "Date",
                  textStyle: TextStyle(fontSize: axisTitleFontSize),
                ),
                labelRotation: labelRotation.toInt(),
                labelStyle: TextStyle(fontSize: labelFontSize),
                majorGridLines: const MajorGridLines(width: 0),
              ),
              primaryYAxis: NumericAxis(
                title: AxisTitle(
                  text: "Amount (₹)",
                  textStyle: TextStyle(fontSize: axisTitleFontSize),
                ),
                labelStyle: TextStyle(fontSize: labelFontSize),
                majorGridLines: const MajorGridLines(width: 0.5, color: Colors.grey),
              ),
              tooltipBehavior: TooltipBehavior(enable: true),
              series: <CartesianSeries>[
                ColumnSeries<ChartData, String>(
                  dataSource: snapshot.data!,
                  xValueMapper: (ChartData data, _) => data.date,
                  yValueMapper: (ChartData data, _) => data.amount,
                  color: Colors.greenAccent,
                  dataLabelSettings: DataLabelSettings(
                    isVisible: true,
                    labelAlignment: ChartDataLabelAlignment.outer,
                    textStyle: TextStyle(fontSize: dataLabelFontSize),
                  ),
                  borderRadius: BorderRadius.circular(4),
                  width: columnWidth,
                  spacing: columnSpacing,
                )
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildDetailedDataSection() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Detailed Booking Data',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            StreamBuilder<List<DocumentSnapshot>>(
              stream: fetchTurfsBookingStream(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                return Wrap(
                  spacing: 16,
                  runSpacing: 16,
                  children: [
                    _buildDataActionButton(
                      label: "View Date-wise Totals",
                      icon: Icons.calendar_today,
                      onPressed: () => showTotalAmountPopup(
                          calculateTotalAmountByDate(snapshot.data!)),
                    ),
                    _buildDataActionButton(
                      label: "View All Bookings",
                      icon: Icons.list,
                      onPressed: () => showPaymentDetails(
                        snapshot.data!.map((doc) {
                          var data = doc.data() as Map<String, dynamic>;
                          return {
                            'date': (data['date'] as Timestamp).toDate(),
                            'user': data['user_name'] ?? 'Unknown',
                            'email': data['user_id'] ?? 'Unknown',
                            'amount': double.tryParse(
                                    data['paid_amount']?.toString() ?? '0') ??
                                0.0,
                            'time': (data['date'] as Timestamp)
                                .toDate()
                                .toLocal()
                                .toString()
                                .split(' ')[1],
                            'isAdvance': data['is_advance'] ?? false,
                          };
                        }).toList(),
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDataActionButton({
    required String label,
    required IconData icon,
    required VoidCallback onPressed,
  }) {
    return ElevatedButton.icon(
      icon: Icon(icon, size: 18),
      label: Text(label),
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );
  }

  // Keep all your existing methods (fetchTurfsBookingStream, calculateTotalAmountByDate, etc.)
  // They remain unchanged from your original code

  Stream<List<DocumentSnapshot>> fetchTurfsBookingStream() {
    return FirebaseFirestore.instance
        .collection('Bookings-History')
        .where("turf_id", isEqualTo: widget.turfId)
        .snapshots()
        .map((snapshot) => snapshot.docs);
  }

  Future<List<Map<String, dynamic>>> calculateTotalAmountByDate(
      List<DocumentSnapshot> docs) async {
    Map<String, double> dateWiseTotal = {};

    for (var doc in docs) {
      Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

      if (data['date'] == null || data['paid_amount'] == null) {
        continue;
      }

      DateTime bookingDate = (data['date'] as Timestamp).toDate();
      String formattedDate =
          "${bookingDate.year}-${bookingDate.month.toString().padLeft(2, '0')}-${bookingDate.day.toString().padLeft(2, '0')}";

      double paidAmount =
          double.tryParse(data['paid_amount'].toString()) ?? 0.0;

      if (dateWiseTotal.containsKey(formattedDate)) {
        dateWiseTotal[formattedDate] =
            dateWiseTotal[formattedDate]! + paidAmount;
      } else {
        dateWiseTotal[formattedDate] = paidAmount;
      }
    }

    List<Map<String, dynamic>> sortedData = dateWiseTotal.entries
        .map((entry) => {'date': entry.key, 'totalAmount': entry.value})
        .toList();

    sortedData.sort((a, b) => a['date'].compareTo(b['date']));

    return sortedData;
  }

  void showTotalAmountPopup(
      Future<List<Map<String, dynamic>>> totalAmountDataFuture) async {
    final totalAmountData = await totalAmountDataFuture;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          'Total Amount by Date',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: SizedBox(
          width: MediaQuery.of(context).size.width * 0.8,
          child: SingleChildScrollView(
            scrollDirection: Axis.vertical,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columns: [
                  DataColumn(
                      label: Text('Date',
                          style: TextStyle(
                              color: Theme.of(context).colorScheme.onSurface))),
                  DataColumn(
                      label: Text('Total Amount',
                          style: TextStyle(
                              color: Theme.of(context).colorScheme.onSurface))),
                  DataColumn(
                      label: Text('Status',
                          style: TextStyle(
                              color: Theme.of(context).colorScheme.onSurface))),
                ],
                rows: totalAmountData.map((data) {
                  return DataRow(cells: [
                    DataCell(Text(data['date'],
                        style: TextStyle(
                            color: Theme.of(context).colorScheme.onSurface))),
                    DataCell(Text('₹ ${data['totalAmount'].toStringAsFixed(2)}',
                        style: TextStyle(
                            color: Theme.of(context).colorScheme.onSurface))),
                    DataCell(IconButton(
                      icon: const Icon(Icons.open_in_new),
                      onPressed: () async {
                        const url =
                            "https://merchant.cashfree.com/payouts/transfers/all";
                        if (await canLaunch(url)) {
                          await launch(url);
                        } else {
                          throw "Could not launch $url";
                        }
                      },
                    )),
                  ]);
                }).toList(),
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Close',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurface,
                )),
          ),
        ],
      ),
    );
  }

  Future<Map<String, dynamic>> calculateOnlineFinanceData(
      List<DocumentSnapshot> docs,
      {bool filterByToday = false,
      DateTime? filterDate}) async {
    double totalAmount = 0;
    int totalOnlinePayments = 0;
    int advanceCount = 0;
    int fullPaymentCount = 0;
    List<Map<String, dynamic>> paymentDetails = [];

    DateTime now = DateTime.now();
    DateTime todayStart = DateTime(now.year, now.month, now.day);
    DateTime todayEnd = now;

    Map<String, String> userCache = {};

    for (var doc in docs) {
      Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

      if (data['date'] == null ||
          data['paid_amount'] == null ||
          data['payment_id'] == "Offline_mode") {
        continue;
      }

      DateTime bookingDate = (data['date'] as Timestamp).toDate();
      double paidAmount =
          double.tryParse(data['paid_amount'].toString()) ?? 0.0;
      bool isAdvance = data['is_advance'] ?? false;
      String userId = data['user_id'] ?? 'Unknown';
      String userName = await getUserName(userId, userCache);

      if (filterByToday) {
        if (bookingDate.isAfter(todayStart) && bookingDate.isBefore(todayEnd)) {
          totalAmount += paidAmount;
          totalOnlinePayments++;

          if (isAdvance) {
            advanceCount++;
          } else {
            fullPaymentCount++;
          }

          paymentDetails.add({
            'date': bookingDate,
            'user': userName,
            'email': userId,
            'amount': paidAmount,
            'time': bookingDate.toLocal().toString().split(' ')[1],
            'isAdvance': isAdvance,
          });
        }
      } else if (filterDate != null) {
        if (bookingDate.year == filterDate.year &&
            bookingDate.month == filterDate.month &&
            bookingDate.day == filterDate.day) {
          totalAmount += paidAmount;
          totalOnlinePayments++;

          if (isAdvance) {
            advanceCount++;
          } else {
            fullPaymentCount++;
          }

          paymentDetails.add({
            'date': bookingDate,
            'user': userName,
            'email': userId,
            'amount': paidAmount,
            'time': bookingDate.toLocal().toString().split(' ')[1],
            'isAdvance': isAdvance,
          });
        }
      } else {
        totalAmount += paidAmount;
        totalOnlinePayments++;

        if (isAdvance) {
          advanceCount++;
        } else {
          fullPaymentCount++;
        }

        paymentDetails.add({
          'date': bookingDate,
          'user': userName,
          'email': userId,
          'amount': paidAmount,
          'time': bookingDate.toLocal().toString().split(' ')[1],
          'isAdvance': isAdvance,
        });
      }
    }

    return {
      'totalAmount': totalAmount,
      'totalOnlinePayments': totalOnlinePayments,
      'advanceCount': advanceCount,
      'fullPaymentCount': fullPaymentCount,
      'paymentDetails': paymentDetails,
    };
  }

  Future<Map<String, dynamic>> calculateOfflineFinanceData(
      List<DocumentSnapshot> docs) async {
    int totalOfflinePayments = 0;
    double totalOfflineAmount = 0;
    double todayOfflineAmount = 0;
    int todayOfflinePayment = 0;
    List<Map<String, dynamic>> offlinePaymentDetails = [];
    List<Map<String, dynamic>> todayOfflineDetails = [];

    Map<String, String> userCache = {};
    DateTime today = DateTime.now();

    for (var doc in docs) {
      Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

      if (data['date'] == null ||
          data['total_amount'] == null ||
          data['payment_id'] != "Offline_mode") {
        continue;
      }

      DateTime bookingDate = (data['date'] as Timestamp).toDate();
      double paidAmount =
          double.tryParse(data['total_amount'].toString()) ?? 0.0;
      String userId = data['user_id'] ?? 'Unknown';
      String userName = await getUserName(userId, userCache);

      totalOfflinePayments++;
      totalOfflineAmount += paidAmount;

      Map<String, dynamic> paymentDetail = {
        'date': bookingDate,
        'user': userName,
        'email': userId,
        'amount': paidAmount,
        'time': bookingDate.toLocal().toString().split(' ')[1],
      };

      offlinePaymentDetails.add(paymentDetail);

      if (bookingDate.year == today.year &&
          bookingDate.month == today.month &&
          bookingDate.day == today.day) {
        todayOfflinePayment++;
        todayOfflineAmount += paidAmount;
        todayOfflineDetails.add(paymentDetail);
      }
    }

    return {
      'totalOfflinePayments': totalOfflinePayments,
      'totalOfflineAmount': totalOfflineAmount,
      'todayOfflinePayment': todayOfflinePayment,
      'todayOfflineAmount': todayOfflineAmount,
      'todayOfflineDetails': todayOfflineDetails,
      'offlinePaymentDetails': offlinePaymentDetails,
    };
  }

  Future<String> getUserName(
      String userId, Map<String, String> userCache) async {
    if (userId == 'Unknown') return 'Unknown';

    if (userCache.containsKey(userId)) {
      return userCache[userId]!;
    }

    try {
      QuerySnapshot userQuery = await FirebaseFirestore.instance
          .collection('Users')
          .where('email', isEqualTo: userId)
          .limit(1)
          .get();

      if (userQuery.docs.isNotEmpty) {
        String userName = userQuery.docs.first['name'] ?? 'Unknown';
        userCache[userId] = userName;
        return userName;
      }
    } catch (e) {
      debugPrint("Error fetching user name: $e");
    }

    return 'Unknown';
  }

  void showPaymentDetails(List<Map<String, dynamic>> paymentDetails) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Payment Details',
            style: TextStyle(color: Theme.of(context).colorScheme.onSurface)),
        content: SizedBox(
          width: MediaQuery.of(context).size.width * 0.8,
          child: SingleChildScrollView(
            scrollDirection: Axis.vertical,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columns: [
                  DataColumn(
                      label: Text('Date',
                          style: TextStyle(
                              color: Theme.of(context).colorScheme.onSurface))),
                  DataColumn(
                      label: Text('User',
                          style: TextStyle(
                              color: Theme.of(context).colorScheme.onSurface))),
                  DataColumn(
                      label: Text('Email',
                          style: TextStyle(
                              color: Theme.of(context).colorScheme.onSurface))),
                  DataColumn(
                      label: Text('Amount Paid',
                          style: TextStyle(
                              color: Theme.of(context).colorScheme.onSurface))),
                  DataColumn(
                      label: Text('Time',
                          style: TextStyle(
                              color: Theme.of(context).colorScheme.onSurface))),
                ],
                rows: paymentDetails.map((data) {
                  return DataRow(cells: [
                    DataCell(Text(data['date'].toString().split(' ')[0],
                        style: TextStyle(
                            color: Theme.of(context).colorScheme.onSurface))),
                    DataCell(Text(data['user'],
                        style: TextStyle(
                            color: Theme.of(context).colorScheme.onSurface))),
                    DataCell(Text(data['email'],
                        style: TextStyle(
                            color: Theme.of(context).colorScheme.onSurface))),
                    DataCell(Text('₹ ${data['amount'].toStringAsFixed(2)}',
                        style: TextStyle(
                            color: Theme.of(context).colorScheme.onSurface))),
                    DataCell(Text(data['time'],
                        style: TextStyle(
                            color: Theme.of(context).colorScheme.onSurface))),
                  ]);
                }).toList(),
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Close',
                style:
                    TextStyle(color: Theme.of(context).colorScheme.onSurface)),
          ),
        ],
      ),
    );
  }

  Future<List<ChartData>> fetchOnlineData() async {
    FirebaseFirestore firestore = FirebaseFirestore.instance;
    DateTime today = DateTime.now();
    DateTime sevenDaysAgo = today.subtract(const Duration(days: 6));

    Map<String, double> dailyAmounts = {};
    for (int i = 0; i < 7; i++) {
      DateTime date = sevenDaysAgo.add(Duration(days: i));
      String formattedDate = "${date.day}/${date.month}";
      dailyAmounts[formattedDate] = 0;
    }

    try {
      QuerySnapshot querySnapshot = await firestore
          .collection("Bookings-History")
          .where("date",
              isGreaterThanOrEqualTo: Timestamp.fromDate(sevenDaysAgo))
          .where("date", isLessThanOrEqualTo: Timestamp.fromDate(today))
          .where("turf_id", isEqualTo: widget.turfId)
          .get();

      for (var doc in querySnapshot.docs) {
        var data = doc.data() as Map<String, dynamic>;

        if (!data.containsKey('date') || !data.containsKey('paid_amount')) {
          continue;
        }

        DateTime bookingDate = (data['date'] as Timestamp).toDate();
        String formattedDate = "${bookingDate.day}/${bookingDate.month}";

        double amount = double.tryParse(data['paid_amount'].toString()) ?? 0;
        dailyAmounts[formattedDate] =
            (dailyAmounts[formattedDate] ?? 0) + amount;
      }

      return dailyAmounts.entries
          .map((e) => ChartData(e.key, e.value))
          .toList();
    } catch (e) {
      debugPrint("Error fetching Firestore data: $e");
      return [];
    }
  }

  Future<List<ChartData>> fetchOfflineData() async {
    FirebaseFirestore firestore = FirebaseFirestore.instance;
    DateTime today = DateTime.now();
    DateTime sevenDaysAgo = today.subtract(const Duration(days: 6));

    Map<String, double> dailyAmounts = {};
    for (int i = 0; i < 7; i++) {
      DateTime date = sevenDaysAgo.add(Duration(days: i));
      String formattedDate = "${date.day}/${date.month}";
      dailyAmounts[formattedDate] = 0;
    }

    try {
      QuerySnapshot querySnapshot = await firestore
          .collection("Bookings-History")
          .where("date",
              isGreaterThanOrEqualTo: Timestamp.fromDate(sevenDaysAgo))
          .where("date", isLessThanOrEqualTo: Timestamp.fromDate(today))
          .where("payment_id", isEqualTo: "Offline_mode")
          .where("turf_id", isEqualTo: widget.turfId)
          .get();

      for (var doc in querySnapshot.docs) {
        var data = doc.data() as Map<String, dynamic>;

        if (!data.containsKey('date') || !data.containsKey('total_amount')) {
          continue;
        }

        DateTime bookingDate = (data['date'] as Timestamp).toDate();
        String formattedDate = "${bookingDate.day}/${bookingDate.month}";

        double amount = double.tryParse(data['total_amount'].toString()) ?? 0;
        dailyAmounts[formattedDate] =
            (dailyAmounts[formattedDate] ?? 0) + amount;
      }

      return dailyAmounts.entries
          .map((e) => ChartData(e.key, e.value))
          .toList();
    } catch (e) {
      debugPrint("Error fetching Firestore data: $e");
      return [];
    }
  }
}

class ChartData {
  final String date;
  final double amount;
  ChartData(this.date, this.amount);
}