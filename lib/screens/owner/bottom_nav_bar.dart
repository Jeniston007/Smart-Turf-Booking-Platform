import 'package:turf/screens/admin/templates/turf_template.dart';
import 'package:turf/screens/owner/analysis_module/screens/truf_analysis_screen.dart';
import 'package:turf/screens/owner/owner_screens.dart/booking_screen.dart';
import 'package:turf/screens/owner/owner_screens.dart/constants.dart';
import 'package:turf/screens/owner/owner_screens.dart/payouts/payouts.dart';
import 'package:turf/screens/owner/tournament/tournamets.dart';
import 'package:turf/theme/app_color.dart';
import 'package:flutter/material.dart';
import 'package:flashy_tab_bar2/flashy_tab_bar2.dart';

// ignore: must_be_immutable
class OwnerBottomNavBar extends StatefulWidget {
  const OwnerBottomNavBar({super.key, required this.turf});

  final TurfTemplate turf;

  @override
  State<OwnerBottomNavBar> createState() => _OwnerBottomNavBarState();
}

class _OwnerBottomNavBarState extends State<OwnerBottomNavBar> {
  int _currentIndex = 0;
  int isSelected = 0;

  late TurfTemplate currentTurf;

  late List<Widget> _screens;

  @override
  void initState() {
    super.initState();
    currentTurf = TurfTemplate.fromFirestore(widget.turf.docId);
    _screens = [
      TurfAnalysisScreen(
        turfId: widget.turf.docId.id,
      ),
      OwnerBookingScreen(
        turf: widget.turf,
      ),
      const Constants(),
      TournametScreen(
        turfDocid: widget.turf.docId,
      ),
      Payouts(
        turfId: widget.turf.docId.id,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: _screens[_currentIndex],
      ),
      bottomNavigationBar: FlashyTabBar(
        backgroundColor: Theme.of(context).colorScheme.surface,
        animationCurve: Curves.linear,
        selectedIndex: _currentIndex,
        // iconSize: 30,
        showElevation: false,
        onItemSelected: (index) => setState(() {
          _currentIndex = index;
        }),
        items: [
          FlashyTabBarItem(
            icon: const Icon(Icons.grass),
            title: const Text('Turf'),
            activeColor: AppColors.primary,
          ),
          FlashyTabBarItem(
            icon: const Icon(Icons.calendar_month),
            title: const Text('Bookings'),
            activeColor: AppColors.primary,
          ),
          FlashyTabBarItem(
            icon: const Icon(Icons.bar_chart),
            title: const Text('Constant'),
            activeColor: AppColors.primary,
          ),
          FlashyTabBarItem(
            icon: const Icon(Icons.military_tech),
            title: const Text(
              'Events',
              // style: TextStyle(fontSize: 12),
            ),
            activeColor: AppColors.primary,
          ),
          FlashyTabBarItem(
            icon: const Icon(Icons.receipt_long),
            title: const Text('Payouts'),
            activeColor: AppColors.primary,
          ),
        ],
      ),
    );
  }
}
