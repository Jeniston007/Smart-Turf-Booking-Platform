// ignore_for_file: avoid_print

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

class TrufRevenueAndCustomerAnalysisController extends GetxController {
  final String trufId;

  TrufRevenueAndCustomerAnalysisController({required this.trufId});

  // Observables
  var currentMonthRevenue = 0.0.obs;
  var pastMonthRevenue = 0.0.obs;
  var currentMonthCustomerCount = 0.obs;
  var pastMonthCustomerCount = 0.obs;
  var predictedValue = <String, dynamic>{}.obs;
  var revenueChangePercentage = 0.0.obs;
  var customerChangePercentage = 0.0.obs;
  var selectedRange = 'This Month'.obs;

  RxBool isLoading=true.obs;

  @override
  void onInit() {
    super.onInit();
    analyzeRevenueAndCustomers();
  }

  Future<void> analyzeRevenueAndCustomers() async {
    try {
      isLoading.value=true;
      final now = DateTime.now();

      // Define current and past month start and end dates
      DateTime currentMonthStart;
      DateTime currentMonthEnd;
      DateTime pastMonthStart;
      DateTime pastMonthEnd;

      print('🔍 Selected Range: ${selectedRange.value}');

      if (selectedRange.value == 'This Month') {
        currentMonthStart = DateTime(now.year, now.month, 1);
        currentMonthEnd = DateTime(now.year, now.month + 1, 0);
        pastMonthStart = DateTime(now.year, now.month - 1, 1);
        pastMonthEnd = DateTime(now.year, now.month, 0);
      } else if (selectedRange.value == 'Last 2 Months') {
        currentMonthStart = DateTime(now.year, now.month - 1, 1);
        currentMonthEnd = DateTime(now.year, now.month, 0);
        pastMonthStart = DateTime(now.year, now.month - 2, 1);
        pastMonthEnd = DateTime(now.year, now.month - 1, 0);
      } else {
        // Last 3 Months
        currentMonthStart = DateTime(now.year, now.month - 2, 1);
        currentMonthEnd = DateTime(now.year, now.month - 1, 0);
        pastMonthStart = DateTime(now.year, now.month - 3, 1);
        pastMonthEnd = DateTime(now.year, now.month - 2, 0);
      }

      print('📅 Current Month Range: $currentMonthStart ➡️ $currentMonthEnd');
      print('📅 Past Month Range: $pastMonthStart ➡️ $pastMonthEnd');

      // Reset values
      currentMonthRevenue.value = 0.0;
      currentMonthCustomerCount.value = 0;
      pastMonthRevenue.value = 0.0;
      pastMonthCustomerCount.value = 0;

      final snapshot = await FirebaseFirestore.instance
          .collection('Bookings-History')
          .where('turf_id', isEqualTo: trufId)
          .get();

      print('📦 Total bookings fetched: ${snapshot.docs.length}');

      for (var doc in snapshot.docs) {
        final timestamp = (doc['date'] as Timestamp).toDate();
        final totalAmount = double.tryParse(doc['total_amount'] ?? '0') ?? 0.0;

        if (timestamp
                .isAfter(currentMonthStart.subtract(const Duration(days: 1))) &&
            timestamp.isBefore(currentMonthEnd.add(const Duration(days: 1)))) {
          currentMonthRevenue.value += totalAmount;
          currentMonthCustomerCount.value++;
        } else if (timestamp
                .isAfter(pastMonthStart.subtract(const Duration(days: 1))) &&
            timestamp.isBefore(pastMonthEnd.add(const Duration(days: 1)))) {
          pastMonthRevenue.value += totalAmount;
          pastMonthCustomerCount.value++;
        }
      }

      print('💰 Current Month Revenue: ${currentMonthRevenue.value}');
      print('👥 Current Month Customers: ${currentMonthCustomerCount.value}');
      print('💰 Past Month Revenue: ${pastMonthRevenue.value}');
      print('👥 Past Month Customers: ${pastMonthCustomerCount.value}');

      // % Change Calculation
      if (pastMonthRevenue.value != 0) {
        revenueChangePercentage.value =
            ((currentMonthRevenue.value - pastMonthRevenue.value) /
                    pastMonthRevenue.value) *
                100;
        if (revenueChangePercentage.value > 100) {
          revenueChangePercentage.value = 100;
        }
      } else {
        revenueChangePercentage.value = 0.0;
      }

      if (pastMonthCustomerCount.value != 0) {
        customerChangePercentage.value =
            ((currentMonthCustomerCount.value - pastMonthCustomerCount.value) /
                    pastMonthCustomerCount.value) *
                100;
        if (customerChangePercentage.value > 100) {
          customerChangePercentage.value = 100;
        }
      } else {
        customerChangePercentage.value = 0.0;
      }

      print('📊 Running prediction...');
      _runLinearRegression();
      update();
    } catch (e) {
      print("❌ Error in revenue analysis: $e");
    } finally {
      update();
    }
  }

  void _runLinearRegression() {
    final xValues = [1, 2];
    final revenueY = [pastMonthRevenue.value, currentMonthRevenue.value];
    final customerY = [
      pastMonthCustomerCount.value.toDouble(),
      currentMonthCustomerCount.value.toDouble()
    ];

    double revenueSlope = _calculateSlope(xValues, revenueY);
    double revenueIntercept =
        _calculateIntercept(xValues, revenueY, revenueSlope);
    double predictedRevenue = revenueSlope * 3 + revenueIntercept;

    double customerSlope = _calculateSlope(xValues, customerY);
    double customerIntercept =
        _calculateIntercept(xValues, customerY, customerSlope);
    double predictedCustomerCount = customerSlope * 3 + customerIntercept;

    predictedValue.value = {
      'month': DateFormat('MMMM')
          .format(DateTime.now().add(const Duration(days: 30))),
      'revenue': predictedRevenue.round(),
      'customer_count': predictedCustomerCount.round(),
    };
    isLoading.value=false;
    
  }

  double _calculateSlope(List<int> x, List<double> y) {
    int n = x.length;
    double sumX = x.reduce((a, b) => a + b).toDouble();
    double sumY = y.reduce((a, b) => a + b);
    double sumXY = 0;
    double sumX2 = 0;

    for (int i = 0; i < n; i++) {
      sumXY += x[i] * y[i];
      sumX2 += x[i] * x[i];
    }

    return (n * sumXY - sumX * sumY) / (n * sumX2 - sumX * sumX);
  }

  double _calculateIntercept(List<int> x, List<double> y, double slope) {
    int n = x.length;
    double sumX = x.reduce((a, b) => a + b).toDouble();
    double sumY = y.reduce((a, b) => a + b);

    return (sumY - slope * sumX) / n;
  }
}
