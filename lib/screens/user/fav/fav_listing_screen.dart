import 'package:turf/components/loading_progress_indicator.dart';
import 'package:turf/components/network_check/network_status_helper.dart';
import 'package:turf/components/network_check/network_widget.dart';
import 'package:turf/screens/admin/templates/turf_template.dart';
import 'package:turf/screens/admin/templates/user_template.dart';
import 'package:turf/screens/user/fav/favourite_service.dart';

import 'package:turf/screens/user/turf/user_turf_detail_screen.dart';

import 'package:turf/theme/app_text_theme.dart';


import 'package:carousel_slider/carousel_slider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

class FavListingScreen extends StatefulWidget {
  const FavListingScreen({super.key});

  @override
  State<FavListingScreen> createState() => _FavListingScreenState();
}

class _FavListingScreenState extends State<FavListingScreen> {
  final currentUser = FirebaseAuth.instance.currentUser!;
  bool isFavorite = false;
  UUser? currentMe;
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

  @override
  void initState() {
    super.initState();
    _fetchUser();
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
                    fontFamily: GoogleFonts.poppins().fontFamily,
                  ),
            ),
            const SizedBox(height: 10),
            Text('Please check your network settings',
                style: Theme.of(context).textTheme.bodyLarge!.copyWith(
                      color: Theme.of(context).colorScheme.tertiary,
                      fontFamily: GoogleFonts.poppins().fontFamily,
                    )),
            const SizedBox(height: 20),
            FilledButton.icon(
              icon: const Icon(Icons.refresh),
              label: Text(
                'Retry Connection',
                style: TextStyle(
                    fontFamily: GoogleFonts.poppins().fontFamily), // Poppins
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
      appBar: AppBar(
        title: Text(
          'Favourite Turfs',
          style: CustomTextStyle.titleMedium(context).copyWith(
            color: Theme.of(context).colorScheme.onSurface,
            fontWeight: FontWeight.bold,
            fontFamily: GoogleFonts.poppins().fontFamily,
          ),
        ),
      ),
      body: currentMe == null
          ? const Center(
              child: LoadingProgressIndicator(),
            )
          : Column(
              children: [
                Expanded(
                  child: StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection(
                            'Turfs') // Name of the collection in Firestore
                        .where('fav_turf', arrayContains: currentMe!.email)
                        .snapshots(),
                    builder: (context, snapshot) {
                      // if (snapshot.connectionState == ConnectionState.waiting) {
                      //   return const Center(child: LoadingProgressIndicator());
                      // }

                      if (snapshot.hasError) {
                        return Center(
                          child: Text(
                            'Error: ${snapshot.error}',
                            style: TextStyle(
                                fontFamily: GoogleFonts.poppins()
                                    .fontFamily), // Poppins
                          ),
                        );
                      }

                      if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                        return Center(
                          child: Text(
                            'No favorite turfs found',
                            style: CustomTextStyle.bodyMedium(context).copyWith(
                              color: Theme.of(context).colorScheme.onSurface,
                              fontFamily: GoogleFonts.poppins().fontFamily,
                            ),
                          ),
                        );
                      }

                      final turfs = snapshot.data!.docs;

                      return SizedBox(
                        height: MediaQuery.sizeOf(context).height * 0.35,
                        child: ListView.builder(
                          physics: const BouncingScrollPhysics(),
                          itemCount: turfs.length,
                          itemBuilder: (context, index) {
                            DocumentSnapshot turf = turfs[index];
                            TurfTemplate currentTurf =
                                TurfTemplate.fromFirestore(turf);
                            return Center(
                              child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 8),
                                  child: _TurfCard(
                                    currentTurf, currentMe!.email,
                                    // currentMe!.name
                                  )),
                            );
                          },
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }

  Widget _TurfCard(
    TurfTemplate currentTurf,
    String email,
    // String currentUserName
  ) {
    bool isliked = currentTurf.favTurfList.contains(email);
    FavouriteService favouriteService = FavouriteService();
    List<String> imageUrl = [];
    int currentImage = 0;
    if (currentTurf.selectedImages.isNotEmpty) {
      currentImage = imageUrl.indexOf(currentTurf.selectedImages[0]);
    }
    return GestureDetector(
      onTap: () {
        Get.to(() => UserTurfDetailScreen(
              turf: currentTurf,
              favourite: isliked,
              // currentUserName: currentUserName,
            ));
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12.0),
        child: Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            margin: const EdgeInsets.all(15),
            clipBehavior: Clip.antiAlias,
            child: Stack(children: [
              Column(
                children: [
                  Stack(
                    children: [
                      SizedBox(
                        height: 180,
                        child: currentTurf.selectedImages.isNotEmpty
                            ? CarouselSlider(
                                items: currentTurf.selectedImages.map((url) {
                                  return ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: Image.network(
                                      url,
                                      width: double.infinity,
                                      fit: BoxFit.cover,
                                    ),
                                  );
                                }).toList(),
                                options: CarouselOptions(
                                  height:
                                      MediaQuery.sizeOf(context).height * 0.30,
                                  enlargeCenterPage: false,
                                  autoPlay: true,
                                  aspectRatio: 16 / 9,
                                  autoPlayCurve: Curves.fastOutSlowIn,
                                  autoPlayAnimationDuration:
                                      const Duration(milliseconds: 300),
                                  viewportFraction: 1.0,
                                  onPageChanged: (index, reason) {
                                    setState(() {
                                      currentImage = index;
                                    });
                                  },
                                  pauseAutoPlayOnTouch: true,
                                ),
                              )
                            : Center(
                                child: Text(
                                  "No image right now",
                                  style: GoogleFonts.poppins(
                                    // Poppins
                                    color: Colors.grey[600],
                                  ),
                                ),
                              ),
                      ),
                      Positioned(
                        top: 124,
                        left: 0,
                        right: 0,
                        child: SizedBox(
                          height: 20,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: List.generate(3, (i) {
                                  int displayIndex;
                                  if (imageUrl.length <= 3) {
                                    displayIndex = i;
                                  } else if (currentImage == 0) {
                                    displayIndex = i;
                                  } else if (currentImage ==
                                      imageUrl.length - 1) {
                                    displayIndex = imageUrl.length - 3 + i;
                                  } else {
                                    displayIndex = currentImage - 1 + i;
                                  }

                                  bool isActive = displayIndex == currentImage;

                                  return Container(
                                    margin: const EdgeInsets.symmetric(
                                        horizontal: 4),
                                    width: isActive ? 10 : 6,
                                    height: 6,
                                    decoration: BoxDecoration(
                                      color: isActive
                                          ? Colors.white
                                          : Colors.green,
                                      borderRadius: BorderRadius.circular(3),
                                    ),
                                  );
                                }),
                              ),
                              const Positioned(
                                left: 16,
                                child: Icon(Icons.sports_soccer,
                                    size: 18, color: Colors.white),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 80),
                ],
              ),
              Positioned(
                top: 15,
                left: 15,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.grey.withOpacity(0.5),
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: Text(
                    "Bookable",
                    style: GoogleFonts.poppins(
                      // Poppins
                      fontWeight: FontWeight.w600, // Bolder
                      color: Colors.white,
                      fontSize: 11, // Slightly smaller
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 15,
                right: 15,
                child: CircleAvatar(
                  radius: 15,
                  backgroundColor: Colors.grey.withOpacity(0.5),
                  child: GestureDetector(
                      onTap: () {
                        isliked
                            ? {
                                favouriteService.updateDisFavTurf(
                                    currentMe!.email, currentTurf.docId.id)
                              }
                            : {
                                favouriteService.updateFavTurf(
                                    currentMe!.email, currentTurf.docId.id)
                              };
                      },
                      child: isliked
                          ? const Icon(
                              FluentIcons.heart_20_filled,
                              color: Colors.red,
                              size: 18,
                            )
                          : const Icon(
                              FluentIcons.heart_20_filled,
                              color: Colors.white,
                              size: 18,
                            )),
                ),
              ),
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceContainer,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.elliptical(
                          MediaQuery.of(context).size.width, 45.0),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 15),
                      Row(
                        children: [
                          Text(
                            currentTurf.name,
                            style: GoogleFonts.poppins(
                              // Poppins
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).colorScheme.onSurface,
                              fontSize: 16,
                            ),
                          ),
                          const Spacer(),
                          const Icon(Icons.star,
                              size: 13, color: Colors.yellowAccent),
                          Text(
                            "3.7",
                            style: GoogleFonts.poppins(
                              // Poppins
                              fontWeight: FontWeight.bold,
                              color: Colors.green,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            "(111)",
                            style: GoogleFonts.poppins(
                              // Poppins
                              color: Colors.green,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          Text(
                            // Add distance if available, else just location
                            currentTurf
                                .location, // Consider adding calculated distance here
                            style: GoogleFonts.poppins(
                              // Poppins
                              fontWeight: FontWeight.w500, // Medium weight
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withOpacity(0.8),
                              fontSize: 13,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const Spacer(),
                          Expanded(
                            child: Text(
                              '₹ ${currentTurf.pricePerHour} per person',
                              textAlign:
                                  TextAlign.right, // Align price to the right
                              style: GoogleFonts.poppins(
                                // Poppins
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurface
                                    .withOpacity(
                                        0.6), // Use primary color for price
                                fontWeight: FontWeight.bold,
                                fontSize: 11,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      Divider(
                          color: Theme.of(context).colorScheme.onSurface,
                          thickness: 1),
                      const SizedBox(height: 5),
                      Padding(
                        padding: const EdgeInsets.only(right: 10.0),
                        child: Row(
                          children: [
                            const Icon(Icons.local_offer,
                                size: 16, color: Colors.yellowAccent),
                            const SizedBox(width: 6),
                            Text(
                              "Upto 20% off",
                              style: GoogleFonts.poppins(
                                // Poppins
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurface
                                    .withOpacity(
                                        0.6), // Use primary color for price
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      )
                    ],
                  ),
                ),
              ),
            ])),
      ),
    );
  }
}
