// ignore_for_file: deprecated_member_use

import 'package:turf/screens/admin/2turf_management/turf_screen.dart';
import 'package:turf/screens/admin/templates/turf_template.dart';
import 'package:turf/screens/manager/manager_main_screen.dart';
import 'package:turf/screens/owner/home_screen.dart';
import 'package:turf/screens/routes/admin_main_screen.dart';
import 'package:turf/screens/routes/admin_menu_controller.dart';
import 'package:turf/screens/user/booking/user_booking_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'dart:async';
import 'dart:math' as math;

import '../home_u/user_main_screen.dart';

class BookingSuccessfulScreen extends StatefulWidget {
  const BookingSuccessfulScreen({
    super.key,
    this.isOwner = false,
    this.bookingDetails,
    this.userType = "User",
    this.turfId = '',
    this.turfSize = '',
    this.turfSnapshot,
    this.shouldRemovePrevious =
        false, // NEW: Control whether to remove previous screens
  });

  final bool isOwner;
  final Map<String, dynamic>? bookingDetails;
  final String userType;
  final String turfId;
  final String turfSize;
  final DocumentSnapshot? turfSnapshot;
  final bool shouldRemovePrevious; // NEW parameter

  @override
  State<BookingSuccessfulScreen> createState() =>
      _BookingSuccessfulScreenState();
}

class _BookingSuccessfulScreenState extends State<BookingSuccessfulScreen>
    with TickerProviderStateMixin {
  late AnimationController _controller;
  late AnimationController _particleController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  Timer? _navigationTimer;

  static const Color primaryColor = Color(0xFF972DDB);
  static const String fontFamily = 'Poppins';

  @override
  void initState() {
    super.initState();

    debugPrint("🎉 Booking Successful Screen Initialized");

    _controller = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );

    _particleController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.elasticOut),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeIn),
    );

    _slideAnimation =
        Tween<Offset>(begin: const Offset(0, 0.5), end: Offset.zero).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );

    _controller.forward();
    _particleController.forward();

    // Auto-navigation for Admin/Manager/Owner only
    final shouldAutoNavigate = widget.userType == "Admin" ||
        widget.userType == "Manager" ||
        widget.userType == "Owner" ||
        widget.isOwner;

    if (shouldAutoNavigate) {
      debugPrint("⏰ Starting 5-second auto-navigation timer");
      _navigationTimer = Timer(const Duration(seconds: 5), () {
        if (mounted) {
          _navigateToDashboard();
        }
      });
    }
  }

  // Navigate to respective dashboard based on user type
  void _navigateToDashboard() {
    if (!mounted) return;

    debugPrint("🔄 Navigating to Dashboard for ${widget.userType}");
    _navigationTimer?.cancel();

    // For all users except regular users, use offAll
    if (widget.userType == "Admin" ||
        widget.userType == "Manager" ||
        widget.userType == "Owner") {
      switch (widget.userType) {
        case "Admin":
          Get.offAll(
            () => const AdminMainScreen(),
            binding: BindingsBuilder(() {
              Get.put(SideMenuController());
            }),
          );
          break;

        case "Manager":
          Get.offAll(() => const ManagerMainScreen());
          break;

        case "Owner":
          final userId = FirebaseAuth.instance.currentUser?.uid;
          if (userId != null) {
            Get.offAll(() => HomeScreen(userId: userId));
          } else {
            Get.offAll(() => const UserMainScreen());
          }
          break;
      }
    } else {
      // For regular users, navigate back to UserMainScreen
      // and remove all intermediate screens
      _navigateBackToHome();
    }
  }

  // Navigate back to UserMainScreen with proper stack cleaning
  void _navigateBackToHome() {
    debugPrint("🏠 Navigating back to UserMainScreen");

    // Find and remove until UserMainScreen
    Get.until((route) {
      // Check if this is UserMainScreen or first route
      if (route.settings.name == '/UserMainScreen' || route.isFirst) {
        return true;
      }
      return false;
    });

    // If UserMainScreen wasn't found, navigate to it
    if (Get.currentRoute != '/UserMainScreen') {
      Get.offAll(() => const UserMainScreen());
    }
  }

  // BEST APPROACH: Use Get.offUntil
  void _navigateToBookings() {
    debugPrint("🚀 Best approach navigation");
    _navigationTimer?.cancel();

    try {
      if (widget.userType == "Admin") {
        // For Admin: Navigate to TurfViewScreen with 4th tab (Offline Booking)
        _navigateToAdminTurfView();
      } else {
        // For regular users and others, use existing logic
        DocumentSnapshot? turfSnapshot = widget.turfSnapshot;

        if (turfSnapshot != null && turfSnapshot.exists) {
          // Navigate to UserBookingScreen and remove all routes until condition
          Get.offUntil(
            GetPageRoute(
              page: () => UserBookingScreen(
                turfId: turfSnapshot,
                turfSize:
                    widget.turfSize.isNotEmpty ? widget.turfSize : 'Medium',
              ),
              transition: Transition.rightToLeft,
            ),
            // Remove until we find UserMainScreen or it's the first route
            (route) {
              return route.settings.name == '/ownerbookingscreen' ||
                  route.isFirst;
            },
          );
        } else {
          _navigateBackToHome();
        }
      }
    } catch (e) {
      debugPrint("❌ Error in best approach: $e");
      _navigateBackToHome();
    }
  }

  void _navigateToAdminTurfView() {
    debugPrint(
        "👑 Admin navigation to TurfViewScreen (Tab 4 - Offline Booking)");

    try {
      DocumentSnapshot? turfSnapshot = widget.turfSnapshot;

      if (turfSnapshot != null && turfSnapshot.exists) {
        // Convert DocumentSnapshot to TurfTemplate using your existing fromFirestore method
        TurfTemplate turfTemplate = TurfTemplate.fromFirestore(turfSnapshot);

        debugPrint("✅ Successfully converted DocumentSnapshot to TurfTemplate");
        debugPrint("🏟️ Turf Name: ${turfTemplate.name}");
        debugPrint("📍 Location: ${turfTemplate.location}");
        debugPrint("📏 Turf Size: ${turfTemplate.turfSize}");

        // Navigate to TurfViewScreen with initial tab index 3 (4th tab - Offline Booking)
        Get.offAll(
          () => TurfViewScreen(
            turf:
                turfTemplate, // Now passing TurfTemplate instead of DocumentSnapshot
            initialTabIndex: 3, // This will open the 4th tab (Offline Booking)
          ),
          transition: Transition.fade,
          duration: Duration(milliseconds: 300),
        );
      } else {
        debugPrint("❌ Turf snapshot is null or doesn't exist");
        debugPrint("🔍 Turf snapshot: $turfSnapshot");
        debugPrint("📁 Snapshot exists: ${turfSnapshot?.exists}");

        // Navigate to admin dashboard if no turf data
        Get.offAll(
          () => const AdminMainScreen(),
          binding: BindingsBuilder(() {
            Get.put(SideMenuController());
          }),
          transition: Transition.fade,
        );
      }
    } catch (e, stackTrace) {
      debugPrint("❌ Error in admin navigation: $e");
      debugPrint("📋 Stack trace: $stackTrace");

      // More detailed error checking
      if (e is TypeError) {
        debugPrint("🔍 TypeError details: ${e.toString()}");
        debugPrint(
            "💡 Make sure TurfViewScreen accepts TurfTemplate, not DocumentSnapshot");
      }

      // Navigate to admin dashboard on any error
      Get.offAll(
        () => const AdminMainScreen(),
        binding: BindingsBuilder(() {
          Get.put(SideMenuController());
        }),
        transition: Transition.fade,
      );
    }
  }

  @override
  void dispose() {
    _navigationTimer?.cancel();
    _controller.dispose();
    _particleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        _navigationTimer?.cancel();
        _navigateToDashboard();
        return false;
      },
      child: Scaffold(
        backgroundColor: Theme.of(context).colorScheme.surface,
        appBar: AppBar(
          leading: IconButton(
            icon: Icon(
              Icons.arrow_back_ios_rounded,
              color: Theme.of(context).colorScheme.onSurface,
              size: 20,
            ),
            onPressed: () {
              _navigationTimer?.cancel();
              _navigateToDashboard();
            },
          ),
          elevation: 0,
          backgroundColor: Colors.transparent,
        ),
        extendBodyBehindAppBar: true,
        body: SafeArea(
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    const SizedBox(height: 40),

                    // Animated checkmark with particles
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        // Particle effects
                        ...List.generate(8, (index) {
                          final angle = (index / 8) * 2 * math.pi;
                          final distance = 80.0;
                          return AnimatedBuilder(
                            animation: _particleController,
                            builder: (context, child) {
                              final progress = _particleController.value;
                              final x = math.cos(angle) * distance * progress;
                              final y = math.sin(angle) * distance * progress;
                              final opacity = 1 - progress;

                              return Transform.translate(
                                offset: Offset(x, y),
                                child: Opacity(
                                  opacity: opacity,
                                  child: Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: primaryColor.withOpacity(0.8),
                                    ),
                                  ),
                                ),
                              );
                            },
                          );
                        }),

                        // Main checkmark circle
                        ScaleTransition(
                          scale: _scaleAnimation,
                          child: Container(
                            width: 110,
                            height: 110,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: primaryColor,
                              boxShadow: [
                                BoxShadow(
                                  color: primaryColor.withOpacity(0.4),
                                  blurRadius: 30,
                                  spreadRadius: 0,
                                  offset: const Offset(0, 12),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.check,
                              color: Colors.white,
                              size: 70,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 48),

                    // Success message
                    SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0, 0.3),
                        end: Offset.zero,
                      ).animate(
                        CurvedAnimation(
                          parent: _controller,
                          curve:
                              const Interval(0.2, 0.5, curve: Curves.easeOut),
                        ),
                      ),
                      child: FadeTransition(
                        opacity: Tween<double>(begin: 0, end: 1).animate(
                          CurvedAnimation(
                            parent: _controller,
                            curve:
                                const Interval(0.2, 0.5, curve: Curves.easeOut),
                          ),
                        ),
                        child: Column(
                          children: [
                            Text(
                              'Your booking was',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w500,
                                fontFamily: fontFamily,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurface
                                    .withOpacity(0.7),
                                letterSpacing: 0.3,
                              ),
                            ),
                            const SizedBox(height: 8),
                            ShaderMask(
                              shaderCallback: (bounds) => LinearGradient(
                                colors: [
                                  primaryColor,
                                  primaryColor.withOpacity(0.8)
                                ],
                              ).createShader(bounds),
                              child: const Text(
                                'successful!',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 36,
                                  fontWeight: FontWeight.w700,
                                  fontFamily: fontFamily,
                                  color: Colors.white,
                                  letterSpacing: -0.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 40),

                    // Action Buttons for ALL user types
                    Column(
                      children: [
                        // Go To Dashboard/Home button
                        SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0, 0.3),
                            end: Offset.zero,
                          ).animate(
                            CurvedAnimation(
                              parent: _controller,
                              curve: const Interval(0.3, 0.6,
                                  curve: Curves.easeOut),
                            ),
                          ),
                          child: FadeTransition(
                            opacity: Tween<double>(begin: 0, end: 1).animate(
                              CurvedAnimation(
                                parent: _controller,
                                curve: const Interval(0.3, 0.6,
                                    curve: Curves.easeOut),
                              ),
                            ),
                            child: _buildActionButton(
                              icon: Icons.home,
                              label: _getDashboardButtonLabel(),
                              onPressed: _navigateToDashboard,
                              isPrimary: false,
                              context: context,
                            ),
                          ),
                        ),

                        const SizedBox(height: 14),

                        // Go To Bookings button (primary) - Use the BEST approach
                        SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0, 0.3),
                            end: Offset.zero,
                          ).animate(
                            CurvedAnimation(
                              parent: _controller,
                              curve: const Interval(0.6, 0.9,
                                  curve: Curves.easeOut),
                            ),
                          ),
                          child: FadeTransition(
                            opacity: Tween<double>(begin: 0, end: 1).animate(
                              CurvedAnimation(
                                parent: _controller,
                                curve: const Interval(0.6, 0.9,
                                    curve: Curves.easeOut),
                              ),
                            ),
                            child: _buildActionButton(
                              icon: Icons.bookmark,
                              label: 'Go To Bookings',
                              onPressed: _navigateToBookings,
                              isPrimary: true,
                              context: context,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 40),

                    // Auto-navigation info (only for Admin/Manager/Owner)
                    if (widget.userType == "Admin" ||
                        widget.userType == "Manager" ||
                        widget.userType == "Owner" ||
                        widget.isOwner)
                      SlideTransition(
                        position: _slideAnimation,
                        child: FadeTransition(
                          opacity: Tween<double>(begin: 0, end: 1).animate(
                            CurvedAnimation(
                              parent: _controller,
                              curve: const Interval(0.7, 1.0,
                                  curve: Curves.easeOut),
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: Text(
                              'Redirecting to ${_getDashboardScreenName()} in 5 seconds...',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w400,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurface
                                    .withOpacity(0.6),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _getDashboardButtonLabel() {
    switch (widget.userType) {
      case "Admin":
        return 'Go To Admin Dashboard';
      case "Manager":
        return 'Go To Manager Panel';
      case "Owner":
        return 'Go To Owner Panel';
      default:
        return 'Go To Home';
    }
  }

  String _getDashboardScreenName() {
    switch (widget.userType) {
      case "Admin":
        return 'Admin Dashboard';
      case "Manager":
        return 'Manager Panel';
      case "Owner":
        return 'Owner Panel';
      default:
        return 'Home';
    }
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
    required bool isPrimary,
    required BuildContext context,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              color: isPrimary ? primaryColor : Colors.transparent,
              border: isPrimary
                  ? null
                  : Border.all(
                      color: primaryColor.withOpacity(0.5),
                      width: 1.5,
                    ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  color: isPrimary ? Colors.white : primaryColor,
                  size: 22,
                ),
                const SizedBox(width: 10),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    fontFamily: fontFamily,
                    color: isPrimary
                        ? Colors.white
                        : Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
