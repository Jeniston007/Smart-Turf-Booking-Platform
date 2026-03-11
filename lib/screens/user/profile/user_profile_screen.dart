import 'dart:ui';

import 'package:turf/components/loading_progress_indicator.dart';
import 'package:turf/components/network_check/network_status_helper.dart';
import 'package:turf/components/network_check/network_widget.dart';
import 'package:turf/screens/admin/settings/privacy_policy_screen.dart';
import 'package:turf/screens/admin/settings/terms_conditions_screen.dart';
import 'package:turf/screens/auth/signin_screen.dart';
import 'package:turf/screens/user/profile/Edit_account_screen.dart';
import 'package:turf/screens/user/profile/about_us_screen.dart';
import 'package:turf/screens/user/profile/claimed_vouchers.dart';
import 'package:turf/screens/user/profile/controlller/profile_controller.dart';
import 'package:turf/screens/user/profile/faq_screen.dart';
import 'package:turf/screens/user/profile/host_login.dart';
import 'package:turf/screens/user/profile/reviews.dart';
import 'package:turf/screens/user/profile/supercoin_guide.dart';
import 'package:turf/screens/user/profile/user_refund_cancellation_screen.dart';
import 'package:turf/screens/user/supercoin/supercoin_main_Screen.dart';
import 'package:turf/screens/user/support/user_tickets_screen.dart';
import 'package:turf/screens/user/user_booking_details.dart';
import 'package:turf/theme/gradiant_elevated_button.dart';
import 'package:turf/theme/theme_provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:package_info_plus/package_info_plus.dart';

class UserProfileScreen extends StatefulWidget {
  const UserProfileScreen({super.key});

  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  Map<String, dynamic>? appInfo;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final currentUser = FirebaseAuth.instance.currentUser!;
  final ProfileController controller = Get.put(ProfileController());

  // Format supercoin count with k/M abbreviations
  String _formatSupercoinCount(int count) {
    if (count >= 1000000) {
      return '${(count / 1000000).toStringAsFixed(count % 1000000 == 0 ? 0 : 1)}M';
    } else if (count >= 10000) {
      return '${(count / 1000).toStringAsFixed(count % 1000 == 0 ? 0 : 1)}k';
    }
    return count.toString();
  }

  @override
  void initState() {
    super.initState();
    _initPackageInfo();
    fetchAppInfo();
  }

  PackageInfo _packageInfo = PackageInfo(
    appName: 'Unknown',
    packageName: 'Unknown',
    version: 'Unknown',
    buildNumber: 'Unknown',
    buildSignature: 'Unknown',
    installerStore: 'Unknown',
  );

  Future<void> _initPackageInfo() async {
    final info = await PackageInfo.fromPlatform();
    if (mounted) {
      setState(() {
        _packageInfo = info;
      });
    }
  }

  void fetchAppInfo() async {
    final doc = await FirebaseFirestore.instance
        .collection('Company')
        .doc("XECpUeXcHe9lg5bkipFK")
        .get();

    if (doc.exists) {
      if (mounted) {
        setState(() {
          appInfo = doc.data();
        });
      }
    }
  }

  Future signOut() async {
    await FirebaseAuth.instance.signOut();
    Get.back();
    debugPrint('---------Signout Successfully----------');
    Get.offAll(() => const SigninScreen());
  }

  // Helper method to get user ID for navigation
  String? _getUserIdForNavigation() {
    final user = controller.userModel.value;
    if (user == null) return null;

    // Try multiple possible ID fields
    if (user.id.isNotEmpty) return user.id;
    if (user.uid.isNotEmpty) return user.uid;
    if (user.userID.isNotEmpty) return user.userID;

    // Fallback to Firebase Auth UID
    return currentUser.uid;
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
                    fontWeight: FontWeight.w600,
                    fontFamily: 'Poppins',
                  ),
            ),
            const SizedBox(height: 10),
            Text('Please check your network settings',
                style: Theme.of(context).textTheme.bodyLarge!.copyWith(
                      color: Theme.of(context).colorScheme.tertiary,
                      fontFamily: 'Poppins',
                      fontWeight: FontWeight.w600,
                    )),
            const SizedBox(height: 20),
            FilledButton.icon(
              icon: const Icon(Icons.refresh),
              label: const Text(
                'Retry Connection',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontWeight: FontWeight.w600,
                ),
              ),
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.tertiary,
                foregroundColor: Theme.of(context).colorScheme.onTertiary,
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
              onPressed: () async {
                final result = await Connectivity().checkConnectivity();
                if (result != ConnectivityResult.none) {
                  setState(() {
                    _initPackageInfo();
                    fetchAppInfo();
                  });
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPageScreenUI(BuildContext context) {
    const textStyle = TextStyle(
      fontFamily: 'Poppins',
      fontWeight: FontWeight.w600,
    );
    const primaryColor = Color(0xFF972DDB);

    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 1, 1, 1),
      body: Stack(
        children: [
          // Base solid dark background
          Container(
            color: const Color.fromARGB(255, 1, 1, 1),
          ),
          // Radial gradient overlay on top-left
          Positioned(
            top: 40,
            left: -150,
            child: Container(
              width: 800,
              height: 800,
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  colors: [
                    const Color(0xFF972DDB).withOpacity(0.35),
                    const Color(0xFF972DDB).withOpacity(0.0),
                  ],
                ),
              ),
            ),
          ),
          // Main content with AppBar and body
          Column(
            children: [
              // Obx used here to get the current user data from the controller
              Obx(() {
                final userModel = controller.userModel.value;
                final supercoinCount = userModel?.supercoin ?? 0;

                return Container(
                  decoration: const BoxDecoration(
                    color: Colors.transparent,
                  ),
                  child: AppBar(
                    elevation: 0,
                    backgroundColor: Colors.transparent,
                    leading: IconButton(
                      iconSize: 24,
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                      onPressed: () => Get.back(),
                    ),
                    title: Text(
                      'Profile',
                      style: textStyle.copyWith(
                        color: Colors.white,
                        fontSize: 24,
                      ),
                    ),
                    actions: [
                      if (userModel != null)
                        Padding(
                          padding: const EdgeInsets.only(right: 16.0),
                          child: GestureDetector(
                            onTap: () {
                              final userId = _getUserIdForNavigation();
                              if (userId == null) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Loading profile data...'),
                                    duration: Duration(seconds: 1),
                                  ),
                                );
                                return;
                              }
                              Get.to(() => SupercoinMainScreen(userId: userId));
                            },
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(25.0),
                              child: BackdropFilter(
                                filter:
                                    ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12.0, vertical: 8.0),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(25.0),
                                    border: Border.all(
                                      color: Colors.white.withOpacity(0.2),
                                      width: 1,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        _formatSupercoinCount(supercoinCount),
                                        style: textStyle.copyWith(
                                          color: Colors.white.withOpacity(0.9),
                                          fontSize: 14,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Image.asset(
                                        'assets/coin.png',
                                        width: 24,
                                        height: 24,
                                        fit: BoxFit.contain,
                                        errorBuilder:
                                            (context, error, stackTrace) {
                                          return const Icon(
                                              Icons.monetization_on,
                                              size: 24,
                                              color: Colors.amber);
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              }),
              Expanded(
                child: Obx(() {
                  final user = controller.userModel.value;

                  if (user == null) {
                    return const Center(child: LoadingProgressIndicator());
                  }

                  return SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24.0),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 24),
                            // Profile Header
                            Row(
                              children: [
                                SizedBox(
                                  width: 66,
                                  height: 66,
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(16.0),
                                    child: BackdropFilter(
                                      filter: ImageFilter.blur(
                                          sigmaX: 5, sigmaY: 5),
                                      child: Container(
                                        decoration: BoxDecoration(
                                            color:
                                                primaryColor.withOpacity(0.2),
                                            borderRadius:
                                                BorderRadius.circular(16.0),
                                            border: Border.all(
                                                color: primaryColor
                                                    .withOpacity(0.4))),
                                        child: user.photoUrl
                                                .toString()
                                                .isNotEmpty
                                            ? ClipRRect(
                                                borderRadius:
                                                    BorderRadius.circular(16.0),
                                                child: Image.network(
                                                  user.photoUrl,
                                                  fit: BoxFit.cover,
                                                  width: 66,
                                                  height: 66,
                                                  errorBuilder: (context, error,
                                                      stackTrace) {
                                                    final email = _auth
                                                        .currentUser?.email;
                                                    final initial = email !=
                                                                null &&
                                                            email.isNotEmpty
                                                        ? email[0].toUpperCase()
                                                        : '?';
                                                    return Center(
                                                      child: Text(
                                                        initial,
                                                        style:
                                                            textStyle.copyWith(
                                                          fontSize: 28,
                                                          color: Colors.white,
                                                        ),
                                                      ),
                                                    );
                                                  },
                                                ),
                                              )
                                            : Center(
                                                child: Text(
                                                  _auth.currentUser?.email !=
                                                              null &&
                                                          _auth.currentUser!
                                                              .email!.isNotEmpty
                                                      ? _auth.currentUser!
                                                          .email![0]
                                                          .toUpperCase()
                                                      : '?',
                                                  style: textStyle.copyWith(
                                                    fontSize: 28,
                                                    color: Colors.white,
                                                  ),
                                                ),
                                              ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        user.name.isNotEmpty
                                            ? user.name
                                            : 'User',
                                        style: textStyle.copyWith(
                                          fontSize: 20,
                                          color: Colors.white,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      if (currentUser.phoneNumber != null &&
                                          currentUser.phoneNumber!.isNotEmpty)
                                        Text(
                                          currentUser.phoneNumber!,
                                          style: textStyle.copyWith(
                                            fontSize: 12,
                                            color:
                                                Colors.white.withOpacity(0.7),
                                          ),
                                        )
                                      else if (user.contactNumber.isNotEmpty)
                                        Text(
                                          '+91 ${user.contactNumber}',
                                          style: textStyle.copyWith(
                                            fontSize: 12,
                                            color:
                                                Colors.white.withOpacity(0.7),
                                          ),
                                        )
                                      else
                                        Text(
                                          currentUser.email ??
                                              'No contact info',
                                          style: textStyle.copyWith(
                                            fontSize: 12,
                                            color:
                                                Colors.white.withOpacity(0.7),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  onPressed: () async {
                                    await Get.to(
                                        (const UserEditAccountScreen()));
                                  },
                                  icon: ClipRRect(
                                    borderRadius: BorderRadius.circular(16),
                                    child: BackdropFilter(
                                      filter: ImageFilter.blur(
                                          sigmaX: 10, sigmaY: 10),
                                      child: Container(
                                        padding: const EdgeInsets.all(12),
                                        decoration: BoxDecoration(
                                            color:
                                                primaryColor.withOpacity(0.25),
                                            borderRadius:
                                                BorderRadius.circular(16),
                                            border: Border.all(
                                                color: primaryColor
                                                    .withOpacity(0.5))),
                                        child: const Icon(
                                          FluentIcons.edit_20_filled,
                                          size: 24,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 32),

                            // Supercoins Section
                            Row(
                              children: [
                                Text(
                                  'Claim Supercoins',
                                  style: textStyle.copyWith(
                                    fontSize: 20,
                                    color: Colors.white,
                                  ),
                                ),
                                IconButton(
                                  onPressed: () {
                                    Get.to(() =>
                                        const ClaimSupercoinGuideScreen());
                                  },
                                  icon: const Icon(
                                    Icons.info_outline,
                                    size: 18,
                                    color: primaryColor,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Expanded(
                                  child: _buildSupercoinCard(
                                    context: context,
                                    primaryColor: primaryColor,
                                    onTap: () {
                                      final userId = _getUserIdForNavigation();
                                      if (userId == null) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          const SnackBar(
                                            content:
                                                Text('Loading profile data...'),
                                            duration: Duration(seconds: 1),
                                          ),
                                        );
                                        return;
                                      }
                                      Get.to(() =>
                                          SupercoinMainScreen(userId: userId));
                                    },
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _buildVoucherCard(
                                    context: context,
                                    primaryColor: primaryColor,
                                    onTap: () {
                                      Get.to(() => const ClaimedVouchers());
                                    },
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 20),

                            // Your Bookings Section
                            Text(
                              'Your Bookings',
                              style: textStyle.copyWith(
                                fontSize: 20,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Expanded(
                                  child: _buildBookingCard(
                                    context: context,
                                    title: 'Total\nBookings',
                                    imageAsset: 'assets/bookings.png',
                                    primaryColor: primaryColor,
                                    onTap: () {
                                      Get.to(
                                          () => const UserBookingDetailsScreen(
                                                iscalledProfile: false,
                                              ));
                                    },
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _buildBookingCard(
                                    context: context,
                                    title: 'Refunds &\nCancellation',
                                    imageAsset: 'assets/refund.png',
                                    primaryColor: primaryColor,
                                    onTap: () {
                                      Get.to(() =>
                                          const UserRefundCancellationScreen(
                                            iscalledProfile: true,
                                          ));
                                    },
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 20),

                            // Support Section
                            Text(
                              'Support',
                              style: textStyle.copyWith(
                                fontSize: 20,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 16),
                            _buildListTile(
                              context: context,
                              title: 'Raise a Ticket',
                              leadingIcon:
                                  FluentIcons.ticket_horizontal_20_regular,
                              primaryColor: primaryColor,
                              onTap: () {
                                Get.to((const UserTicketsScreen()));
                              },
                            ),
                            const SizedBox(height: 12),
                            _buildListTile(
                              context: context,
                              title: 'FAQ',
                              leadingIcon:
                                  FluentIcons.question_circle_20_regular,
                              primaryColor: primaryColor,
                              onTap: () {
                                Get.to((const FaqScreen()));
                              },
                            ),

                            const SizedBox(height: 20),

                            // More Section
                            Text(
                              'More',
                              style: textStyle.copyWith(
                                fontSize: 20,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 16),
                            _buildListTile(
                              context: context,
                              title: 'About Us',
                              leadingIcon: FluentIcons.info_20_regular,
                              primaryColor: primaryColor,
                              onTap: () {
                                Get.to((const AboutUsScreen()));
                              },
                            ),
                            const SizedBox(height: 12),
                            _buildListTile(
                              context: context,
                              title: 'Terms & Conditions',
                              leadingIcon: FluentIcons.info_20_regular,
                              primaryColor: primaryColor,
                              onTap: () {
                                Get.to((const TermsConditionsScreen()));
                              },
                            ),
                            const SizedBox(height: 12),
                            _buildListTile(
                              context: context,
                              title: 'Privacy Policy',
                              leadingIcon: FluentIcons.info_20_regular,
                              primaryColor: primaryColor,
                              onTap: () {
                                Get.to((const PrivacyPolicyScreen()));
                              },
                            ),
                            const SizedBox(height: 12),
                            _buildListTile(
                              context: context,
                              title: 'My Reviews',
                              leadingIcon: FluentIcons.star_20_regular,
                              primaryColor: primaryColor,
                              onTap: () {
                                Get.to((const Reviews()));
                              },
                            ),
                            const SizedBox(height: 12),
                            _buildListTile(
                              context: context,
                              title: 'Host Login',
                              leadingIcon: FluentIcons.person_20_regular,
                              primaryColor: primaryColor,
                              onTap: () {
                                Get.to((const HostLogin()));
                              },
                            ),
                            const SizedBox(height: 12),
                            _buildListTile(
                              context: context,
                              title: 'Dark Theme',
                              leadingIcon: FluentIcons.weather_moon_20_regular,
                              primaryColor: primaryColor,
                              onTap: () {},
                              trailing: const ThemeSwitch(),
                            ),

                            const SizedBox(height: 32),

                            // Logout Button
                            GestureDetector(
                              onTap: () {
                                showDialog(
                                  context: context,
                                  builder: (context) => BackdropFilter(
                                    filter:
                                        ImageFilter.blur(sigmaX: 5, sigmaY: 5),
                                    child: AlertDialog(
                                      backgroundColor: const Color(0xFF313131)
                                          .withOpacity(0.5),
                                      shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(16),
                                          side: BorderSide(
                                              color: Colors.white
                                                  .withOpacity(0.2))),
                                      title: Text(
                                        "Logout",
                                        style: textStyle.copyWith(
                                            color: Colors.white),
                                      ),
                                      content: Text(
                                        "Are you sure you want to logout?",
                                        style: textStyle.copyWith(
                                            fontWeight: FontWeight.normal,
                                            color:
                                                Colors.white.withOpacity(0.8)),
                                      ),
                                      actions: [
                                        TextButton(
                                          onPressed: () => Get.back(),
                                          child: Text(
                                            "Cancel",
                                            style: textStyle.copyWith(
                                                color: Colors.white),
                                          ),
                                        ),
                                        GradientButton(
                                          onPressed: () {
                                            signOut();
                                          },
                                          widget: Text(
                                            "Logout",
                                            style: textStyle.copyWith(
                                                color: Theme.of(context)
                                                    .colorScheme
                                                    .onPrimary),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(16.0),
                                child: BackdropFilter(
                                  filter:
                                      ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(16.0),
                                      border: Border.all(
                                        color: Colors.white.withOpacity(0.2),
                                      ),
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 24, vertical: 16),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            FluentIcons.arrow_exit_20_filled,
                                            color: Theme.of(context)
                                                .colorScheme
                                                .error,
                                            size: 20,
                                          ),
                                          const SizedBox(width: 16),
                                          Text(
                                            'Logout',
                                            style: textStyle.copyWith(
                                              fontSize: 16,
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .error,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 2),

                            // Footer with App Info
                            Center(
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Image.asset(
                                    'assets/app_dark.png',
                                    height: 100,
                                    width: 100,
                                  ),
                                  Text(
                                    '. Version ${_packageInfo.version}',
                                    style: textStyle.copyWith(
                                      fontSize: 16,
                                      color:
                                          const Color.fromARGB(255, 90, 90, 90),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ]),
                    ),
                  );
                }),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBookingCard({
    required BuildContext context,
    required String title,
    required String imageAsset,
    required VoidCallback onTap,
    required Color primaryColor,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16.0),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.1),
              borderRadius: BorderRadius.circular(16.0),
              border: Border.all(color: Colors.white.withOpacity(0.2)),
            ),
            height: 120,
            child: Stack(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontWeight: FontWeight.w600,
                        ).copyWith(
                          fontSize: 16,
                          color: Colors.white,
                        ),
                      ),
                      Align(
                        alignment: Alignment.bottomRight,
                        child: SizedBox(
                          width: 40,
                          height: 40,
                          child: Image.asset(
                            imageAsset,
                            errorBuilder: (context, error, stackTrace) => Icon(
                              Icons.error,
                              color: primaryColor,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  top: 12,
                  right: 12,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: primaryColor.withOpacity(0.2),
                      shape: BoxShape.rectangle,
                      border: Border.all(color: primaryColor, width: 1),
                      borderRadius: BorderRadius.circular(8.0),
                    ),
                    child: const Icon(
                      Icons.arrow_forward,
                      size: 16,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSupercoinCard({
    required BuildContext context,
    required VoidCallback onTap,
    required Color primaryColor,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 164,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment(1.12, -0.14),
            end: Alignment(0.05, 0.63),
            colors: [
              Color(0xFFE3B322),
              Color(0xFFFFECB3),
              Color(0xFFE1C779),
            ],
          ),
          borderRadius: BorderRadius.circular(24),
          boxShadow: const [
            BoxShadow(
              color: Color(0x3F000000),
              blurRadius: 4,
              offset: Offset(0, 4),
              spreadRadius: 0,
            )
          ],
        ),
        child: Stack(
          children: [
            Positioned(
              right: -20,
              bottom: 20,
              child: Opacity(
                opacity: 0.5,
                child: SizedBox(
                  width: 120,
                  height: 120,
                  child: Image.asset('assets/coin.png'),
                ),
              ),
            ),
            const Positioned(
              left: 18,
              top: 22,
              child: Text(
                'Super\nCoins',
                style: TextStyle(
                    color: Colors.black,
                    fontSize: 22,
                    fontFamily: 'Poppins',
                    fontWeight: FontWeight.w600,
                    shadows: [
                      Shadow(
                          blurRadius: 10,
                          color: Color.fromARGB(96, 255, 255, 255))
                    ]),
              ),
            ),
            Positioned(
              left: 20,
              bottom: 18,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                decoration: ShapeDecoration(
                  color: primaryColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(32),
                  ),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Buy Now',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontFamily: 'Poppins',
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(width: 8),
                    Icon(
                      FluentIcons.arrow_right_20_filled,
                      size: 16,
                      color: Colors.white,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVoucherCard({
    required BuildContext context,
    required VoidCallback onTap,
    required Color primaryColor,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 164,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment(1.00, 0.08),
            end: Alignment(0.00, 0.92),
            colors: [
              Color(0xFFBE60A0),
              Color(0xFF621E5F),
              Color(0xFF9D438E),
            ],
          ),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Stack(
          children: [
            const Positioned(
              right: -10,
              bottom: 30,
              child: Opacity(
                opacity: 0.3,
                child: Icon(
                  FluentIcons.gift_card_20_filled,
                  size: 100,
                  color: Colors.white,
                ),
              ),
            ),
            const Positioned(
              left: 16,
              top: 21,
              child: SizedBox(
                width: 130,
                child: Text(
                  'Claimed\nVouchers',
                  style: TextStyle(
                      color: Color(0xFFFDFDFD),
                      fontSize: 22,
                      fontFamily: 'Poppins',
                      fontWeight: FontWeight.w600,
                      shadows: [Shadow(blurRadius: 10, color: Colors.black38)]),
                ),
              ),
            ),
            Positioned(
              left: 20,
              bottom: 18,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                decoration: ShapeDecoration(
                  color: const Color(0xFFFDFDFD),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(32),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Vouchers',
                      style: TextStyle(
                        color: primaryColor,
                        fontSize: 14,
                        fontFamily: 'Poppins',
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      FluentIcons.arrow_right_20_filled,
                      size: 16,
                      color: primaryColor,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildListTile({
    required BuildContext context,
    required String title,
    required VoidCallback onTap,
    required Color primaryColor,
    Widget? trailing,
    IconData? leadingIcon,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12.0),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12.0),
                border: Border.all(color: Colors.white.withOpacity(0.2))),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Row(
                children: [
                  if (leadingIcon != null)
                    Icon(
                      leadingIcon,
                      color: Colors.white.withOpacity(0.8),
                      size: 22,
                    ),
                  if (leadingIcon != null) const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontWeight: FontWeight.w600,
                      ).copyWith(
                        fontSize: 16,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  trailing ??
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: ShapeDecoration(
                          color: primaryColor,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Icon(
                          FluentIcons.chevron_right_20_filled,
                          size: 16,
                          color: Colors.white,
                        ),
                      ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
