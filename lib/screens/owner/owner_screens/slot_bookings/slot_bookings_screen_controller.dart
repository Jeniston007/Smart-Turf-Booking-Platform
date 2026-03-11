import 'package:turf/screens/admin/templates/user_template.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

class SlotBookingsScreenController extends GetxController {
  String formatDate = '';

  // Add the Rx variable for filter selection
  final selectedFilter = 'all'.obs;

  // Add the setFilter method
  void setFilter(String filter) {
    selectedFilter.value = filter;
  }

  String formatStringToMonthDayOrdinal(String dateString) {
    final DateFormat inputFormat = DateFormat('MMMM d, yyyy');
    final DateTime date = inputFormat.parse(dateString);
    final String month = DateFormat.MMMM().format(date);
    final int day = date.day;
    final int year = date.year;
    String suffix;
    if (day >= 11 && day <= 13) {
      suffix = 'th';
    } else {
      switch (day % 10) {
        case 1:
          suffix = 'st';
          break;
        case 2:
          suffix = 'nd';
          break;
        case 3:
          suffix = 'rd';
          break;
        default:
          suffix = 'th';
          break;
      }
    }
    formatDate = '$month $day$suffix, $year';
    return '$month $day$suffix';
  }

  Future<UUser> fetchUsername(String email) async {
    final userRef = await FirebaseFirestore.instance
        .collection('Users')
        .where('email', isEqualTo: email)
        .limit(1)
        .get();
    final user = UUser.fromFirestore(userRef.docs.first);
    return user;
  }
}
