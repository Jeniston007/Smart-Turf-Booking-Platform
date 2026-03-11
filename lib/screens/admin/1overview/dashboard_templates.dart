import 'package:cloud_firestore/cloud_firestore.dart';

class ChartData {
  ChartData(this.month, this.value);
  final String month;
  final double value;
}

class DashboardChartData {
  DashboardChartData(this.month, this.value);
  final String month;
  final double value;
}

class LatestTurfRegistration {
  final String userName;
  final String userProfileUrl;
  final Timestamp createdAt;

  LatestTurfRegistration(
      {required this.userName,
      required this.userProfileUrl,
      required this.createdAt});
}

class LatestSubscriptionTransaction {
  final String userName;
  final String package;
  final int price;
  final bool isActive;
  final Timestamp purchasedAt;

  LatestSubscriptionTransaction(
      {required this.userName,
      required this.package,
      required this.price,
      required this.isActive,
      required this.purchasedAt});
}
