import 'package:turf/components/loading_progress_indicator.dart';
import 'package:turf/components/network_check/network_status_helper.dart';
import 'package:turf/components/network_check/network_widget.dart';
import 'package:turf/screens/admin/10Help_Suppout/raise_ticket_screen.dart';
import 'package:turf/screens/admin/templates/user_template.dart';
import 'package:turf/screens/auth/signin_screen.dart';
import 'package:turf/screens/user/profile/Edit_account_screen.dart';
import 'package:turf/screens/user/profile/about_us_screen.dart';
import 'package:turf/screens/user/profile/faq_screen.dart';
import 'package:turf/screens/user/user_booking_details.dart';
import 'package:turf/theme/app_color.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:turf/theme/gradiant_elevated_button.dart';
import 'package:turf/theme/theme_provider.dart';
import 'package:turf/widgets/back_button.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:get/get.dart';
import 'package:package_info_plus/package_info_plus.dart';

class OwnerProfileScreen extends StatefulWidget {
  const OwnerProfileScreen({super.key});

  @override
  State<OwnerProfileScreen> createState() => _OwnerProfileScreenState();
}

class _OwnerProfileScreenState extends State<OwnerProfileScreen> {
  Map<String, dynamic>? userData;
  Map<String, dynamic>? appInfo;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final currentUser = FirebaseAuth.instance.currentUser!;
  String? userId;
  final bool _showOptions = false;
  final String docId = "XECpUeXcHe9lg5bkipFK";
  Map<String, dynamic>? _beneficiaryData;
  List<DocumentSnapshot> Turfs = [];
  List<bool> isTurfSelected = [];

  // Account details data

  @override
  void initState() {
    super.initState();
    _initPackageInfo();
    _fetchUser();
    fetchUserData();
    addTurfs();
    fetchAppInfo();
    _fetchBeneficiaryData();
  }

  Future<void> _fetchBeneficiaryData() async {
    final user = _auth.currentUser;
    if (user == null || user.email == null) {
      // ✅ FIX: Initialize with empty map immediately
      setState(() {
        _beneficiaryData = {};
      });
      return;
    }

    try {
      final doc = await _firestore
          .collection('Users')
          .where('uid', isEqualTo: user.uid)
          .limit(1)
          .get();

      setState(() {
        _beneficiaryData = doc.docs.isNotEmpty
            ? doc.docs.first.data()
            : {}; // ✅ Fallback to empty map
      });
    } catch (e) {
      debugPrint("Error fetching beneficiary data: $e");
      setState(() {
        _beneficiaryData = {}; // ✅ Fallback to empty map on error
      });
    }
  }

  void addTurfs() async {
    try {
      final snapshot = await _firestore
          .collection('Turfs')
          .where('owner_ids', arrayContains: currentUser.email)
          .get();

      if (snapshot.docs.isNotEmpty) {
        setState(() {
          Turfs = snapshot.docs; // Store all matching turfs
          isTurfSelected = List<bool>.filled(snapshot.docs.length, false);
        });
        debugPrint("Turfs fetched successfully: $Turfs");
      }
    } catch (e) {
      debugPrint("Error fetching turfs: $e");
    }
  }

  void fetchUserData() async {
    User? user = _auth.currentUser;
    if (user != null) {
      var querySnapshot = await _firestore
          .collection('Users')
          .where('email', isEqualTo: user.email)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        setState(() {
          userId = querySnapshot.docs.first.id;
          userData = querySnapshot.docs.first.data();
        });
      }
    }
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
    setState(() {
      _packageInfo = info;
    });
  }

  UUser? currentMe;
  Future<void> _fetchUser() async {
    final userRef = await FirebaseFirestore.instance
        .collection('Users')
        .where('email', isEqualTo: currentUser.email)
        .limit(1)
        .get();
    if (userRef.docs.isNotEmpty) {
      setState(() {
        currentMe =
            userRef.docs.map((value) => UUser.fromFirestore(value)).toList()[0];
      });
    }
  }

  void fetchAppInfo() async {
    final doc =
        await FirebaseFirestore.instance.collection('Company').doc(docId).get();

    if (doc.exists) {
      setState(() {
        appInfo = doc.data();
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
    final totalHeight = MediaQuery.of(context).size.height;
    Future signOut() async {
      await FirebaseAuth.instance.signOut();
      Get.back();
      debugPrint('---------Signout Successfully----------');
      Get.offAll(() => const SigninScreen());
    }

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.tertiary3,
        leading: const BackButtonWidget(
          color: Colors.white,
        ),
        elevation: 0,
        title: Text(
          'Profile',
          style: CustomTextStyle.titleMedium(context).copyWith(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: userData == null
          ? const Center(child: LoadingProgressIndicator())
          : SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    CircleAvatar(
                                      radius: 35,
                                      backgroundColor: Theme.of(context)
                                          .colorScheme
                                          .surfaceContainer,
                                      child: userData?['profile_pic_Url'] !=
                                                  null &&
                                              userData!['profile_pic_Url']
                                                  .toString()
                                                  .isNotEmpty
                                          ? ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(28),
                                              child: Image.network(
                                                userData!['profile_pic_Url'],
                                                fit: BoxFit.cover,
                                                width: 60,
                                                height: 60,
                                                errorBuilder: (context, error,
                                                    stackTrace) {
                                                  return Text(
                                                    (userData?['email'] ??
                                                            'U')[0]
                                                        .toUpperCase(),
                                                    style: CustomTextStyle
                                                            .bodyMedium(context)
                                                        .copyWith(
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      color: Theme.of(context)
                                                          .colorScheme
                                                          .onSurface,
                                                    ),
                                                  );
                                                },
                                              ),
                                            )
                                          : Text(
                                              (userData?['email'] ?? 'U')[0]
                                                  .toUpperCase(),
                                              style: CustomTextStyle.bodyMedium(
                                                      context)
                                                  .copyWith(
                                                fontWeight: FontWeight.bold,
                                                color: Theme.of(context)
                                                    .colorScheme
                                                    .surface,
                                              ),
                                            ),
                                    ),
                                    const SizedBox(width: 13),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          userData?['name'] ??
                                              'No name', // ✅ FIXED
                                          style: CustomTextStyle.bodyMedium(
                                                  context)
                                              .copyWith(
                                            fontWeight: FontWeight.bold,
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onSurface,
                                          ),
                                        ),
                                        Text(
                                          userData?['contact_number'] ??
                                              'No contact', // ✅ FIXED
                                          style: CustomTextStyle.bodyMedium(
                                                  context)
                                              .copyWith(
                                            fontWeight: FontWeight.bold,
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onSurface,
                                          ),
                                        ),
                                      ],
                                    ),
                                    IconButton(
                                      onPressed: () {
                                        Get.to((const UserEditAccountScreen()));
                                      },
                                      icon: Icon(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface,
                                        FluentIcons.edit_20_filled,
                                        size: 20,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 20),
                            Text(
                              'Your Turfs',
                              style:
                                  CustomTextStyle.labelLarge(context).copyWith(
                                fontWeight: FontWeight.bold,
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                            const SizedBox(height: 10),

                            Card(
                              color: Theme.of(context)
                                  .colorScheme
                                  .surfaceContainer,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                                side: BorderSide(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .surfaceContainerHighest,
                                  width: 1.0,
                                ),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(16.0),
                                child: Column(
                                  children: [
                                    if (Turfs.isEmpty)
                                      Text(
                                        "No Turfs Found",
                                        style:
                                            CustomTextStyle.labelLarge(context)
                                                .copyWith(
                                          fontWeight: FontWeight.bold,
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onSurface,
                                        ),
                                      )
                                    else
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          // Header
                                          Padding(
                                            padding: const EdgeInsets.symmetric(
                                                vertical: 8.0),
                                            child: Text(
                                              'Select Turfs to Sync',
                                              style:
                                                  CustomTextStyle.titleMedium(
                                                          context)
                                                      .copyWith(
                                                fontWeight: FontWeight.w600,
                                                color: Theme.of(context)
                                                    .colorScheme
                                                    .onSurface
                                                    .withOpacity(0.8),
                                              ),
                                            ),
                                          ),

                                          // Turf List with Cards
                                          ...Turfs.asMap().entries.map((entry) {
                                            final index = entry.key;
                                            final turf = entry.value;
                                            final isSelected =
                                                isTurfSelected[index];

                                            return Card(
                                              margin: const EdgeInsets.only(
                                                  bottom: 8),
                                              elevation: 0,
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                                side: BorderSide(
                                                  color: isSelected
                                                      ? Theme.of(context)
                                                          .colorScheme
                                                          .primary
                                                          .withOpacity(0.2)
                                                      : Theme.of(context)
                                                          .dividerColor,
                                                  width: 1,
                                                ),
                                              ),
                                              color: isSelected
                                                  ? Theme.of(context)
                                                      .colorScheme
                                                      .primary
                                                      .withOpacity(0.05)
                                                  : Theme.of(context)
                                                      .cardTheme
                                                      .color,
                                              child: InkWell(
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                                onTap: () {
                                                  setState(() {
                                                    isTurfSelected[index] =
                                                        !isSelected;
                                                  });
                                                },
                                                child: Padding(
                                                  padding:
                                                      const EdgeInsets.all(12),
                                                  child: Row(
                                                    children: [
                                                      // Modern Checkbox
                                                      Container(
                                                        width: 24,
                                                        height: 24,
                                                        decoration:
                                                            BoxDecoration(
                                                          borderRadius:
                                                              BorderRadius
                                                                  .circular(6),
                                                          border: Border.all(
                                                            color: isSelected
                                                                ? Theme.of(
                                                                        context)
                                                                    .colorScheme
                                                                    .primary
                                                                : Theme.of(
                                                                        context)
                                                                    .dividerColor,
                                                            width: 2,
                                                          ),
                                                          color: isSelected
                                                              ? Theme.of(
                                                                      context)
                                                                  .colorScheme
                                                                  .primary
                                                              : Colors
                                                                  .transparent,
                                                        ),
                                                        child: isSelected
                                                            ? Icon(
                                                                Icons.check,
                                                                size: 16,
                                                                color: Theme.of(
                                                                        context)
                                                                    .colorScheme
                                                                    .onPrimary,
                                                              )
                                                            : null,
                                                      ),
                                                      const SizedBox(width: 16),
                                                      // Turf Info
                                                      Expanded(
                                                        child: Column(
                                                          crossAxisAlignment:
                                                              CrossAxisAlignment
                                                                  .start,
                                                          children: [
                                                            Text(
                                                              turf['name'] ??
                                                                  "Unnamed Turf",
                                                              style: CustomTextStyle
                                                                      .bodyLarge(
                                                                          context)
                                                                  .copyWith(
                                                                color: Theme.of(
                                                                        context)
                                                                    .colorScheme
                                                                    .onSurface,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w500,
                                                              ),
                                                            ),
                                                            if (turf[
                                                                    'location'] !=
                                                                null)
                                                              Padding(
                                                                padding:
                                                                    const EdgeInsets
                                                                        .only(
                                                                        top: 4),
                                                                child: Text(
                                                                  turf[
                                                                      'location'],
                                                                  style: CustomTextStyle
                                                                          .bodySmall(
                                                                              context)
                                                                      .copyWith(
                                                                    color: Theme.of(
                                                                            context)
                                                                        .colorScheme
                                                                        .onSurface
                                                                        .withOpacity(
                                                                            0.6),
                                                                  ),
                                                                ),
                                                              ),
                                                          ],
                                                        ),
                                                      ),
                                                      // Sync Status Indicator
                                                      if (turf.data() != null &&
                                                          (turf.data() as Map<
                                                                  String,
                                                                  dynamic>)
                                                              .containsKey(
                                                                  'lastSynced'))
                                                        Icon(
                                                          Icons.check_circle,
                                                          size: 20,
                                                          color:
                                                              Theme.of(context)
                                                                  .colorScheme
                                                                  .primary,
                                                        ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            );
                                          }),

                                          const SizedBox(height: 16),

                                          // Modern Sync Button
                                          SizedBox(
                                            width: double.infinity,
                                            child: FilledButton(
                                              onPressed: () {
                                                if (isTurfSelected
                                                    .contains(true)) {
                                                  _updateBeneficiaryDataInTurfs();

                                                  ScaffoldMessenger.of(context)
                                                      .showSnackBar(
                                                    SnackBar(
                                                      behavior: SnackBarBehavior
                                                          .floating,
                                                      shape:
                                                          RoundedRectangleBorder(
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(8),
                                                      ),
                                                      content: const Text(
                                                          'Syncing selected turfs...'),
                                                    ),
                                                  );

                                                  setState(() {
                                                    isTurfSelected =
                                                        List<bool>.filled(
                                                            Turfs.length,
                                                            false);
                                                  });
                                                } else {
                                                  ScaffoldMessenger.of(context)
                                                      .showSnackBar(
                                                    SnackBar(
                                                      behavior: SnackBarBehavior
                                                          .floating,
                                                      shape:
                                                          RoundedRectangleBorder(
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(8),
                                                      ),
                                                      content: const Text(
                                                          'No turfs selected for syncing.'),
                                                    ),
                                                  );
                                                }
                                              },
                                              style: FilledButton.styleFrom(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        vertical: 16),
                                                backgroundColor:
                                                    AppColors.tertiary3,
                                                shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                ),
                                              ),
                                              child: Row(
                                                mainAxisAlignment:
                                                    MainAxisAlignment.center,
                                                children: [
                                                  const Icon(Icons.sync,
                                                      size: 20,
                                                      color: Colors.white),
                                                  const SizedBox(width: 8),
                                                  Text(
                                                    "Sync Bank Accounts",
                                                    style: CustomTextStyle
                                                            .labelLarge(context)
                                                        .copyWith(
                                                            fontWeight:
                                                                FontWeight.w600,
                                                            color:
                                                                Colors.white),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                  ],
                                ),
                              ),
                            ),
                            // Account Details Section
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  "Account Details",
                                  style: CustomTextStyle.labelLarge(context)
                                      .copyWith(
                                    fontWeight: FontWeight.bold,
                                    color:
                                        Theme.of(context).colorScheme.onSurface,
                                  ),
                                ),
                                IconButton(
                                  onPressed: () {
                                    _showUpdateAccountDetailsDialog(context);
                                  },
                                  icon: Icon(
                                    FluentIcons.edit_20_filled,
                                    size: 20,
                                    color:
                                        Theme.of(context).colorScheme.onSurface,
                                  ),
                                ),
                              ],
                            ),
                            Card(
                              color: Theme.of(context)
                                  .colorScheme
                                  .surfaceContainer,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                                side: BorderSide(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .surfaceContainerHighest,
                                  width: 1.0,
                                ),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(16.0),
                                child: _beneficiaryData == null
                                    ? const Center(
                                        child: CircularProgressIndicator())
                                    : Column(
                                        children: [
                                          _buildAccountDetailRow(
                                            "Account Name",
                                            _beneficiaryData?["account_name"] ??
                                                "Not set",
                                          ),
                                          const SizedBox(height: 8),
                                          _buildAccountDetailRow(
                                            "Account Number",
                                            _beneficiaryData?[
                                                    "account_number"] ??
                                                "Not set",
                                          ),
                                          const SizedBox(height: 8),
                                          _buildAccountDetailRow(
                                            "IFSC Code",
                                            _beneficiaryData?["ifsc"] ??
                                                "Not set",
                                          ),
                                          const SizedBox(height: 8),
                                          _buildAccountDetailRow(
                                            "Bank Email",
                                            _beneficiaryData?["acc_email"] ??
                                                "Not set",
                                          ),
                                          const SizedBox(height: 8),
                                          _buildAccountDetailRow(
                                            "Bank Phone",
                                            _beneficiaryData?["acc_phone"] ??
                                                "Not set",
                                          ),
                                          const SizedBox(height: 8),
                                          _buildAccountDetailRow(
                                            "Beneficiary ID",
                                            _beneficiaryData?["bene_id"] ??
                                                "Not set",
                                          ),
                                          const SizedBox(height: 8),
                                          _buildAccountDetailRow(
                                            "Address",
                                            _beneficiaryData?["address"] ??
                                                "Not set",
                                          ),
                                          const SizedBox(height: 8),
                                          _buildAccountDetailRow(
                                            "City",
                                            _beneficiaryData?["city"] ??
                                                "Not set",
                                          ),
                                        ],
                                      ),
                              ),
                            ),
                            const SizedBox(height: 20),

                            Text(
                              "Your Bookings",
                              style:
                                  CustomTextStyle.labelLarge(context).copyWith(
                                fontWeight: FontWeight.bold,
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                            const SizedBox(height: 10),
                            SizedBox(
                              width: MediaQuery.of(context).size.width * 0.38,
                              child: _buildCard(
                                iconSize: 30,
                                context: context,
                                icon: FluentIcons.calendar_checkmark_20_filled,
                                text: 'Total\nBookings',
                                onTap: () {
                                  Get.to(() => const UserBookingDetailsScreen(
                                        iscalledProfile: true,
                                      ));
                                },
                              ),
                            ),

                            const SizedBox(height: 10),
                            Text(
                              "Support",
                              style:
                                  CustomTextStyle.labelLarge(context).copyWith(
                                fontWeight: FontWeight.bold,
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                            const SizedBox(height: 13),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                SizedBox(
                                  width:
                                      MediaQuery.of(context).size.width * 0.45,
                                  child: _buildCard(
                                    iconSize: 28,
                                    context: context,
                                    icon: FluentIcons.ticket_diagonal_20_filled,
                                    text: 'Raise a \nTicket',
                                    onTap: () {
                                      Get.to((const RaiseTicketScreen()));
                                    },
                                  ),
                                ),
                                SizedBox(
                                  width:
                                      MediaQuery.of(context).size.width * 0.45,
                                  child: _buildCard(
                                    context: context,
                                    iconSize: 26,
                                    icon: FluentIcons.question_circle_20_filled,
                                    text: 'FAQ',
                                    onTap: () {
                                      Get.to((const FaqScreen()));
                                    },
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              "More",
                              style:
                                  CustomTextStyle.labelLarge(context).copyWith(
                                fontWeight: FontWeight.bold,
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                            const SizedBox(height: 10),
                            ListTile(
                              tileColor: Theme.of(context)
                                  .colorScheme
                                  .surfaceContainer,
                              onTap: () {
                                Get.to((const AboutUsScreen()));
                              },
                              title: Text(
                                "About Us",
                                style: CustomTextStyle.labelMedium(context)
                                    .copyWith(
                                  fontWeight: FontWeight.bold,
                                  color:
                                      Theme.of(context).colorScheme.onSurface,
                                ),
                              ),
                              trailing: Icon(
                                FluentIcons.chevron_right_24_filled,
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                                side: BorderSide(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .surfaceContainerHighest,
                                  width: 1.0,
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            ListTile(
                              tileColor: Theme.of(context)
                                  .colorScheme
                                  .surfaceContainer,
                              onTap: () {},
                              title: Text(
                                "Theme",
                                style: CustomTextStyle.labelMedium(context)
                                    .copyWith(
                                  fontWeight: FontWeight.bold,
                                  color:
                                      Theme.of(context).colorScheme.onSurface,
                                ),
                              ),
                              trailing: SizedBox(
                                  width:
                                      MediaQuery.of(context).size.width * 0.08,
                                  child: const ThemeSwitch()),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                                side: BorderSide(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .surfaceContainerHighest,
                                  width: 1.0,
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            const SizedBox(height: 25),
                            ListTile(
                              tileColor: Theme.of(context)
                                  .colorScheme
                                  .surfaceContainer,
                              onTap: () {
                                showDialog(
                                  context: context,
                                  builder: (context) => AlertDialog(
                                    backgroundColor: Theme.of(context)
                                        .colorScheme
                                        .surfaceContainer,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    title: Text(
                                      "Logout",
                                      style:
                                          CustomTextStyle.titleMedium(context)
                                              .copyWith(
                                                  fontWeight: FontWeight.bold,
                                                  color: Theme.of(context)
                                                      .colorScheme
                                                      .onSurface),
                                    ),
                                    content: Text(
                                      "Are you sure?",
                                      style:
                                          CustomTextStyle.labelMedium(context)
                                              .copyWith(
                                                  fontWeight: FontWeight.bold,
                                                  color: Theme.of(context)
                                                      .colorScheme
                                                      .onSurface),
                                    ),
                                    actions: [
                                      TextButton(
                                        style: ButtonStyle(
                                          shape: WidgetStateProperty.all(
                                            RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(16),
                                            ),
                                          ),
                                        ),
                                        onPressed: () => Get.back(),
                                        child: Text(
                                          "No",
                                          style: CustomTextStyle.labelMedium(
                                                  context)
                                              .copyWith(
                                                  fontWeight: FontWeight.bold,
                                                  color: Theme.of(context)
                                                      .colorScheme
                                                      .onSurface),
                                        ),
                                      ),
                                      GradientButton(
                                        onPressed: () {
                                          signOut();
                                        },
                                        widget: Text(
                                          "Yes",
                                          style: CustomTextStyle.labelMedium(
                                                  context)
                                              .copyWith(
                                                  fontWeight: FontWeight.bold,
                                                  color: Theme.of(context)
                                                      .colorScheme
                                                      .onTertiary),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                              leading: Icon(
                                FluentIcons.arrow_exit_20_filled,
                                color: Theme.of(context).colorScheme.error,
                              ),
                              title: Text(
                                "Logout",
                                style: CustomTextStyle.bodyMedium(context)
                                    .copyWith(
                                  fontWeight: FontWeight.bold,
                                  color:
                                      Theme.of(context).colorScheme.onSurface,
                                ),
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                                side: BorderSide(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .surfaceContainerHighest,
                                  width: 1.0,
                                ),
                              ),
                            ),
                            const SizedBox(height: 15),
                            appInfo == null
                                ? const LoadingProgressIndicator()
                                : Container(
                                    height: MediaQuery.of(context).size.height *
                                        0.08,
                                    width: MediaQuery.of(context).size.width *
                                        0.23,
                                    decoration: BoxDecoration(
                                      color:
                                          Theme.of(context).colorScheme.surface,
                                      image: appInfo!['company_logo'] != null &&
                                              appInfo!['company_logo']
                                                  .toString()
                                                  .isNotEmpty
                                          ? DecorationImage(
                                              image: NetworkImage(
                                                  appInfo!['company_logo']),
                                              fit: BoxFit.cover,
                                            )
                                          : null,
                                    ),
                                    child: appInfo!['company_logo'] == null ||
                                            appInfo!['company_logo']
                                                .toString()
                                                .isEmpty
                                        ? const Icon(Icons.business, size: 30)
                                        : null,
                                  ),
                            const SizedBox(height: 8),
                            Text(" Version ${_packageInfo.version}",
                                style: CustomTextStyle.labelMedium(context)
                                    .copyWith(
                                  fontWeight: FontWeight.bold,
                                  color:
                                      Theme.of(context).colorScheme.onSurface,
                                )),
                          ]),
                    ]),
              ),
            ),
    );
  }

  Widget _buildAccountDetailRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 120,
          child: Text(
            label,
            style: CustomTextStyle.labelMedium(Get.context!).copyWith(
              fontWeight: FontWeight.bold,
              color:
                  Theme.of(Get.context!).colorScheme.onSurface.withOpacity(0.7),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            value,
            style: CustomTextStyle.bodyMedium(Get.context!).copyWith(
              color: Theme.of(Get.context!).colorScheme.onSurface,
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _updateBeneficiaryDataInTurfs() async {
    try {
      // Get indices of selected turfs
      final selectedIndices = isTurfSelected
          .asMap()
          .entries
          .where((entry) => entry.value)
          .map((entry) => entry.key)
          .toList();

      if (selectedIndices.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No turfs selected!')),
        );
        return;
      }

      // Update each selected turf in Firebase
      for (final index in selectedIndices) {
        final turf = Turfs[index];
        final turfId = turf['turf_docId']; // Ensure each turf has a unique ID

        await FirebaseFirestore.instance
            .collection('Turfs')
            .doc(turfId)
            .update({
          'account_name': _beneficiaryData?['account_name'] ?? '',
          'account_number': _beneficiaryData?['account_number'] ?? '',
          'acc_email': _beneficiaryData?['acc_email'] ?? '',
          'ifsc': _beneficiaryData?['ifsc'] ?? '',
          'acc_phone': _beneficiaryData?['acc_phone'] ?? '',
          'bene_id': _beneficiaryData?['bene_id'] ?? '',
          'address': _beneficiaryData?['address'] ?? '',
          'city': _beneficiaryData?['city'] ?? '',
          'lastSynced': FieldValue.serverTimestamp(),
        });
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${selectedIndices.length} turfs synced!')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error syncing: $e')),
      );
    }
  }

  Future<void> _updateBeneficiaryDataInFirebase() async {
    final user = _auth.currentUser;
    if (user == null) return;

    try {
      // Find the user document
      final query = await _firestore
          .collection('Users')
          .where('uid', isEqualTo: user.uid)
          .limit(1)
          .get();

      if (query.docs.isNotEmpty) {
        // Update each field individually in the document
        await _firestore.collection('Users').doc(query.docs.first.id).update({
          'account_name': _beneficiaryData?['account_name'] ?? '',
          'account_number': _beneficiaryData?['account_number'] ?? '',
          'acc_email': _beneficiaryData?['acc_email'] ?? '',
          'ifsc': _beneficiaryData?['ifsc'] ?? '',
          'acc_phone': _beneficiaryData?['acc_phone'] ?? '',
          'bene_id': _beneficiaryData?['bene_id'] ?? '',
          'address': _beneficiaryData?['address'] ?? '',
          'city': _beneficiaryData?['city'] ?? '',
        });
      }
    } catch (e) {
      debugPrint("Error updating beneficiary data: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to update account details: $e')),
      );
    }
  }

  void _showUpdateAccountDetailsDialog(BuildContext context) {
    // ✅ FIX: Use null-safe operators for all controllers
    final TextEditingController accountNameController = TextEditingController(
      text: _beneficiaryData?["account_name"] ?? "", // Changed from ! to ?
    );
    final TextEditingController accountNumberController = TextEditingController(
      text: _beneficiaryData?["account_number"] ?? "", // Changed from ! to ?
    );
    final TextEditingController emailController = TextEditingController(
      text: _beneficiaryData?["acc_email"] ?? "", // Changed from ! to ?
    );
    final TextEditingController phoneController = TextEditingController(
      text: _beneficiaryData?["acc_phone"] ?? "", // Changed from ! to ?
    );
    final TextEditingController beneIdController = TextEditingController(
      text: _beneficiaryData?["bene_id"] ?? "", // Changed from ! to ?
    );
    final TextEditingController addressController = TextEditingController(
      text: _beneficiaryData?["address"] ?? "", // Changed from ! to ?
    );
    final TextEditingController cityController = TextEditingController(
      text: _beneficiaryData?["city"] ?? "", // Changed from ! to ?
    );
    final TextEditingController ifscController = TextEditingController(
      text: _beneficiaryData?["ifsc"] ?? "", // Changed from ! to ?
    );

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: Text(
          "Update Account Details",
          style: CustomTextStyle.titleMedium(context).copyWith(
            fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildTextField(
                  controller: accountNameController, label: "Account Name"),
              const SizedBox(height: 10),
              _buildTextField(
                  controller: accountNumberController, label: "Account Number"),
              const SizedBox(height: 10),
              _buildTextField(controller: ifscController, label: "IFSC Code"),
              const SizedBox(height: 10),
              _buildTextField(controller: emailController, label: "Email"),
              const SizedBox(height: 10),
              _buildTextField(controller: phoneController, label: "Phone"),
              const SizedBox(height: 10),
              _buildTextField(
                  controller: beneIdController, label: "Beneficiary ID"),
              const SizedBox(height: 10),
              // Address field with location button
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildTextField(
                      controller: addressController, label: "Address"),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        try {
                          // Check permission
                          LocationPermission permission =
                              await Geolocator.checkPermission();
                          if (permission == LocationPermission.denied) {
                            permission = await Geolocator.requestPermission();
                            if (permission == LocationPermission.denied) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content:
                                        Text('Location permission denied')),
                              );
                              return;
                            }
                          }

                          if (permission == LocationPermission.deniedForever) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                    'Please enable location permission from settings'),
                              ),
                            );
                            return;
                          }

                          // Show loading
                          showDialog(
                            context: context,
                            barrierDismissible: false,
                            builder: (context) => const Center(
                              child: CircularProgressIndicator(),
                            ),
                          );

                          // Get current position
                          Position position =
                              await Geolocator.getCurrentPosition(
                            desiredAccuracy: LocationAccuracy.high,
                          );

                          // Reverse geocode to get address
                          List<Placemark> placemarks =
                              await placemarkFromCoordinates(
                            position.latitude,
                            position.longitude,
                          );

                          if (placemarks.isNotEmpty) {
                            Placemark place = placemarks[0];
                            String address = [
                              place.street,
                              place.subLocality,
                              place.locality,
                              place.administrativeArea,
                              place.postalCode,
                              place.country,
                            ]
                                .where((e) => e != null && e.isNotEmpty)
                                .join(', ');

                            addressController.text = address;
                            if (place.locality != null &&
                                place.locality!.isNotEmpty) {
                              cityController.text = place.locality!;
                            }

                            Navigator.pop(context); // Close loading
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Location updated successfully!'),
                                backgroundColor: Colors.green,
                              ),
                            );
                          } else {
                            Navigator.pop(context); // Close loading
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text('Could not get address')),
                            );
                          }
                        } catch (e) {
                          Navigator.pop(context); // Close loading
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Error: ${e.toString()}')),
                          );
                        }
                      },
                      icon: const Icon(Icons.my_location, size: 18),
                      label: const Text('Use Current Location'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        side: BorderSide(
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              _buildTextField(controller: cityController, label: "City"),
              const SizedBox(height: 10),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: Text(
              "Cancel",
              style: CustomTextStyle.labelMedium(context).copyWith(
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.primary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () async {
              // Update the local state
              setState(() {
                _beneficiaryData = {
                  'account_name': accountNameController.text,
                  'account_number': accountNumberController.text,
                  'ifsc': ifscController.text,
                  'acc_email': emailController.text,
                  'acc_phone': phoneController.text,
                  'bene_id': beneIdController.text,
                  'address': addressController.text,
                  'city': cityController.text,
                };
              });

              try {
                await _updateBeneficiaryDataInFirebase();

                Navigator.of(context).pop();

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text('Account details updated successfully')),
                );
              } catch (e) {
                Navigator.of(context).pop();

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Failed to update: $e')),
                );
              }
            },
            child: Text(
              "Update",
              style: CustomTextStyle.labelMedium(context).copyWith(
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.onPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
  }) {
    return TextField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: CustomTextStyle.labelMedium(Get.context!).copyWith(
          color: Theme.of(Get.context!).colorScheme.onSurface.withOpacity(0.7),
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(
            color: Theme.of(Get.context!).colorScheme.surfaceContainerHighest,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(
            color: Theme.of(Get.context!).colorScheme.surfaceContainerHighest,
          ),
        ),
      ),
      style: CustomTextStyle.bodyMedium(Get.context!).copyWith(
        color: Theme.of(Get.context!).colorScheme.onSurface,
      ),
    );
  }
}

Widget _buildCard({
  required BuildContext context,
  required IconData icon,
  required double iconSize,
  required String text,
  required VoidCallback onTap,
}) {
  return GestureDetector(
    onTap: onTap,
    child: SizedBox(
      height: MediaQuery.of(context).size.height * 0.11,
      child: Card(
        color: Theme.of(context).colorScheme.surfaceContainer,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            width: 1.0,
          ),
        ),
        elevation: 0,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            Text(
              text,
              style: CustomTextStyle.labelMedium(context).copyWith(
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            const SizedBox(width: 2),
            Icon(
              icon,
              size: iconSize,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ],
        ),
      ),
    ),
  );
}
