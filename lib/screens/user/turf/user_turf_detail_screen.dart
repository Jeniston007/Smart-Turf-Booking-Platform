// ignore_for_file: deprecated_member_use

import 'package:turf/components/loading_progress_indicator.dart';
import 'package:turf/components/network_check/network_status_helper.dart';
import 'package:turf/screens/admin/templates/turf_template.dart';
import 'package:turf/screens/admin/templates/user_template.dart';
import 'package:turf/screens/user/booking/user_booking_screen.dart';
import 'package:turf/screens/user/fav/favourite_service.dart';
import 'package:turf/screens/user/reviews/turf_review_screen.dart';
import 'package:turf/theme/app_color.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:get/get.dart';
import 'dart:ui';
import 'package:google_fonts/google_fonts.dart';

// ignore: must_be_immutable
class UserTurfDetailScreen extends StatefulWidget {
  final TurfTemplate? turf;
  bool favourite;

  UserTurfDetailScreen({
    super.key,
    required this.turf,
    required this.favourite,
  });

  @override
  State<UserTurfDetailScreen> createState() => _UserTurfDetailScreenState();
}

class _UserTurfDetailScreenState extends State<UserTurfDetailScreen>
    with TickerProviderStateMixin {
  late final DocumentReference booking;
  List<Map<String, dynamic>> reviews = [];
  final FavouriteService favouriteService = FavouriteService();
  List<UUser> reviewUser = [];
  bool isLoading = false;
  final currentUser = FirebaseAuth.instance.currentUser!;
  final TextEditingController phoneNumberController = TextEditingController();
  UUser? currentMe;
  int _currentIndex = 0;
  final CarouselSliderController _carouselController =
      CarouselSliderController();

  final List<String> parts = [
    'badminton',
    'cricket',
    'football',
    'swimming',
    'tennis',
  ];

  final Map<String, String> equipmentImageMap = {
    'Bat': 'assets/equipment/cricket_bat.png',
    'Stumps': 'assets/equipment/wicket.png',
    'Cricket Ball': 'assets/equipment/cricketball.png',
    'Pads': 'assets/equipment/pads.png',
    'Helmet': 'assets/equipment/helmet.png',
    'Football': 'assets/equipment/football.png',
    'Goal Posts': 'assets/equipment/Goal Posts.png',
    'Cones': 'assets/equipment/Cones.png',
    'Basketball': 'assets/equipment/basketball.png',
    'Hoops': 'assets/equipment/hoop.png',
    'Volleyball': 'assets/equipment/volleyball.png',
    'Net': 'assets/equipment/volleyball_net.png',
    'Tennis Racket': 'assets/equipment/Tennis_Rackets.png',
    'Tennis Ball': 'assets/equipment/Tennes_Ball.png',
    'Badminton Racket': 'assets/equipment/Badminton_Racket.png',
    'Shuttlecock': 'assets/equipment/Shuttlecock.png'
  };

  @override
  void initState() {
    super.initState();
    if (widget.turf != null) {
      _fetchUser();
      fetchReviewsAndUsers();
      booking = FirebaseFirestore.instance
          .collection('Turfs')
          .doc(widget.turf!.docId.id)
          .collection('Slots')
          .doc(getCurrentDate());
    }
  }

  @override
  void dispose() {
    phoneNumberController.dispose();
    super.dispose();
  }

  Future<void> fetchReviewsAndUsers() async {
    await fetchReviews();
    await fetchReviewedUser();
  }

  Future<void> fetchReviewedUser() async {
    try {
      final turfId = widget.turf!.docId.id;
      final reviewRef = FirebaseFirestore.instance.collection('Review');
      final snapshot =
          await reviewRef.where('turf_id', isEqualTo: turfId).limit(5).get();

      final userIds = snapshot.docs
          .map((doc) => doc['user_id'] as String?)
          .where((id) => id != null)
          .toList();

      if (userIds.isNotEmpty) {
        final userRef = FirebaseFirestore.instance.collection('Users');
        final userSnapshot =
            await userRef.where(FieldPath.documentId, whereIn: userIds).get();

        setState(() {
          reviewUser =
              userSnapshot.docs.map((doc) => UUser.fromFirestore(doc)).toList();
          reviews = reviews
              .where((review) => userIds.contains(review['user_id']))
              .toList();

          if (reviews.length > 1) {
            reviews = reviews.take(1).toList();
          }
          if (reviewUser.length > 1) {
            reviewUser = reviewUser.take(1).toList();
          }
        });
      } else {
        setState(() {
          reviewUser = [];
          reviews = [];
        });
      }
    } catch (e) {
      print("Error fetching reviewed users: $e");
    }
  }

  Future<void> _fetchUser() async {
    final userRef = await FirebaseFirestore.instance
        .collection('Users')
        .where('uid', isEqualTo: currentUser.uid)
        .limit(1)
        .get();
    if (userRef.docs.isNotEmpty) {
      setState(() {
        currentMe =
            userRef.docs.map((value) => UUser.fromFirestore(value)).toList()[0];
      });
    }
  }

  Future<void> fetchReviews() async {
    try {
      final turfId = widget.turf!.docId.id;
      QuerySnapshot snapshot = await FirebaseFirestore.instance
          .collection('Review')
          .where('turf_id', isEqualTo: turfId)
          .limit(5)
          .get();

      setState(() {
        reviews = snapshot.docs
            .map((doc) => doc.data() as Map<String, dynamic>)
            .toList();
      });
    } catch (e) {
      print("Error fetching reviews: $e");
    }
  }

  String getCurrentDate() {
    final now = DateTime.now();
    final day = now.day.toString().padLeft(2, '0');
    final month = now.month.toString().padLeft(2, '0');
    final year = now.year.toString();
    return '$day-$month-$year';
  }

  Future<void> makePhoneCall(String phoneNumber) async {
    final Uri launchUri = Uri(scheme: 'tel', path: phoneNumber);
    if (await canLaunchUrl(launchUri)) {
      await launchUrl(launchUri);
    }
  }

  Future<void> updatePhoneNumber() async {
    await showModalBottomSheet<bool>(
        context: context,
        backgroundColor: Theme.of(context).colorScheme.surface,
        isScrollControlled: true,
        builder: (context) {
          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom,
            ),
            child: ClipRRect(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(28)),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                child: Container(
                  height: MediaQuery.sizeOf(context).height * .6,
                  padding: const EdgeInsets.all(24.0),
                  decoration: BoxDecoration(
                    color: Theme.of(context)
                        .colorScheme
                        .surfaceContainer
                        .withOpacity(0.85),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.2),
                    ),
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      spacing: 6,
                      children: [
                        // Phone icon illustration
                        Container(
                          width: 150,
                          height: 150,
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Image.asset(
                            'assets/phone.png',
                            // color: Colors.white,
                          ),
                        ),
                        Text(
                          'Complete Your Profile',
                          style: GoogleFonts.poppins(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),

                        const SizedBox(height: 4),

                        Text(
                          '"Add your number to book turf and get match alerts"',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withOpacity(0.6),
                          ),
                        ),

                        const SizedBox(height: 8),

                        TextFormField(
                          autovalidateMode: AutovalidateMode.onUserInteraction,
                          controller: phoneNumberController,
                          keyboardType: TextInputType.phone,
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                          decoration: InputDecoration(
                            filled: true,
                            fillColor: Theme.of(context)
                                .colorScheme
                                .surfaceContainerHighest
                                .withOpacity(0.5),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(
                                color: Colors.white.withOpacity(0.2),
                              ),
                            ),
                            prefixIcon: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 12),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    '+91',
                                    style: GoogleFonts.poppins(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  const Text(
                                    '🇮🇳',
                                    style: TextStyle(fontSize: 18),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    height: 24,
                                    width: 1,
                                    color: Colors.grey.shade400,
                                  ),
                                  const SizedBox(width: 12),
                                ],
                              ),
                            ),
                            prefixIconConstraints: const BoxConstraints(
                              minWidth: 0,
                              minHeight: 0,
                            ),
                            hintText: "Enter your Phone Number",
                            hintStyle: GoogleFonts.poppins(
                              fontSize: 14,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withOpacity(0.6),
                              fontWeight: FontWeight.w400,
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderSide: BorderSide(
                                color: Theme.of(context).colorScheme.primary,
                                width: 2.5,
                              ),
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Phone number required';
                            } else if (value.contains(RegExp(r'[a-zA-Z]'))) {
                              return 'Only digits allowed';
                            } else if (value.length != 10) {
                              return '10 digits required';
                            }
                            return null;
                          },
                        ),

                        const SizedBox(height: 8),

                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0XFF8400D8),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              elevation: 8,
                              shadowColor:
                                  const Color(0XFF8400D8).withOpacity(0.4),
                            ),
                            onPressed: () async {
                              try {
                                String phoneNumber =
                                    phoneNumberController.text.trim();

                                if (phoneNumber.isEmpty) {
                                  Get.snackbar(
                                      'Error', 'Please enter a phone number',
                                      snackPosition: SnackPosition.BOTTOM,
                                      backgroundColor: AppColors.red);
                                  return;
                                }

                                final userRef = await FirebaseFirestore.instance
                                    .collection('Users')
                                    .where('uid', isEqualTo: currentUser.uid)
                                    .limit(1)
                                    .get();

                                if (userRef.docs.isNotEmpty) {
                                  await userRef.docs.first.reference.update({
                                    'contact_number': phoneNumber,
                                    'updatedAt': FieldValue.serverTimestamp(),
                                  });

                                  Get.back();
                                  _fetchUser();

                                  Get.to(() => UserBookingScreen(
                                        turfSize: widget.turf!.turfSize,
                                        turfId: widget.turf!.docId,
                                      ));

                                  phoneNumberController.clear();
                                }
                              } catch (e) {
                                Get.snackbar(
                                    'Error', 'Error updating phone number',
                                    snackPosition: SnackPosition.BOTTOM,
                                    backgroundColor: AppColors.red);
                              }
                            },
                            child: Text(
                              'Add Phone Number',
                              style: GoogleFonts.poppins(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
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
          );
        });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.turf == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Error')),
        body: Center(
          child: Text(
            'No turf data available',
            style: GoogleFonts.poppins(fontSize: 16),
          ),
        ),
      );
    }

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
            Icon(
              Icons.wifi_off,
              size: 150,
              color: Theme.of(context).colorScheme.primary.withOpacity(0.5),
            ),
            const SizedBox(height: 20),
            Text(
              'No Internet Connection',
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.tertiary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPageScreenUI(BuildContext context) {
    final double overlap = 1.0;
    final double screenHeight = MediaQuery.of(context).size.height;

    return Scaffold(
        backgroundColor: Theme.of(context).brightness == Brightness.dark
            ? Colors.black
            : Colors.white,
        body: CustomScrollView(
          slivers: <Widget>[
            // Carousel Header
            SliverAppBar(
              backgroundColor: Colors.transparent,
              elevation: 0,
              expandedHeight: 370.0,
              pinned: true,
              toolbarHeight: 56,
              iconTheme: const IconThemeData(color: Colors.white),
              leading: IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => Navigator.pop(context),
              ),
              actions: [
                IconButton(
                  icon: Icon(
                    widget.favourite ? Icons.favorite : Icons.favorite_border,
                    color:
                        widget.favourite ? Colors.red.shade400 : Colors.white,
                  ),
                  onPressed: () async {
                    if (currentMe == null) return;
                    setState(() {
                      widget.favourite = !widget.favourite;
                    });

                    if (widget.favourite) {
                      await favouriteService.updateFavTurf(
                          currentMe!.email, widget.turf!.docId.id);
                    } else {
                      await favouriteService.updateDisFavTurf(
                          currentMe!.email, widget.turf!.docId.id);
                    }
                  },
                ),
              ],
              flexibleSpace: FlexibleSpaceBar(
                collapseMode: CollapseMode.parallax,
                background: Stack(
                  fit: StackFit.expand,
                  children: [
                    CarouselSlider(
                      carouselController: _carouselController,
                      items: widget.turf!.selectedImages.map((url) {
                        return Container(
                          width: MediaQuery.of(context).size.width,
                          decoration: BoxDecoration(
                            image: DecorationImage(
                              image: NetworkImage(url),
                              fit: BoxFit.cover,
                            ),
                          ),
                        );
                      }).toList(),
                      options: CarouselOptions(
                        height: 400,
                        viewportFraction: 1.0,
                        enlargeCenterPage: false,
                        autoPlay: false,
                        enableInfiniteScroll:
                            widget.turf!.selectedImages.length > 1,
                        onPageChanged: (index, reason) {
                          setState(() {
                            _currentIndex = index;
                          });
                        },
                      ),
                    ),
                    Positioned(
                      bottom: 0,
                      left: 0,
                      right: 0,
                      child: Container(
                        height: 150,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              Colors.black.withOpacity(0.8),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 16.0 + overlap,
                      right: 16,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.6),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${_currentIndex + 1}/${widget.turf!.selectedImages.length}',
                          style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Sticky content container with internal scrolling
            SliverFillRemaining(
              hasScrollBody: false,
              child: Transform.translate(
                offset: Offset(0, -overlap),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: Theme.of(context).brightness == Brightness.dark
                          ? [
                              const Color.fromARGB(255, 1, 1, 1),
                              const Color.fromARGB(255, 1, 1, 1),
                              const Color.fromARGB(255, 1, 1, 1),
                            ]
                          : [
                              const Color.fromARGB(255, 255, 255, 255),
                              const Color.fromARGB(255, 255, 255, 255),
                              const Color.fromARGB(255, 255, 255, 255),
                            ],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(28),
                    ),
                  ),
                  child: Column(
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          child: Padding(
                            padding: const EdgeInsets.all(20.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        spacing: 8,
                                        children: [
                                          Text(
                                            widget.turf!.name,
                                            style: GoogleFonts.poppins(
                                              fontSize: 24,
                                              fontWeight: FontWeight.w700,
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .onSurface,
                                            ),
                                          ),
                                          Row(
                                            children: [
                                              Icon(
                                                Icons.location_on_outlined,
                                                size: 16,
                                                color: Theme.of(context)
                                                    .colorScheme
                                                    .onSurface,
                                              ),
                                              const SizedBox(width: 4),
                                              Expanded(
                                                child: Text(
                                                  widget.turf!.location,
                                                  style: GoogleFonts.poppins(
                                                    fontSize: 13,
                                                    color: Theme.of(context)
                                                        .colorScheme
                                                        .onSurface
                                                        .withOpacity(0.6),
                                                  ),
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 12, vertical: 8),
                                      decoration: BoxDecoration(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .primary
                                            .withOpacity(0.12),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Row(
                                        spacing: 4,
                                        children: [
                                          const Icon(
                                            Icons.star_rounded,
                                            size: 16,
                                            color: Colors.amber,
                                          ),
                                          Text(
                                            '3.7',
                                            style: GoogleFonts.poppins(
                                              fontWeight: FontWeight.w700,
                                              fontSize: 13,
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .onSurface,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 24),
                                Row(
                                  spacing: 12,
                                  children: [
                                    Expanded(
                                      child: _buildActionButton(
                                        icon: FluentIcons.directions_24_filled,
                                        label: 'Directions',
                                        onTap: () async {
                                          final String url =
                                              widget.turf!.getDirection;
                                          if (url.isNotEmpty &&
                                              await canLaunchUrl(
                                                  Uri.parse(url))) {
                                            await launchUrl(Uri.parse(url));
                                          }
                                        },
                                      ),
                                    ),
                                    Expanded(
                                      child: _buildActionButton(
                                        icon: FluentIcons.call_24_filled,
                                        label: 'Call',
                                        onTap: () {
                                          if (widget.turf!.contactNumber
                                                  .isNotEmpty &&
                                              widget.turf!.contactNumber !=
                                                  '-') {
                                            makePhoneCall(
                                                widget.turf!.contactNumber);
                                          }
                                        },
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 28),
                                Text(
                                  'Available Sports',
                                  style: GoogleFonts.poppins(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color:
                                        Theme.of(context).colorScheme.onSurface,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                SingleChildScrollView(
                                  scrollDirection: Axis.horizontal,
                                  child: Row(
                                    spacing: 10,
                                    children: widget.turf!.availableSports
                                        .map((sport) {
                                      final sportName =
                                          sport.toString().toLowerCase();
                                      final isValid = parts.contains(sportName);
                                      return _buildSportChip(sport, isValid);
                                    }).toList(),
                                  ),
                                ),
                                const SizedBox(height: 28),
                                _buildDetailCard(),
                                const SizedBox(height: 28),
                                Text(
                                  'Amenities',
                                  style: GoogleFonts.poppins(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color:
                                        Theme.of(context).colorScheme.onSurface,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                SingleChildScrollView(
                                  scrollDirection: Axis.horizontal,
                                  child: Row(
                                    spacing: 10,
                                    children: widget.turf!.facilities
                                        .map((facility) => _buildAmenityChip(
                                            facility.toString()))
                                        .toList(),
                                  ),
                                ),
                                const SizedBox(height: 28),
                                Text(
                                  'Equipment Available',
                                  style: GoogleFonts.poppins(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color:
                                        Theme.of(context).colorScheme.onSurface,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                // Check if the equipmentDetails map is not empty
                                widget.turf!.equipmentDetails.isNotEmpty
                                    ? SingleChildScrollView(
                                        scrollDirection: Axis.horizontal,
                                        child: Row(
                                          spacing: 10,
                                          // *** Iterate over the MAP entries ***
                                          children: widget
                                              .turf!.equipmentDetails.entries
                                              .map((entry) {
                                            final String equipmentName =
                                                entry.key;
                                            // The value might be null if upload failed or no image was provided
                                            final String? imageUrl =
                                                entry.value as String?;
                                            // *** Pass both name and URL to the item builder ***
                                            // THIS IS THE CHANGED LINE
                                            return _buildEquipmentItem(
                                                equipmentName, imageUrl);
                                          }).toList(),
                                        ),
                                      )
                                    : Padding(
                                        // Show message if no equipment listed
                                        padding: const EdgeInsets.only(
                                            left: 4.0, top: 4.0),
                                        child: Text(
                                          "No specific equipment listed.",
                                          style: GoogleFonts.poppins(
                                            fontSize: 13,
                                            fontStyle: FontStyle.italic,
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onSurface
                                                .withOpacity(0.6),
                                          ),
                                        ),
                                      ),
                                const SizedBox(height: 28),
                                Text(
                                  'Reviews',
                                  style: GoogleFonts.poppins(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color:
                                        Theme.of(context).colorScheme.onSurface,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                if (isLoading)
                                  const Center(
                                      child: LoadingProgressIndicator()),
                                if (reviewUser.isNotEmpty && reviews.isNotEmpty)
                                  _buildReviewCard(
                                      reviewUser.first, reviews.first)
                                else
                                  Center(
                                    child: Text(
                                      "No reviews yet. Be the first!",
                                      style: GoogleFonts.poppins(
                                        fontSize: 13,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface
                                            .withOpacity(0.5),
                                      ),
                                    ),
                                  ),
                                const SizedBox(height: 16),
                                SizedBox(
                                  width: double.infinity,
                                  child: OutlinedButton(
                                    onPressed: () {
                                      Get.to(() => TurfReviewScreen(
                                            turfId: widget.turf!.docId.id,
                                          ));
                                    },
                                    style: OutlinedButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 12),
                                      side: BorderSide(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .primary
                                            .withOpacity(0.5),
                                      ),
                                    ),
                                    child: Text(
                                      'View All Reviews',
                                      style: GoogleFonts.poppins(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .primary,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 100),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        bottomNavigationBar: Container(
          color: Theme.of(context).brightness == Brightness.dark
              ? Colors.black
              : Colors.white,
          padding: const EdgeInsets.all(16.0),
          child: SafeArea(
            child: SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0XFF8400D8),
                  foregroundColor: Colors.white,
                ),
                onPressed: () async {
                  final userPhoneNumber = currentMe?.contactNumber ?? '';
                  if (userPhoneNumber.isNotEmpty) {
                    Get.to(() => UserBookingScreen(
                          turfSize: widget.turf!.turfSize,
                          turfId: widget.turf!.docId,
                        ));
                  } else {
                    await updatePhoneNumber();
                  }
                },
                child: Text(
                  'Book Now',
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        ));
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.primary.withOpacity(0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Theme.of(context).colorScheme.primary.withOpacity(0.2),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
          children: [
            Icon(
              icon,
              color: Theme.of(context).colorScheme.primary,
              size: 22,
            ),
            Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSportChip(String sport, bool isValid) {
    final bool isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final Color? iconColor = isDarkMode ? Colors.white : null;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: Theme.of(context).colorScheme.primary.withOpacity(0.3),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          Image.asset(
            isValid
                ? "assets/sports/${sport.toString().toLowerCase()}.png"
                : "assets/turf_not_found.png",
            height: 18,
            width: 18,
            color: iconColor,
            errorBuilder: (_, __, ___) => Icon(
              FluentIcons.sport_20_filled,
              size: 18,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
          Text(
            sport,
            style: GoogleFonts.poppins(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAmenityChip(String facility) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primaryContainer.withOpacity(0.5),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color:
              Theme.of(context).colorScheme.primaryContainer.withOpacity(0.3),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          Image.asset(
            "assets/views/$facility.png",
            height: 18,
            width: 18,
            errorBuilder: (_, __, ___) => Icon(
              Icons.check_circle_outline,
              size: 18,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
          Text(
            facility,
            style: GoogleFonts.poppins(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }

  // Inside _UserTurfDetailScreenState

  // Widget _buildEquipmentChip(String equipmentName, String? imageUrl) {
  //   // Accept imageUrl
  //   // Look up the LOCAL asset path as a FALLBACK
  //   final String? localAssetPath = equipmentImageMap[equipmentName];
  //   final Color errorIconColor = Theme.of(context).colorScheme.secondary;

  //   // Determine which image source to use
  //   ImageProvider? imageProvider;
  //   if (imageUrl != null && imageUrl.isNotEmpty) {
  //     imageProvider = NetworkImage(imageUrl); // Use uploaded image URL
  //   } else if (localAssetPath != null) {
  //     imageProvider = AssetImage(localAssetPath); // Fallback to local asset
  //   }

  //   return Container(
  //     padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
  //     decoration: BoxDecoration(
  //       color:
  //           Theme.of(context).colorScheme.secondaryContainer.withOpacity(0.6),
  //       borderRadius: BorderRadius.circular(10),
  //       border: Border.all(
  //         color:
  //             Theme.of(context).colorScheme.secondaryContainer.withOpacity(0.4),
  //       ),
  //     ),
  //     child: Row(
  //       mainAxisSize: MainAxisSize.min,
  //       spacing: 6,
  //       children: [
  //         // Display Image or Icon
  //         imageProvider != null
  //             ? Image(
  //                 // Use Image widget for better error handling
  //                 image: imageProvider,
  //                 height: 20, // Slightly larger icon maybe
  //                 width: 20,
  //                 // Optional: color for dark mode on assets might still be needed
  //                 // color: localAssetPath != null && Theme.of(context).brightness == Brightness.dark ? Colors.white70 : null,
  //                 errorBuilder: (_, __, ___) => Icon(
  //                   // Error for BOTH network and asset
  //                   FluentIcons.toolbox_20_regular,
  //                   size: 20,
  //                   color: errorIconColor,
  //                 ),
  //               )
  //             : Icon(
  //                 // Default icon if no URL and no local asset match
  //                 FluentIcons.toolbox_20_regular,
  //                 size: 20,
  //                 color: errorIconColor,
  //               ),
  //         Text(
  //           equipmentName,
  //           style: GoogleFonts.poppins(
  //             fontSize: 13,
  //             fontWeight: FontWeight.w600,
  //             color: Theme.of(context).colorScheme.onSecondaryContainer,
  //           ),
  //         ),
  //       ],
  //     ),
  //   );
  // }

  Widget _buildEquipmentItem(String equipmentName, String? imageUrl) {
    // Look up the LOCAL asset path as a FALLBACK
    final String? localAssetPath = equipmentImageMap[equipmentName];
    final Color errorIconColor = Theme.of(context).colorScheme.secondary;

    // Determine which image source to use
    ImageProvider? imageProvider;
    if (imageUrl != null && imageUrl.isNotEmpty) {
      imageProvider = NetworkImage(imageUrl); // Use uploaded image URL
    } else if (localAssetPath != null) {
      imageProvider = AssetImage(localAssetPath); // Fallback to local asset
    }

    // This outer container constrains the width in the horizontal list
    return SizedBox(
      width: 84,
      child: Column(
        children: [
          // This is the square image container
          Container(
            width: 84, // Fixed width
            height: 84, // Fixed height to make it square
            clipBehavior: Clip.antiAlias, // Clips the child (the image)
            decoration: BoxDecoration(
              color: Theme.of(context)
                  .colorScheme
                  .secondaryContainer
                  .withOpacity(0.6),
              borderRadius: BorderRadius.circular(16), // More rounded corners
              border: Border.all(
                color: Theme.of(context)
                    .colorScheme
                    .secondaryContainer
                    .withOpacity(0.4),
              ),
            ),
            // The Image or Icon is the direct child
            child: imageProvider != null
                ? Image(
                    image: imageProvider,
                    // fit: BoxFit.cover makes the image FILL the container
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Icon(
                      FluentIcons.toolbox_20_regular,
                      size: 40, // A good size for an 84x84 box
                      color: errorIconColor,
                    ),
                  )
                : Icon(
                    FluentIcons.toolbox_20_regular,
                    size: 40, // A good size for an 84x84 box
                    color: errorIconColor,
                  ),
          ),

          const SizedBox(height: 8), // Add space between box and text

          Text(
            equipmentName,
            style: GoogleFonts.poppins(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Theme.of(context).colorScheme.onSecondaryContainer,
            ),
            textAlign: TextAlign.center, // Center text
            maxLines: 2, // Allow text to wrap to 2 lines
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildDetailCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primary.withOpacity(0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildDetailRow(
            'Pitch Size',
            widget.turf!.turfSize,
            FluentIcons.text_description_20_filled,
          ),
          Container(
            margin: const EdgeInsets.symmetric(vertical: 12),
            child: Divider(
              color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
            ),
          ),
          _buildDetailRow(
            'Contact',
            widget.turf!.contactNumber as String? ?? 'N/A',
            FluentIcons.phone_20_filled,
          ),
          Container(
            margin: const EdgeInsets.symmetric(vertical: 12),
            child: Divider(
              color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 10,
            children: [
              Icon(
                FluentIcons.document_20_filled,
                size: 18,
                color: Theme.of(context).colorScheme.primary,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    Text(
                      'Description',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withOpacity(0.6),
                      ),
                    ),
                    Text(
                      widget.turf!.description,
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, IconData icon) {
    return Row(
      spacing: 10,
      children: [
        Icon(
          icon,
          size: 18,
          color: Theme.of(context).colorScheme.primary,
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              Text(
                label,
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color:
                      Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
                ),
              ),
              Text(
                value,
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildReviewCard(UUser user, Map<String, dynamic> review) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primaryContainer.withOpacity(0.3),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color:
              Theme.of(context).colorScheme.primaryContainer.withOpacity(0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                spacing: 10,
                children: [
                  user.profilePicUrl.isNotEmpty
                      ? CircleAvatar(
                          radius: 22,
                          backgroundImage: NetworkImage(user.profilePicUrl),
                        )
                      : CircleAvatar(
                          radius: 22,
                          backgroundColor: Theme.of(context)
                              .colorScheme
                              .primary
                              .withOpacity(0.3),
                          child: Text(
                            user.name.isNotEmpty
                                ? user.name[0].toUpperCase()
                                : '?',
                            style: GoogleFonts.poppins(
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                          ),
                        ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 3,
                    children: [
                      Text(
                        user.name.length > 18
                            ? '${user.name.substring(0, 18)}...'
                            : user.name,
                        style: GoogleFonts.poppins(
                          color: Theme.of(context).colorScheme.onSurface,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      Row(
                        spacing: 4,
                        children: [
                          Icon(Icons.verified_rounded,
                              size: 13,
                              color: Theme.of(context).colorScheme.primary),
                          Text(
                            'Verified',
                            style: GoogleFonts.poppins(
                              color: Theme.of(context).colorScheme.primary,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.amber.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  spacing: 4,
                  children: [
                    const Icon(Icons.star_rounded,
                        color: Colors.amber, size: 14),
                    Text(
                      review['rating_star']?.toString() ?? '0',
                      style: GoogleFonts.poppins(
                        color: Colors.amber,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Text(
            review['reviews'] ?? 'Great experience!',
            style: GoogleFonts.poppins(
              color: Theme.of(context).colorScheme.onSurface,
              fontSize: 13,
              fontWeight: FontWeight.w500,
              height: 1.5,
            ),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
