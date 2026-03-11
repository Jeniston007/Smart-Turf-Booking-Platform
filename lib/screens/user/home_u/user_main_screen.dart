import 'package:flutter/material.dart';
import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:turf/screens/tournament_for_user/tour_list_screen.dart';
import 'package:turf/screens/user/fav/fav_listing_screen.dart';
import 'package:turf/screens/user/search/search_screen.dart';
import 'package:turf/screens/user/user_booking_details.dart';
import 'package:turf/screens/user/home_u/user_home_screens.dart';

class UserMainScreen extends StatefulWidget {
  const UserMainScreen({super.key});

  @override
  State<UserMainScreen> createState() => _UserMainScreenState();
}

class _UserMainScreenState extends State<UserMainScreen> {
  int currentIndex = 0;

  // ✅ FIX: Instantiate screens once so their state is preserved when navigating.
  final List<Widget> _screens = [
    const UserHomeScreens(),
    const FavListingScreen(),
    const SearchScreen(),
    EventList(),
    const UserBookingDetailsScreen(iscalledProfile: false),
  ];

  final List<IconData> icons = const [
    FluentIcons.home_24_regular,
    FluentIcons.heart_24_regular,
    FluentIcons.search_24_regular,
    FluentIcons.trophy_24_regular,
    FluentIcons.clipboard_task_list_rtl_24_regular,
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // ✅ FIX: IndexedStack keeps all screens alive, avoiding rebuilds.
      body: IndexedStack(
        index: currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: Container(
        height: 70,
        margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        decoration: BoxDecoration(
          color: const Color(0xFF2D2D2D),
          borderRadius: BorderRadius.circular(35),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.3),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: List.generate(
            icons.length,
            (index) => TweenAnimationBuilder<double>(
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeInOutCubicEmphasized,
              tween: Tween<double>(
                begin: 0.0,
                end: currentIndex == index ? 1.0 : 0.0,
              ),
              builder: (context, value, child) {
                return _buildNavItem(index, value);
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(int index, double animationValue) {
    final isSelected = currentIndex == index;

    return GestureDetector(
      onTap: () => setState(() => currentIndex = index),
      child: Transform.scale(
        scale: 1.0 + (animationValue * 0.1),
        child: Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: Color.lerp(
              Colors.transparent,
              Colors.white,
              animationValue,
            ),
            shape: BoxShape.circle,
            boxShadow: animationValue > 0.3
                ? [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.2 * animationValue),
                      blurRadius: 8 * animationValue,
                      offset: Offset(0, 4 * animationValue),
                    ),
                  ]
                : null,
          ),
          child: Transform.translate(
            offset: Offset(0, -2 * animationValue),
            child: Icon(
              icons[index],
              size: 26,
              color: Color.lerp(
                Colors.white.withOpacity(0.5),
                const Color(0xFF2D2D2D),
                animationValue,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
