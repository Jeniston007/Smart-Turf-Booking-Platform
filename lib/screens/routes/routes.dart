import 'package:turf/screens/admin/10Help_Suppout/full_ticket_view_screen.dart';
import 'package:turf/screens/admin/10Help_Suppout/raise_ticket_screen.dart';
import 'package:turf/screens/admin/2turf_management/add_turfs_screen.dart';
import 'package:turf/screens/admin/2turf_management/update_turfs_screen.dart';
import 'package:turf/screens/admin/9settings/admin_my_account_screen.dart';
import 'package:turf/screens/admin/9settings/settings_screen.dart';
import 'package:turf/screens/admin/users/add_users_screen.dart';
import 'package:turf/screens/admin/users/edit_user_screen.dart';
import 'package:turf/screens/admin/users/users_screen.dart';
import 'package:turf/screens/auth/checking_auth.dart';
import 'package:turf/screens/auth/forgot_password_screen.dart';
import 'package:turf/screens/auth/signin_screen.dart';
import 'package:turf/screens/auth/signup_screen.dart';
import 'package:turf/screens/manager/manager_main_screen.dart';
import 'package:turf/screens/onboarding/get_started_screen.dart';
import 'package:turf/screens/onboarding/onboarding_screen.dart';
import 'package:turf/screens/owner/owner_screens.dart/booking_screen.dart';
import 'package:turf/screens/routes/admin_main_screen.dart';
import 'package:turf/screens/user/booking/coupon_selection.dart';
import 'package:turf/screens/user/home_u/user_home_screens.dart';
import 'package:turf/screens/user/home_u/user_main_screen.dart';
import 'package:turf/screens/user/profile/user_profile_screen.dart';
import 'package:turf/screens/user/support/user_full_ticket_view_screen.dart';
import 'package:turf/screens/user/user_booking_details.dart';
import 'package:turf/screens/user/user_order_cancellation_screen.dart';
import 'package:turf/screens/user/users_orders_screen.dart';
import 'package:get/get.dart';

class AppRoutes {
  static final routes = [
    GetPage(
      name: '/',
      page: () => const CheckingAuth(), // Set initial route to check auth
    ),
    GetPage(
      name: '/onboarding',
      page: () => const OnboardingScreen(),
    ),
    GetPage(
      name: '/getstarted',
      page: () => const GetStartedScreen(),
    ),
    GetPage(
      name: '/signin',
      page: () => const SigninScreen(),
    ),
    GetPage(
      name: '/signup',
      page: () => const SignupScreen(),
    ),
    GetPage(name: '/checkingAuth', page: () => const CheckingAuth()),
    GetPage(
      name: '/forgotpassword',
      page: () => const ForgotPasswordScreen(),
    ),
    GetPage(
      name: '/adminmainscreen',
      page: () => const AdminMainScreen(),
      transition: Transition.cupertinoDialog,
    ),
    GetPage(
      name: '/managermainscreen',
      page: () => const ManagerMainScreen(),
      transition: Transition.cupertinoDialog,
    ),
    GetPage(
      name: '/usermainscreen',
      page: () => const UserMainScreen(), // Add this missing route
      transition: Transition.cupertino,
    ),
    GetPage(
      name: '/ownerbookingscreen',
      page: () {
        // Get arguments passed when navigating to this route
        final args = Get.arguments;
        return OwnerBookingScreen(turf: args['turf']);
      },
      transition: Transition.cupertino,
    ),
    GetPage(
      name: '/addturfscreen',
      page: () => const AddTurfScreen(),
      transition: Transition.cupertino,
    ),
    GetPage(
      name: '/adduserscreen',
      page: () => const AddUserScreen(),
      transition: Transition.cupertino,
    ),
    GetPage(
      name: '/settingsscreen',
      page: () => const SettingsScreen(),
      transition: Transition.cupertino,
    ),
    GetPage(
      name: '/userlistscreen',
      page: () => const UserListScreen(),
      transition: Transition.cupertino,
    ),
    GetPage(
        name: '/userhomescreens',
        page: () => const UserHomeScreens(),
        transition: Transition.cupertino),
    GetPage(
      name: '/userhomescreen',
      page: () => const UserHomeScreens(),
      transition: Transition.cupertino,
    ),
    GetPage(
      name: '/userorderscreen',
      page: () => const UserOrdersScreen(),
      transition: Transition.cupertino,
    ),
    GetPage(
      name: '/userorderprogressscreen',
      page: () => const UserOrderCancellationScreen(),
      transition: Transition.cupertino,
    ),
    GetPage(
      name: '/userfavouritescreen',
      page: () => const UserOrderCancellationScreen(),
      transition: Transition.cupertino,
    ),
    GetPage(
      name: '/userbookingdetailsscreen',
      page: () => const UserBookingDetailsScreen(
        iscalledProfile: false,
      ),
      transition: Transition.cupertino,
    ),
    GetPage(
      name: '/userprofilescreen',
      page: () => const UserProfileScreen(),
      transition: Transition.cupertino,
    ),
    GetPage(
      name: '/raiseticketscreen',
      page: () => const RaiseTicketScreen(),
      transition: Transition.cupertino,
    ),
    GetPage(
      name: '/editUserscreen',
      page: () => const EditUserScreen(userId: ''),
      transition: Transition.cupertino,
    ),
    GetPage(
      name: '/editTurfscreen',
      page: () => const EditTurfScreen(
        turfId: null,
      ),
      transition: Transition.cupertino,
    ),
    GetPage(
      name: '/fullticketviewscreen',
      page: () => const FullTicketViewScreen(),
      transition: Transition.cupertino,
    ),
    GetPage(
      name: '/adminmyaccountscreen',
      page: () => const AdminMyAccountScreen(),
      transition: Transition.cupertino,
    ),
    GetPage(
      name: '/userfullticketviewscreen',
      page: () => const UserFullTicketViewScreen(),
    ),
    GetPage(
      name: '/userticketsscreen',
      page: () => const UserFullTicketViewScreen(),
    ),
    GetPage(
      name: '/coupon',
      page: () => const CouponSelectionScreen(),
    ),
  ];
}
