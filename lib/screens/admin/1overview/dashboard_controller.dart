import 'package:turf/screens/admin/1overview/dashboard_templates.dart';
import 'package:turf/theme/app_color.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

class DashboardController extends GetxController {
  final _firestore = FirebaseFirestore.instance;
  RxBool isLoading = false.obs;
  RxInt totalTurfs = 0.obs;
  RxInt totalUsers = 0.obs;
  RxInt totalTickets = 0.obs;
  RxInt currentMonthIndex = (DateTime.now().month - 1).obs; // 0-11 for months
  var currentMonthRevenue = 0.0.obs;
  var pastMonthRevenue = 0.0.obs;
  var turfChartData = <DashboardChartData>[].obs;
  final RxList<LatestTurfRegistration> latestRegisteredTurfs =
      <LatestTurfRegistration>[].obs;
  final RxList<LatestSubscriptionTransaction> latestSubscriptionTransactions =
      <LatestSubscriptionTransaction>[].obs;
  final RxList<Map<String, dynamic>> monthlyRevenueData =
      <Map<String, dynamic>>[].obs;

  @override
  void onInit() {
    super.onInit();
    initializeData();
  }

  Future<void> initializeData() async {
    try {
      isLoading.value = true;
      await Future.wait([
        fetchTotalTurfs(),
        fetchTotalUsers(),
        fetchTotalTickets(),
        fetchLatestTurfRegistrations(),
        fetchLatestTurfSubscriptionTransaction(),
        loadMonthlyRevenueData(),
        loadTurfData(),
        analyzeRevenueAndCustomers(),
      ]);
    } catch (e) {
      print("Error initializing dashboard data: $e");
      Get.snackbar('Error', 'Initializing DashBoard Data Error',
          snackPosition: SnackPosition.BOTTOM, backgroundColor: AppColors.red);
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> loadMonthlyRevenueData() async {
    try {
      final data = await getMonthlyDataWithRevenue('Bookings-History');
      monthlyRevenueData.assignAll(data);
    } catch (e) {
      print('Error loading monthly revenue data: $e');
      Get.snackbar('Error', 'Loading Monthly Revenue Data Error',
          snackPosition: SnackPosition.BOTTOM, backgroundColor: AppColors.red);
    }
  }

  Future<void> fetchTotalTurfs() async {
    try {
      final turfsRef = await _firestore.collection('Turfs').get();
      totalTurfs.value = turfsRef.docs.length;
    } catch (e) {
      print("Error fetching turfs: $e");
      Get.snackbar('Error', 'Fetching Turfs Data Error',
          snackPosition: SnackPosition.BOTTOM, backgroundColor: AppColors.red);
    }
  }

  Future<void> fetchTotalTickets() async {
    try {
      final ticketsRef = await _firestore.collection('Tickets').get();
      totalTickets.value = ticketsRef.docs.length;
    } catch (e) {
      print('Error in Fetching Tickets Data: $e');
      Get.snackbar('Error', 'Fetching Tickets Data Error',
          snackPosition: SnackPosition.BOTTOM, backgroundColor: AppColors.red);
    }
  }

  Future<void> fetchTotalUsers() async {
    try {
      final usersRef = await _firestore
          .collection('Users')
          .where('user_type', isEqualTo: 'User')
          .get();
      totalUsers.value = usersRef.docs.length;
    } catch (e) {
      print("Error fetching users: $e");
      Get.snackbar('Error', 'Fetching User Data Error',
          snackPosition: SnackPosition.BOTTOM, backgroundColor: AppColors.red);
    }
  }

  Future<void> analyzeRevenueAndCustomers() async {
    try {
      final now = DateTime.now();
      final currentMonth = DateFormat('yyyy-MM').format(now);
      final lastMonth =
          DateFormat('yyyy-MM').format(DateTime(now.year, now.month - 1));

      final snapshot = await _firestore.collection('Bookings-History').get();

      currentMonthRevenue.value = 0.0;
      pastMonthRevenue.value = 0.0;

      for (var doc in snapshot.docs) {
        final timestamp = (doc['date'] as Timestamp).toDate();
        final monthKey = DateFormat('yyyy-MM').format(timestamp);
        final totalAmount = double.tryParse(doc['total_amount'] ?? '0') ?? 0.0;

        if (monthKey == currentMonth) {
          currentMonthRevenue.value += totalAmount;
        } else if (monthKey == lastMonth) {
          pastMonthRevenue.value += totalAmount;
        }
      }
    } catch (e) {
      print("Error in revenue analysis: $e");
      Get.snackbar('Error', 'Revenue Analysis Error',
          snackPosition: SnackPosition.BOTTOM, backgroundColor: AppColors.red);
    }
  }

  Future<List<Map<String, dynamic>>> getMonthlyDataWithRevenue(
      String collectionName) async {
    try {
      final firestore = FirebaseFirestore.instance;
      final querySnapshot = await firestore.collection(collectionName).get();

      // Date formatters - one for parsing, one for display
      const monthNames = [
        "Jan",
        "Feb",
        "Mar",
        "Apr",
        "May",
        "Jun",
        "Jul",
        "Aug",
        "Sep",
        "Oct",
        "Nov",
        "Dec"
      ];
      final monthFormat = DateFormat('MM');
      final yearFormat = DateFormat('yyyy');

      final uniqueMonths = <String, DateTime>{};
      final monthlyRevenue = <String, double>{};

      for (final doc in querySnapshot.docs) {
        final data = doc.data();

        if (data.containsKey('date')) {
          try {
            final timestamp = data['date'] as Timestamp;
            final date = timestamp.toDate();

            final monthNum = int.parse(monthFormat.format(date));
            final year = yearFormat.format(date);
            final monthKey = '$monthNum-$year';

            uniqueMonths[monthKey] = DateTime(date.year, date.month);

            if (data.containsKey('paid_amount')) {
              final amount = (data['paid_amount'] is num)
                  ? (data['paid_amount'] as num).toDouble()
                  : double.tryParse(data['paid_amount'].toString()) ?? 0.0;

              monthlyRevenue.update(
                monthKey,
                (existing) => existing + amount,
                ifAbsent: () => amount,
              );
            }
          } catch (e) {
            print('Error processing document ${doc.id}: $e');
          }
        }
      }

      final combinedResults = uniqueMonths.entries.map((entry) {
        final monthKey = entry.key;
        final date = entry.value;
        final monthAbbr = monthNames[date.month - 1];
        final displayName = '$monthAbbr ${date.year}';

        return {
          'month': displayName, // e.g. "Feb 2023"
          'month_abbr': monthAbbr, // e.g. "Feb"
          'year': date.year, // e.g. 2023
          'month_number': date.month, // e.g. 2 (for February)
          'total_paid': monthlyRevenue[monthKey] ?? 0.0,
          'has_revenue_data': monthlyRevenue.containsKey(monthKey),
        };
      }).toList()
        ..sort((a, b) {
          if (a['year'] != b['year']) {
            return (a['year'] as int).compareTo(b['year'] as int);
          }
          return (a['month_number'] as int).compareTo(b['month_number'] as int);
        });
      return combinedResults;
    } catch (e) {
      print('Error fetching monthly data: $e');
      throw Exception('Failed to fetch monthly data with revenue');
    }
  }

  Future<List<Map<String, dynamic>>> fetchTurfRegistration() async {
    final turfRef = await _firestore.collection('Turfs').get();

    // Get current date
    final now = DateTime.now();
    final currentMonth = now.month;
    final currentYear = now.year;

    // Initialize month counter map
    Map<String, int> monthCounter = {
      "Jan": 0,
      "Feb": 0,
      "Mar": 0,
      "Apr": 0,
      "May": 0,
      "Jun": 0,
      "Jul": 0,
      "Aug": 0,
      "Sep": 0,
      "Oct": 0,
      "Nov": 0,
      "Dec": 0,
    };

    const monthNames = [
      "Jan",
      "Feb",
      "Mar",
      "Apr",
      "May",
      "Jun",
      "Jul",
      "Aug",
      "Sep",
      "Oct",
      "Nov",
      "Dec"
    ];

    // Count turfs by month (only for current year)
    for (var doc in turfRef.docs) {
      final turfTimeStamp = (doc['created_at'] as Timestamp).toDate();

      // Only count turfs from the current year
      if (turfTimeStamp.year == currentYear) {
        final monthIndex = turfTimeStamp.month - 1; // Convert to 0-based index
        final monthName = monthNames[monthIndex];

        monthCounter[monthName] = monthCounter[monthName]! + 1;
      }
    }

    // Convert to List<Map<String, dynamic>> format - only up to current month
    List<Map<String, dynamic>> result = [];
    for (int i = 0; i < currentMonth; i++) {
      final monthName = monthNames[i];
      result.add({
        'month': monthName,
        'count': monthCounter[monthName]!,
      });
    }

    return result;
  }

  Future<void> loadTurfData() async {
    try {
      isLoading.value = true;
      final monthlyData = await fetchTurfRegistration();
      turfChartData.value = monthlyData
          .map((item) =>
              DashboardChartData(item['month'], item['count'].toDouble()))
          .toList();
    } catch (e) {
      // Handle error - show fallback data
      turfChartData.value = [
        DashboardChartData('Jan', 300),
        DashboardChartData('Feb', 1000),
        DashboardChartData('Mar', 2500),
        DashboardChartData('Apr', 4000),
        DashboardChartData('May', 6000),
        DashboardChartData('Jun', 8000),
        DashboardChartData('Jul', 9000),
        DashboardChartData('Aug', 10000),
      ];
      print('Error loading turf data: $e');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> fetchLatestTurfRegistrations() async {
    try {
      final querySnapshot = await _firestore
          .collection('Turfs')
          .orderBy('created_at', descending: true)
          .limit(5)
          .get();

      List<Future<LatestTurfRegistration>> registrationFutures = [];

      for (var doc in querySnapshot.docs) {
        registrationFutures.add(_fetchUserAndBuildRegistration(doc));
      }

      final List<LatestTurfRegistration> fetchedRegistrations =
          await Future.wait(registrationFutures);

      latestRegisteredTurfs.assignAll(fetchedRegistrations);

      print('latest Turf Registrations: $latestRegisteredTurfs');
    } catch (e) {
      print('Error in Fetching Turfs: $e');
      Get.snackbar(
        'Error',
        'Fetching Latest Turf Registrations Error',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: AppColors.red,
      );
    }
  }

  Future<LatestTurfRegistration> _fetchUserAndBuildRegistration(
      DocumentSnapshot turfDoc) async {
    final String ownerEmail = turfDoc['owner_email'] as String? ?? '';
    final turfCreatedAt =
        turfDoc['created_at'] as Timestamp? ?? Timestamp.now();

    String userName = 'Unknown User';
    String userProfileUrl = '';

    if (ownerEmail.isNotEmpty) {
      final userData = await _firestore
          .collection('Users')
          .where('email', isEqualTo: ownerEmail)
          .limit(1)
          .get();

      if (userData.docs.isNotEmpty) {
        userName = userData.docs.first['name'] as String? ?? 'Unknown User';
        userProfileUrl =
            userData.docs.first['profile_pic_Url'] as String? ?? '';
      }
    }

    return LatestTurfRegistration(
      userName: userName,
      userProfileUrl: userProfileUrl,
      createdAt: turfCreatedAt,
    );
  }

  Future<void> fetchLatestTurfSubscriptionTransaction() async {
    try {
      final querySnapshot = await _firestore
          .collectionGroup('Subscription')
          .orderBy('activated_at', descending: true)
          .limit(5)
          .get();

      if (querySnapshot.docs.isEmpty) {
        latestSubscriptionTransactions.clear();
        print('No latest subscription documents found.');
        return;
      }

      List<Future<LatestSubscriptionTransaction?>> transactionFutures = [];

      for (var doc in querySnapshot.docs) {
        transactionFutures.add(_processSubscriptionDocument(doc));
      }

      final List<LatestSubscriptionTransaction> processedTransactions =
          (await Future.wait(transactionFutures))
              .whereType<LatestSubscriptionTransaction>()
              .toList();

      latestSubscriptionTransactions.assignAll(processedTransactions);

      print(
          'Latest Subscription Transactions: $latestSubscriptionTransactions');
    } catch (e, stackTrace) {
      print('Error fetching latest turf subscription transactions: $e');
      print('stackTrace: $stackTrace');
      Get.snackbar(
        'Error',
        'Failed to fetch latest subscription transactions',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: AppColors.red,
      );
    }
  }

  Future<LatestSubscriptionTransaction?> _processSubscriptionDocument(
      DocumentSnapshot doc) async {
    try {
      final package = doc['subscription_name'] as String? ?? 'N/A';
      final activatedAt = doc['activated_at'] as Timestamp? ?? Timestamp.now();
      final isActivated = doc['is_subscription_active'] as bool? ?? false;
      final userEmail = doc['owner_email'] as String? ?? '';

      String userName = 'Unknown User';
      int subsPrice = 0;

      if (userEmail.isNotEmpty) {
        final userRef = await _firestore
            .collection('Users')
            .where('email', isEqualTo: userEmail)
            .limit(1)
            .get();
        if (userRef.docs.isNotEmpty) {
          userName = userRef.docs.first['name'] as String? ?? 'Unknown User';
        }
      }

      if (package != 'N/A') {
        final subsRef = await _firestore
            .collection('Subscriptions')
            .where('subscription_name', isEqualTo: package)
            .limit(1)
            .get();
        if (subsRef.docs.isNotEmpty) {
          final priceData = subsRef.docs.first['price'];
          if (priceData is int) {
            subsPrice = priceData;
          } else if (priceData is num) {
            subsPrice = priceData.toInt();
          }
        }
      }

      return LatestSubscriptionTransaction(
        userName: userName,
        package: package,
        price: subsPrice,
        isActive: isActivated,
        purchasedAt: activatedAt,
      );
    } catch (e) {
      print('Error processing subscription document ${doc.id}: $e');
      return null;
    }
  }
}
