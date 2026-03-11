import 'package:turf/components/loading_progress_indicator.dart';
import 'package:turf/components/network_check/network_status_helper.dart';
import 'package:turf/components/network_check/network_widget.dart';
import 'package:turf/screens/admin/templates/turf_template.dart';
import 'package:turf/screens/owner/bottom_nav_bar.dart';
import 'package:turf/screens/owner/owner_profile.dart';
import 'package:turf/screens/owner/owner_service.dart';
import 'package:turf/screens/owner/owner_subscription_screen.dart';
import 'package:turf/theme/app_color.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.userId});

  final String userId;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  OwnerService ownerService = OwnerService();
  final currentUser = FirebaseAuth.instance.currentUser!;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  Map<String, dynamic>? userData;

  @override
  void initState() {
    super.initState();
    _fetchUserData();
  }

  Future<void> _fetchUserData() async {
    var querySnapshot = await _firestore
        .collection('Users')
        .where('email', isEqualTo: currentUser.email)
        .get();

    if (querySnapshot.docs.isNotEmpty) {
      setState(() {
        userData = querySnapshot.docs.first.data();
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
    return Scaffold(
      // backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        backgroundColor: AppColors.tertiary3,
        // leading: const BackButtonWidget(
        //   color: Colors.white,
        // ),
        title: Text(
          'My Turfs',
          style: CustomTextStyle.titleMedium(context).copyWith(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12.0),
            child: GestureDetector(
              onTap: () {
                debugPrint("🔍 Navigating to profile screen");
                try {
                  // Use Get.to instead of Navigator
                  Get.to(
                    () => const OwnerProfileScreen(),
                    preventDuplicates: true,
                    transition: Transition.rightToLeft,
                  );
                  debugPrint("✅ Navigation initiated");
                } catch (e) {
                  debugPrint("❌ Profile navigation error: $e");
                }
              },
              child: CircleAvatar(
                radius: 18,
                backgroundColor: Colors.white.withOpacity(0.2),
                backgroundImage: userData != null &&
                        userData!['profile_pic_Url'] != null &&
                        userData!['profile_pic_Url'].toString().isNotEmpty
                    ? NetworkImage(userData!['profile_pic_Url'])
                    : null,
                child: userData == null ||
                        userData!['profile_pic_Url'] == null ||
                        userData!['profile_pic_Url'].toString().isEmpty
                    ? const Icon(
                        FluentIcons.person_28_filled,
                        color: Colors.white,
                        size: 20,
                      )
                    : null,
              ),
            ),
          ),
        ],
      ),
      body: Container(
        // decoration: BoxDecoration(
        //   gradient: scaffoldGradient(context),
        // ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: FutureBuilder<List<TurfTemplate>>(
                future: ownerService.fetchOwnedTurfs(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: LoadingProgressIndicator(),
                    );
                  } else if (snapshot.hasError) {
                    return Center(
                      child: Text(
                        "Error fetching turfs",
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
                          Icon(
                            FluentIcons.sport_soccer_24_filled,
                            size: 48,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            "No turfs found",
                            style:
                                CustomTextStyle.titleMedium(context).copyWith(
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            "Add a new turf to get started",
                            style: CustomTextStyle.bodyMedium(context).copyWith(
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

                  List<TurfTemplate> ownedTurfs = snapshot.data!;
                  return ListView.builder(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    itemCount: ownedTurfs.length,
                    itemBuilder: (context, index) {
                      final turf = ownedTurfs[index];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: AvailableTurfCard(
                          context: context,
                          currentTurf: turf,
                          email: currentUser.email!,
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AvailableTurfCard extends StatefulWidget {
  const AvailableTurfCard({
    super.key,
    required this.context,
    required this.currentTurf,
    required this.email,
  });

  final BuildContext context;
  final TurfTemplate currentTurf;
  final String email;

  @override
  State<AvailableTurfCard> createState() => _AvailableTurfCardState();
}

class _AvailableTurfCardState extends State<AvailableTurfCard> {
  final OwnerService ownerService = OwnerService();
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    String formattedPrice;
    try {
      double price = double.parse(widget.currentTurf.pricePerHour);
      formattedPrice = price.toStringAsFixed(2);
    } catch (e) {
      formattedPrice = widget.currentTurf.pricePerHour;
    }
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTap: () async {
          try {
            debugPrint(
                "🔍 Checking subscription for turf: ${widget.currentTurf.docId.id}");

            bool isSubscribed = await ownerService.hasActiveSubscription(
                widget.currentTurf.docId.id, widget.email);

            debugPrint("✅ Subscription status: $isSubscribed");

            if (!mounted) return; // IMPORTANT: Check if widget is still mounted

            if (isSubscribed) {
              Get.to(
                () => OwnerBottomNavBar(turf: widget.currentTurf),
                preventDuplicates: true,
                transition: Transition.cupertino,
              );
            } else {
              Get.to(
                () => OwnerSubscriptionScreen(
                    turfId: widget.currentTurf.docId.id),
                preventDuplicates: true,
                transition: Transition.cupertino,
              );
            }
          } catch (e) {
            debugPrint("❌ Navigation error: $e");
            Get.snackbar(
              'Error',
              'Failed to open turf details',
              snackPosition: SnackPosition.BOTTOM,
              backgroundColor: Colors.red,
              colorText: Colors.white,
            );
          }
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeInOut,
          transform: Matrix4.identity()..scale(_isHovered ? 1.02 : 1.0),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: Theme.of(context).colorScheme.surfaceContainer,
            boxShadow: _isHovered
                ? [
                    BoxShadow(
                      color: Theme.of(context).colorScheme.primary,
                      blurRadius: 15,
                      spreadRadius: 2,
                      offset: const Offset(0, 4),
                    )
                  ]
                : [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.4),
                      blurRadius: 6,
                      spreadRadius: 2,
                      offset: const Offset(0, 2),
                    )
                  ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Turf Image with Gradient Overlay
              Stack(
                children: [
                  ClipRRect(
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(16)),
                    child: SizedBox(
                      height: 200,
                      child: widget.currentTurf.selectedImages.isNotEmpty
                          ? Image.network(
                              widget.currentTurf.selectedImages[0],
                              height: double.maxFinite,
                              width: double.infinity,
                              fit: BoxFit.cover,
                              loadingBuilder:
                                  (context, child, loadingProgress) {
                                if (loadingProgress == null) return child;
                                return const Center(
                                    child: LoadingProgressIndicator());
                              },
                              errorBuilder: (context, error, stackTrace) =>
                                  Container(
                                color: Theme.of(context)
                                    .colorScheme
                                    .surfaceContainerHighest,
                                child: Center(
                                  child: Icon(
                                    FluentIcons.image_24_regular,
                                    size: 48,
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                                  ),
                                ),
                              ),
                            )
                          : Container(
                              color: Theme.of(context)
                                  .colorScheme
                                  .surfaceContainerHighest,
                              child: Center(
                                child: Icon(
                                  FluentIcons.sport_soccer_24_filled,
                                  size: 48,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                              ),
                            ),
                    ),
                  ),
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    child: Container(
                      height: 60,
                      decoration: BoxDecoration(
                        borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(16)),
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [
                            Colors.black.withOpacity(0.7),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 16,
                    left: 16,
                    child: Text(
                      widget.currentTurf.name,
                      style: CustomTextStyle.titleMedium(context).copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Positioned(
                    top: 12,
                    right: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primary,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '₹$formattedPrice/hr',
                        style: CustomTextStyle.labelSmall(context).copyWith(
                          color: Theme.of(context).colorScheme.onPrimary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              // Turf Details
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Icon(
                              FluentIcons.location_24_filled,
                              size: 18,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              widget.currentTurf.city,
                              style:
                                  CustomTextStyle.bodyMedium(context).copyWith(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurface
                                    .withOpacity(0.8),
                              ),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.green.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                FluentIcons.checkmark_circle_16_filled,
                                size: 14,
                                color: Colors.green,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Available',
                                style: CustomTextStyle.labelSmall(context)
                                    .copyWith(
                                  color: Colors.green,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () async {
                          bool isSubscribed =
                              await ownerService.hasActiveSubscription(
                                  widget.currentTurf.docId.id, widget.email);

                          if (isSubscribed) {
                            Get.to(OwnerBottomNavBar(turf: widget.currentTurf));
                          } else {
                            Get.to(() => OwnerSubscriptionScreen(
                                turfId: widget.currentTurf.docId.id));
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.tertiary3,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        child: Text(
                          'Manage Turf',
                          style: CustomTextStyle.labelLarge(context).copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
