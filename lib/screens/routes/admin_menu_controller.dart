import 'package:turf/screens/admin/5notifcations/notification_screen.dart';
import 'package:turf/screens/admin/6Marking_Promotion/marketing_screen.dart';
import 'package:turf/screens/admin/8booking/booking_screen.dart';
import 'package:turf/screens/admin/1overview/dashboard_screen.dart';
import 'package:turf/screens/admin/9settings/settings_screen.dart';
import 'package:turf/screens/admin/10Help_Suppout/support_screen.dart';
import 'package:turf/screens/admin/2turf_management/turfs_table_screen.dart';
import 'package:turf/screens/admin/subscription/subscription_screen.dart';
import 'package:turf/screens/admin/users/users_screen.dart';
import 'package:get/get.dart';

import '../user/turf/cancelrefund.dart';

class SideMenuController extends GetxController {
  RxInt menuindex = 0.obs;

  var menupage = [
    const DashboardScreen(), // 0 - Dashboard
    const TurfListScreen(), // 1 - Turfs
    const UserListScreen(), // 2 - Users
    const NotificationsScreen(), // 3 - Notifications
    SubscriptionMainScreen(), // 4 - Subscription
    const MarketingPromotionScreen(), // 5 - Marketing Promotion
    const BookingScreen(), // 6 - Booking
    const SettingsScreen(), // 7 - Settings
    const SupportScreen(), // 8 - Help/Support
    const CancelRefundScreen(), // 9 - Cancellations/Refunds
  ];
}
