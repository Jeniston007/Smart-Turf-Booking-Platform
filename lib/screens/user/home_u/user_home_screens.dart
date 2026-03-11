// ignore_for_file: avoid_print, use_build_context_synchronously

import 'package:turf/components/loading_progress_indicator.dart';
import 'package:turf/components/network_check/network_status_helper.dart';
import 'package:turf/components/network_check/network_widget.dart';
import 'package:turf/screens/admin/templates/turf_template.dart';
import 'package:turf/screens/admin/templates/user_template.dart';
import 'package:turf/screens/user/fav/favourite_service.dart';
import 'package:turf/screens/user/home_u/handlers/homescreen_truf_data_handler.dart';
import 'package:turf/screens/user/location_getting/service_handler/location_getting_service.dart';
import 'package:turf/screens/user/profile/user_profile_screen.dart';
import 'package:turf/screens/user/search/search_screen.dart';
import 'package:turf/screens/user/turf/user_turf_detail_screen.dart';
import 'package:turf/services/loading_service.dart';
import 'package:turf/services/ola_maps_service.dart';
import 'package:turf/theme/app_color.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:shimmer/shimmer.dart';
import 'dart:async';

class LocationCacheService {
  static final LocationCacheService _instance =
      LocationCacheService._internal();
  factory LocationCacheService() => _instance;
  LocationCacheService._internal();

  Position? _cachedUserPosition;
  String? _cachedDistrict;
  DateTime? _lastLocationFetchTime;

  static const Duration cacheDuration = Duration(minutes: 30);

  // SharedPreferences keys
  static const String _keyLatitude = 'cached_latitude';
  static const String _keyLongitude = 'cached_longitude';
  static const String _keyDistrict = 'cached_district';
  static const String _keyTimestamp = 'cached_timestamp';

  Position? get cachedUserPosition => _cachedUserPosition;
  String? get cachedDistrict => _cachedDistrict;

  bool get shouldFetchLocation {
    return _cachedUserPosition == null ||
        _lastLocationFetchTime == null ||
        DateTime.now().difference(_lastLocationFetchTime!) > cacheDuration;
  }

  // Load cached data from persistent storage
  Future<void> loadFromStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      final latitude = prefs.getDouble(_keyLatitude);
      final longitude = prefs.getDouble(_keyLongitude);
      final district = prefs.getString(_keyDistrict);
      final timestamp = prefs.getString(_keyTimestamp);

      if (latitude != null &&
          longitude != null &&
          district != null &&
          timestamp != null) {
        _cachedUserPosition = Position(
          latitude: latitude,
          longitude: longitude,
          timestamp: DateTime.parse(timestamp),
          accuracy: 0,
          altitude: 0,
          heading: 0,
          speed: 0,
          speedAccuracy: 0,
          altitudeAccuracy: 0,
          headingAccuracy: 0,
        );
        _cachedDistrict = district;
        _lastLocationFetchTime = DateTime.parse(timestamp);

        debugPrint('✅ Loaded location from storage: $district');
      }
    } catch (e) {
      debugPrint('⚠️ Error loading from storage: $e');
    }
  }

  Future<void> cacheLocation(Position position, String district) async {
    _cachedUserPosition = position;
    _cachedDistrict = district;
    _lastLocationFetchTime = DateTime.now();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(_keyLatitude, position.latitude);
      await prefs.setDouble(_keyLongitude, position.longitude);
      await prefs.setString(_keyDistrict, district);
      await prefs.setString(
          _keyTimestamp, _lastLocationFetchTime!.toIso8601String());

      debugPrint('💾 Saved location to storage: $district');
    } catch (e) {
      debugPrint('⚠️ Error saving to storage: $e');
    }
  }

  Future<void> clearCache() async {
    _cachedUserPosition = null;
    _cachedDistrict = null;
    _lastLocationFetchTime = null;

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_keyLatitude);
      await prefs.remove(_keyLongitude);
      await prefs.remove(_keyDistrict);
      await prefs.remove(_keyTimestamp);

      debugPrint('🗑️ Cleared location cache');
    } catch (e) {
      debugPrint('⚠️ Error clearing cache: $e');
    }
  }
}

class UserHomeScreens extends StatefulWidget {
  const UserHomeScreens({super.key});

  @override
  State<UserHomeScreens> createState() => _UserHomeScreensState();
}

class _UserHomeScreensState extends State<UserHomeScreens> {
  Map<String, dynamic>? userData;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  bool isloading = true;
  List<String> imageUrl = [];
  List<String> bannerImageUrl = [];
  String selectedGame = 'All Sports';
  final LocationCacheService _locationCache = LocationCacheService();

  final currentUser = FirebaseAuth.instance.currentUser!;
  int selectedSportIndex = -1; // -1 for "All Sports"
  Color mainContainerColor = const Color.fromARGB(255, 1, 1, 1);
  String? currentHeaderVideoUrl;
  VideoPlayerController? _headerVideoController;
  bool _isVideoLoading = false;

  List<TurfTemplate> popularTurf = [];

  Future<void> fetchTurfTemplates(int limit) async {
    QuerySnapshot querySnapshot = await FirebaseFirestore.instance
        .collection('Turfs')
        .where('city', isEqualTo: currentMe?.city)
        .limit(limit)
        .get();

    setState(() {
      popularTurf = querySnapshot.docs
          .map((doc) => TurfTemplate.fromFirestore(doc))
          .toList();
      for (TurfTemplate element in popularTurf) {
        if (element.selectedImages.isNotEmpty) {
          for (var i = 0; i < element.selectedImages.length; i++) {
            imageUrl.add(element.selectedImages[i]);
          }
        }
      }
    });
  }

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

  String district = "...";
  bool _gpsisLoading = true;

  // Check if it's the first time login
  Future<bool> isFirstTimeLogin() async {
    if (currentMe == null) return false;

    final userRef =
        FirebaseFirestore.instance.collection('Users').doc(currentMe!.userID);

    final doc = await userRef.get();
    final data = doc.data();

    return data?['isFirstLogin'] ?? true;
  }

  // Update first login status
  Future<void> updateFirstLoginStatus() async {
    if (currentMe == null) return;

    final userRef =
        FirebaseFirestore.instance.collection('Users').doc(currentMe!.userID);

    await userRef.update({'isFirstLogin': false});
  }

  // Show first time login popup
  void showFirstTimeLoginPopup(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          child: Container(
            width: MediaQuery.of(context).size.width * 0.85,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  const Color(0xFF6B1FB7).withOpacity(0.95),
                  const Color(0xFF8E2DE2).withOpacity(0.95),
                  const Color(0xFFB24BFF).withOpacity(0.95),
                ],
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF6B1FB7).withOpacity(0.5),
                  blurRadius: 30,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Stack(
              children: [
                // Decorative circles
                Positioned(
                  top: -30,
                  right: -30,
                  child: Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withOpacity(0.1),
                    ),
                  ),
                ),
                Positioned(
                  bottom: -20,
                  left: -20,
                  child: Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withOpacity(0.1),
                    ),
                  ),
                ),

                // Main content
                Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Animated coin icon
                      TweenAnimationBuilder(
                        duration: const Duration(milliseconds: 800),
                        tween: Tween<double>(begin: 0, end: 1),
                        builder: (context, double value, child) {
                          return Transform.scale(
                            scale: value,
                            child: Transform.rotate(
                              angle: value * 2 * 3.14159,
                              child: Container(
                                width: 100,
                                height: 100,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(0xFFFFD700)
                                          .withOpacity(0.6),
                                      blurRadius: 20,
                                      offset: const Offset(0, 5),
                                    ),
                                  ],
                                ),
                                child: ClipOval(
                                  child: Image.asset(
                                    'assets/svg/super coin.png',
                                    width: 10,
                                    height: 10,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),

                      const SizedBox(height: 24),

                      // Welcome text
                      Text(
                        'Welcome to turf!',
                        textAlign: TextAlign.center,
                        style: CustomTextStyle.headlineSmall(context).copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 24,
                          fontFamily: 'Poppins',
                        ),
                      ),

                      const SizedBox(height: 12),

                      // Subtitle
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.3),
                            width: 1,
                          ),
                        ),
                        child: Column(
                          children: [
                            Text(
                              'Your Login Credentials',
                              textAlign: TextAlign.center,
                              style:
                                  CustomTextStyle.titleMedium(context).copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                                fontSize: 16,
                                fontFamily: 'Poppins',
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'have been received!!!',
                              textAlign: TextAlign.center,
                              style:
                                  CustomTextStyle.bodyLarge(context).copyWith(
                                color: Colors.white.withOpacity(0.9),
                                fontSize: 14,
                                fontFamily: 'Poppins',
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 24),

                      // Message
                      // Text(
                      //   'Start exploring and booking your favorite turfs!',
                      //   textAlign: TextAlign.center,
                      //   style: CustomTextStyle.bodyMedium(context).copyWith(
                      //     color: Colors.white.withOpacity(0.85),
                      //     fontSize: 13,
                      //     fontFamily: 'Poppins',
                      //   ),
                      // ),

                      // const SizedBox(height: 28),

                      // Collect Credentials Button
                      GestureDetector(
                        onTap: () async {
                          await updateFirstLoginStatus();
                          Navigator.of(context).pop();
                        },
                        child: Container(
                          width: double.infinity,
                          height: 50,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [
                                Color(0xFFFFD700),
                                Color(0xFFFFA500),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFFFFD700).withOpacity(0.5),
                                blurRadius: 15,
                                offset: const Offset(0, 5),
                              ),
                            ],
                          ),
                          child: Center(
                            child: Text(
                              'Collect your Credentials',
                              style:
                                  CustomTextStyle.titleMedium(context).copyWith(
                                color: const Color.fromARGB(255, 255, 255, 255),
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                fontFamily: 'Poppins',
                              ),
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
        );
      },
    );
  }

  Widget _buildLocationLoadingAnimation() {
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        children: [
          // Use the LoadingProgressIndicator component
          const LoadingProgressIndicator(
            preferredSize: 80,
            minSize: 60,
          ),
          const SizedBox(height: 16),
          Column(
            children: [
              Text(
                'Finding your location',
                style: CustomTextStyle.titleMedium(context).copyWith(
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Getting your current district...',
                style: CustomTextStyle.bodySmall(context).copyWith(
                  color:
                      Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> fetchDistrict({bool forceRefresh = false}) async {
    debugPrint("Fetching district... forceRefresh: $forceRefresh");

    // Check cache first unless forced refresh
    if (!forceRefresh &&
        !_locationCache.shouldFetchLocation &&
        _locationCache.cachedDistrict != null) {
      debugPrint("✅ Using cached location data");
      if (mounted) {
        setState(() {
          district = _locationCache.cachedDistrict!;
          _gpsisLoading = false;
        });
      }

      turfManagerHomeController.updateCityFilter(district);
      return;
    }

    debugPrint("🔄 Fetching fresh location data...");

    // Show global loading overlay
    LoadingService().showLoading(message: 'Finding your current district...');

    // Set loading state for UI
    if (mounted) {
      setState(() {
        _gpsisLoading = true;
      });
    }

    try {
      LocationPermission permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.deniedForever) {
        LoadingService().hideLoading();
        if (mounted) {
          setState(() {
            _gpsisLoading = false;
          });
        }

        if (mounted) {
          showDialog(
            context: context,
            builder: (ctx) => AlertDialog(
              title: const Text("Permission Required"),
              content: const Text(
                  "Please enable location permission in app settings and restart app."),
              actions: [
                TextButton(
                  onPressed: () {
                    Geolocator.openAppSettings();
                    Navigator.pop(ctx);
                  },
                  child: const Text("Open Settings"),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text("Cancel"),
                ),
              ],
            ),
          );
        }
      } else {
        final locationService = GPSLocationService();
        final result = await locationService.getUserDistrictFromGPS(context);
        final userRef = FirebaseFirestore.instance
            .collection('Users')
            .doc(currentMe!.userID);

        // Update district value
        district = result ?? "Unable to fetch district.";

        // Get user's GPS location for distance-based sorting
        final userPosition = await turfManagerHomeController.getUserLocation();

        // Cache the location data only if we got valid results
        final isValidDistrict = result != null &&
            result != "Unable to fetch district." &&
            result.isNotEmpty;

        // Update Firestore and city filter (REMOVED DUPLICATE CODE)
        if ((forceRefresh || _locationCache.shouldFetchLocation) &&
            isValidDistrict) {
          userRef.update({'city': district});
          turfManagerHomeController.updateCityFilter(district);
          debugPrint("✅ Firestore update initiated for district: $district");
        } else {
          turfManagerHomeController.updateCityFilter(district);
        }

        // Update UI after async operations complete
        if (mounted) {
          setState(() {
            _gpsisLoading = false;
          });
        }

        debugPrint("📍 Final district value: $district");
      }
    } catch (e) {
      debugPrint("❌ Error fetching district: $e");
      if (mounted) {
        setState(() {
          _gpsisLoading = false;
        });
      }
    } finally {
      LoadingService().hideLoading();
    }
  }

  Future<void> refreshLocation() async {
    debugPrint("🔄 Manually refreshing location...");
    _locationCache.clearCache();
    await fetchDistrict(forceRefresh: true);
  }

  @override
  void initState() {
    super.initState();
    fetchUserData();

    // Initialize after frame is built to ensure context is available
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeApp();
    });
  }

  void _initializeApp() async {
    await _fetchUser();

    LoadingService().setContext(context);

    // Load cached location from storage FIRST
    await _locationCache.loadFromStorage();

    // Check if user has city data and if we need to fetch location
    final bool needsLocationFetch =
        (currentMe!.city.isEmpty || currentMe!.city == "")
            ? true
            : _locationCache.shouldFetchLocation;

    debugPrint(
        "🏠 Initializing app - needs location fetch: $needsLocationFetch");
    debugPrint("📦 Cached district: ${_locationCache.cachedDistrict}");
    debugPrint("👤 User's saved city: ${currentMe!.city}");

    if (needsLocationFetch) {
      await fetchDistrict();
    } else {
      // Use cached or existing data
      final cityToUse = _locationCache.cachedDistrict ?? currentMe!.city;
      debugPrint("✅ Using existing/cached city data: $cityToUse");

      if (mounted) {
        setState(() {
          district = cityToUse;
          _gpsisLoading = false;
        });
      }

      // Get fresh location in background for distance calculations
      debugPrint(
          "🔄 Getting fresh location in background for distance calculations...");
      try {
        await turfManagerHomeController.getUserLocation();
      } catch (e) {
        debugPrint('❌ Error getting user location: $e');
      }

      turfManagerHomeController.updateCityFilter(district);
    }

    // Check if it's first time login and show popup
    bool isFirstTime = await isFirstTimeLogin();
    if (isFirstTime && mounted) {
      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted) {
          showFirstTimeLoginPopup(context);
        }
      });
    }

    // Fetch other data
    fetchCities();
    fetchBannerImages();
    fetchHeaderVideoByCategory('Cricket');
    turfManagerHomeController.fetchAllTurfs();
    fetchTurfTemplates(5);

    if (mounted) {
      setState(() {
        isloading = false;
      });
    }
  }

  Widget _buildFullScreenLoading({String message = 'Loading...'}) {
    return Stack(
      children: [
        // Semi-transparent background
        Container(
          color: Colors.black.withOpacity(0.5),
        ),
        // Centered content
        Center(
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.3),
                  blurRadius: 20,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const LoadingProgressIndicator(
                  preferredSize: 80,
                  minSize: 60,
                ),
                const SizedBox(height: 16),
                Text(
                  message,
                  style: CustomTextStyle.bodyMedium(context).copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _headerVideoController?.pause();
    _headerVideoController?.dispose();
    super.dispose();
  }

  Future<void> fetchBannerImages() async {
    DocumentSnapshot doc = await FirebaseFirestore.instance
        .collection('Company')
        .doc('banner')
        .get();

    if (doc.exists && doc.data() != null) {
      List<dynamic> images = (doc.data() as Map<String, dynamic>)['images'];
      setState(() {
        bannerImageUrl = List<String>.from(images);
      });
    }
  }

  Future<void> fetchHeaderVideoByCategory(String category) async {
    setState(() {
      _isVideoLoading = true;
    });

    try {
      final querySnapshot = await FirebaseFirestore.instance
          .collection('header_videos')
          .where('category', isEqualTo: category)
          .limit(1)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        final videoUrl = querySnapshot.docs.first.data()['videoUrl'] as String;

        if (currentHeaderVideoUrl != videoUrl) {
          await _headerVideoController?.dispose();
          _headerVideoController = null;

          setState(() {
            currentHeaderVideoUrl = videoUrl;
          });

          _headerVideoController =
              VideoPlayerController.networkUrl(Uri.parse(videoUrl))
                ..setLooping(true)
                ..setVolume(0.0)
                ..initialize().then((_) {
                  if (mounted) {
                    setState(() {
                      _isVideoLoading = false;
                    });
                    _headerVideoController?.play();
                  }
                }).catchError((error) {
                  if (mounted) {
                    setState(() {
                      _isVideoLoading = false;
                    });
                  }
                  debugPrint('Video initialization error: $error');
                });
        } else {
          setState(() {
            _isVideoLoading = false;
          });
        }
      } else {
        await _headerVideoController?.dispose();
        _headerVideoController = null;
        setState(() {
          currentHeaderVideoUrl = null;
          _isVideoLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error fetching header video: $e');
      setState(() {
        currentHeaderVideoUrl = null;
        _isVideoLoading = false;
      });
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
          userData = querySnapshot.docs.first.data();
        });
      }
    }
  }

  TextEditingController searchController = TextEditingController();
  List<String> allCities = [];
  List<String> filteredCities = [];
  TurfManagerHomeController turfManagerHomeController =
      Get.put(TurfManagerHomeController());

  final OlaMapsService _olaMapsService = OlaMapsService();

  // --- ADDED: Sentence Case Helper Function ---
  String _toSentenceCase(String text) {
    if (text.isEmpty) return text;

    // Convert the first character to uppercase and the rest to lowercase
    final trimmed = text.trim();
    if (trimmed.isEmpty) return trimmed;
    return trimmed[0].toUpperCase() + trimmed.substring(1).toLowerCase();
  }

  String getDistanceString(TurfTemplate turf) {
    if (turf.latitude == null || turf.longitude == null) {
      return turf.location;
    }

    if (turfManagerHomeController.userPosition == null) {
      return turf.location;
    }

    final distance = _olaMapsService.calculateDistance(
      turfManagerHomeController.userPosition!.latitude,
      turfManagerHomeController.userPosition!.longitude,
      turf.latitude!,
      turf.longitude!,
    );

    final formattedDistance = _olaMapsService.formatDistance(distance);
    return '${turf.location} (~$formattedDistance)';
  }

  final List<Map<String, String>> gameList = [
    {'image': 'assets/sports/cricket.png', 'name': 'Cricket'},
    {'image': 'assets/sports/football.png', 'name': 'Football'},
    {'image': 'assets/sports/badminton.png', 'name': 'Badminton'},
    {'image': 'assets/sports/tennis.png', 'name': 'Tennis'},
    {'image': 'assets/sports/swimming.png', 'name': 'Swimming'},
  ];

  Future<List<TurfTemplate>> fetchTurfs() async {
    final querySnapshot =
        await FirebaseFirestore.instance.collection('Turfs').get();
    return querySnapshot.docs
        .map((doc) => TurfTemplate.fromFirestore(doc))
        .toList();
  }

  Future<void> fetchCities() async {
    try {
      DocumentSnapshot snapshot = await FirebaseFirestore.instance
          .collection('Company')
          .doc('city')
          .get();

      if (snapshot.exists) {
        List<dynamic> cities = snapshot['citys'] ?? [];
        setState(() {
          allCities = cities.map((city) => city.toString()).toList();
          filteredCities = List.from(allCities);
        });
      }
    } catch (e) {
      print("Error fetching cities: $e");
    }
  }

  void filterCities(String query) {
    setState(() {
      filteredCities = allCities
          .where((city) => city.toLowerCase().contains(query.toLowerCase()))
          .toList();
    });
  }

  Widget _buildVideoLoadingShimmer() {
    return Container(
      color: mainContainerColor,
      child: Shimmer.fromColors(
        baseColor: Colors.grey[800]!,
        highlightColor: Colors.grey[600]!,
        child: Stack(
          children: [
            // Shimmer background
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.grey[900]!,
                    Colors.grey[800]!,
                    Colors.grey[900]!,
                  ],
                ),
              ),
            ),
            // Play icon with pulse animation
            Center(
              child: Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withOpacity(0.2),
                  border: Border.all(
                    color: Colors.white.withOpacity(0.3),
                    width: 2,
                  ),
                ),
                child: Icon(
                  Icons.play_arrow_rounded,
                  size: 40,
                  color: Colors.white.withOpacity(0.6),
                ),
              ),
            ),
            // Loading text
            Positioned(
              bottom: 100,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.5),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            Colors.white.withOpacity(0.8),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Text(
                      //   'Loading video...',
                      //   style: CustomTextStyle.bodySmall(context).copyWith(
                      //     color: Colors.white.withOpacity(0.8),
                      //     fontFamily: 'Poppins',
                      //   ),
                      // ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> updateUsersCity(String selectedCity) async {
    final userRef =
        FirebaseFirestore.instance.collection("Users").doc(currentMe!.userID);

    // Apply capitalization before saving to Firestore and updating local state/cache
    final capitalizedCity = _toSentenceCase(selectedCity);

    setState(() {
      district = capitalizedCity;
    });

    // Save manually selected city to cache
    if (_locationCache.cachedUserPosition != null) {
      await _locationCache.cacheLocation(
          _locationCache.cachedUserPosition!, capitalizedCity);
      debugPrint("💾 Saved manually selected city to cache: $capitalizedCity");
    }

    turfManagerHomeController.updateCityFilter(capitalizedCity);
    await userRef.update({'city': capitalizedCity});
  }

  void showCitySelectionSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.95,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20.0),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20.0),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Container(
                          height: 48,
                          width: 48,
                          decoration: BoxDecoration(
                            color: const Color.fromARGB(255, 167, 62, 255),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.arrow_back,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Text(
                        'Select your Location',
                        style: CustomTextStyle.headlineSmall(context).copyWith(
                          color: Theme.of(context).colorScheme.onSurface,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  height: 56,
                  child: TextField(
                    controller: searchController,
                    style: CustomTextStyle.bodyMedium(context).copyWith(
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor:
                          Theme.of(context).colorScheme.surfaceContainerHigh,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                      hintText: "Search 'Erode'",
                      hintStyle: CustomTextStyle.bodyMedium(context).copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                      prefixIcon: Icon(
                        Icons.search,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                      // suffixIcon: Icon(
                      //   Icons.mic,
                      //   color: Theme.of(context).colorScheme.onSurfaceVariant,
                      // ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                    ),
                    onChanged: filterCities,
                  ),
                ),
                const SizedBox(height: 24),
                GestureDetector(
                  onTap: () async {
                    try {
                      await refreshLocation(); // Changed from fetchDistrict()
                      if (mounted) {
                        Navigator.pop(context);
                      }
                    } catch (e) {
                      Get.snackbar(
                          'Error', 'Failed to get current location: $e');
                    }
                  },
                  child: Container(
                    height: 56,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const SizedBox(width: 16),
                            Icon(
                              Icons.location_on,
                              color: Theme.of(context).colorScheme.onSurface,
                              size: 24,
                            ),
                            const SizedBox(width: 12),
                            Text(
                              'Use Current Location',
                              style:
                                  CustomTextStyle.titleMedium(context).copyWith(
                                color: Theme.of(context).colorScheme.onSurface,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        Padding(
                          padding: const EdgeInsets.only(right: 16.0),
                          child: Icon(
                            Icons.arrow_forward,
                            color: Theme.of(context).colorScheme.onSurface,
                            size: 24,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 32),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Available Cities',
                    style: CustomTextStyle.titleLarge(context).copyWith(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: filteredCities.isEmpty
                      ? Center(
                          child: Text(
                            'No cities found',
                            style: CustomTextStyle.bodyMedium(context).copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                          ),
                        )
                      : ListView.builder(
                          itemCount: filteredCities.length,
                          itemBuilder: (context, index) {
                            return InkWell(
                              onTap: () {
                                updateUsersCity(filteredCities[index]);
                                _fetchUser();
                                Navigator.pop(context);
                              },
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12.0),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.location_on,
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onSurface,
                                          size: 20,
                                        ),
                                        const SizedBox(width: 12),
                                        Text(
                                          _toSentenceCase(filteredCities[
                                              index]), // CAPITALIZED FOR DISPLAY
                                          style:
                                              CustomTextStyle.bodyLarge(context)
                                                  .copyWith(
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onSurface,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                                    Icon(
                                      Icons.arrow_forward,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface,
                                      size: 20,
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        );
      },
    );
  }

  Color getColorForSport(int index) {
    switch (index) {
      case -1: // All Sports
        return const Color.fromARGB(255, 1, 1, 1);
      case 0:
        return const Color.fromARGB(255, 101, 28, 174);
      case 1:
        return const Color.fromARGB(255, 28, 174, 43);
      case 2:
        return const Color.fromARGB(255, 57, 28, 174);
      case 3:
        return const Color.fromARGB(255, 219, 180, 24);
      case 4:
        return const Color.fromARGB(255, 3, 218, 251);
      default:
        return const Color.fromARGB(255, 1, 1, 1);
    }
  }

  Color getColorForSportSelected(int index) {
    switch (index) {
      case -1: // All Sports
        return const Color.fromARGB(255, 255, 87, 34); // Orange for all

      case 0:
        return const Color.fromARGB(255, 101, 28, 174);
      case 1:
        return const Color.fromARGB(255, 28, 174, 43);
      case 2:
        return const Color.fromARGB(255, 57, 28, 174);
      case 3:
        return const Color.fromARGB(255, 219, 180, 24);
      case 4:
        return const Color.fromARGB(255, 3, 218, 251);
      default:
        return const Color.fromARGB(255, 1, 1, 1);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Set context for LoadingService when build is called
    LoadingService().setContext(context);

    return StreamBuilder<ConnectivityResult>(
      stream: NetworkHelper.connectivityStream.map(
          (list) => list.isNotEmpty ? list.first : ConnectivityResult.none),
      builder: (context, connectivitySnapshot) {
        final isOnline = connectivitySnapshot.data != ConnectivityResult.none;

        if (!isOnline) {
          return _buildOfflineUI();
        }

        return _buildOnlineUI();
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
                  setState(() {
                    _fetchUser();
                    fetchTurfTemplates(5);
                  });
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOnlineUI() {
    return Scaffold(
      // backgroundColor: mainContainerColor,
      body: RefreshIndicator(
        onRefresh: () async {
          setState(() {
            _fetchUser();
            fetchTurfTemplates(5);
          });
        },
        child: currentMe == null
            ? const Center(
                child: LoadingProgressIndicator(),
              )
            : CustomScrollView(
                slivers: [
                  SliverPersistentHeader(
                    pinned: false,
                    floating: false,
                    delegate: _HeaderDelegate(
                      child: Container(
                        decoration: const BoxDecoration(
                          borderRadius: BorderRadius.only(
                              bottomLeft: Radius.circular(20),
                              bottomRight: Radius.circular(20)),
                        ),
                        child: ClipRRect(
                          borderRadius: const BorderRadius.only(
                              bottomLeft: Radius.circular(20),
                              bottomRight: Radius.circular(20)),
                          child: Stack(
                            children: [
                              if (_headerVideoController != null &&
                                  _headerVideoController!.value.isInitialized)
                                Positioned.fill(
                                  child: RepaintBoundary(
                                    child: OverflowBox(
                                      alignment: Alignment.center,
                                      child: FittedBox(
                                        fit: BoxFit.cover,
                                        child: SizedBox(
                                          width: _headerVideoController!
                                              .value.size.width,
                                          height: _headerVideoController!
                                              .value.size.height,
                                          child: VideoPlayer(
                                              _headerVideoController!),
                                        ),
                                      ),
                                    ),
                                  ),
                                )
                              else
                                Positioned.fill(
                                  child: _isVideoLoading
                                      ? _buildVideoLoadingShimmer()
                                      : Container(
                                          color: mainContainerColor,
                                        ),
                                ),
                              Positioned.fill(
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Colors.black.withOpacity(0.9),
                                        Colors.black.withOpacity(0.6),
                                        Colors.transparent,
                                      ],
                                      stops: const [0.0, 0.5, 1.0],
                                    ),
                                  ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(16.0),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const SizedBox(height: 30),
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'Hi, ${currentMe?.name ?? "User"}',
                                              style:
                                                  CustomTextStyle.headlineSmall(
                                                          context)
                                                      .copyWith(
                                                color: Colors.white,
                                                fontWeight: FontWeight.bold,
                                                fontFamily: 'Poppins',
                                                fontSize: 16,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            GestureDetector(
                                              onTap: _gpsisLoading
                                                  ? null
                                                  : () =>
                                                      showCitySelectionSheet(
                                                          context),
                                              child: Row(
                                                children: [
                                                  const Icon(
                                                    Icons.location_on,
                                                    color: Colors.white,
                                                    size: 16,
                                                  ),
                                                  const SizedBox(width: 4),
                                                  _gpsisLoading
                                                      ? SizedBox(
                                                          width: 20,
                                                          height: 20,
                                                          child:
                                                              CircularProgressIndicator(
                                                            strokeWidth: 2,
                                                            valueColor:
                                                                AlwaysStoppedAnimation<
                                                                        Color>(
                                                                    Colors
                                                                        .white),
                                                          ),
                                                        )
                                                      : Text(
                                                          _toSentenceCase(
                                                              district), // CAPITALIZED FOR DISPLAY
                                                          style: CustomTextStyle
                                                                  .bodyMedium(
                                                                      context)
                                                              .copyWith(
                                                            color: Colors.white,
                                                            fontSize: 12,
                                                            fontFamily:
                                                                'Poppins',
                                                          ),
                                                        ),
                                                  if (!_gpsisLoading)
                                                    const Icon(
                                                      Icons.keyboard_arrow_down,
                                                      color: Colors.white,
                                                      size: 20,
                                                    ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                        StreamBuilder<QuerySnapshot>(
                                          stream: FirebaseFirestore.instance
                                              .collection('Users')
                                              .where('uid',
                                                  isEqualTo: currentUser.uid)
                                              .limit(1)
                                              .snapshots(),
                                          builder: (context, snapshot) {
                                            String profilePicUrl = '';

                                            if (snapshot.hasData &&
                                                snapshot
                                                    .data!.docs.isNotEmpty) {
                                              final userData = snapshot
                                                      .data!.docs.first
                                                      .data()
                                                  as Map<String, dynamic>;
                                              profilePicUrl =
                                                  userData['profile_pic_Url'] ??
                                                      '';
                                            }

                                            return GestureDetector(
                                              onTap: () async {
                                                await Get.to(() =>
                                                    const UserProfileScreen());
                                                // Refresh user data when returning from profile screen
                                                await _fetchUser();
                                              },
                                              child: CircleAvatar(
                                                radius: 25,
                                                backgroundColor: Colors.white
                                                    .withOpacity(0.2),
                                                backgroundImage:
                                                    profilePicUrl.isNotEmpty
                                                        ? NetworkImage(
                                                            profilePicUrl)
                                                        : null,
                                                child: profilePicUrl.isEmpty
                                                    ? Icon(
                                                        FluentIcons
                                                            .person_28_filled,
                                                        color: Colors.white,
                                                        size: 28,
                                                      )
                                                    : null,
                                              ),
                                            );
                                          },
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 16),
                                    _AnimatedSearchBar(
                                      onTap: () {
                                        Get.to(() => const SearchScreen(
                                              isBackButton: true,
                                            ));
                                      },
                                    ),
                                    const SizedBox(height: 30),
                                    SingleChildScrollView(
                                      scrollDirection: Axis.horizontal,
                                      child: Row(
                                        children: [
                                          const SizedBox(width: 10),
                                          // All Sports Icon
                                          _buildGameIcon(
                                            context,
                                            'assets/svg/all_sports.svg',
                                            'All',
                                            selectedGame == 'All Sports',
                                            () {
                                              setState(() {
                                                selectedGame = 'All Sports';
                                                selectedSportIndex = -1;
                                                mainContainerColor =
                                                    const Color.fromARGB(
                                                        255, 1, 1, 1);
                                              });
                                              turfManagerHomeController
                                                  .updateTagFilter('');
                                              fetchHeaderVideoByCategory(
                                                  'Cricket'); // Default video
                                            },
                                            -1,
                                          ),
                                          _buildGameIcon(
                                            context,
                                            'assets/svg/cricket_bat.svg',
                                            'Cricket',
                                            selectedGame == 'Cricket',
                                            () {
                                              setState(() {
                                                selectedGame = 'Cricket';
                                                selectedSportIndex = 0;
                                                mainContainerColor =
                                                    getColorForSport(0);
                                              });
                                              turfManagerHomeController
                                                  .updateTagFilter('cricket');
                                              fetchHeaderVideoByCategory(
                                                  'Cricket');
                                            },
                                            0,
                                          ),
                                          _buildGameIcon(
                                            context,
                                            'assets/svg/football.svg',
                                            'Football',
                                            selectedGame == 'Football',
                                            () {
                                              setState(() {
                                                selectedGame = 'Football';
                                                selectedSportIndex = 1;
                                                mainContainerColor =
                                                    getColorForSport(1);
                                              });
                                              turfManagerHomeController
                                                  .updateTagFilter('football');
                                              fetchHeaderVideoByCategory(
                                                  'Football');
                                            },
                                            1,
                                          ),
                                          _buildGameIcon(
                                            context,
                                            'assets/svg/rocket.svg',
                                            'Badminton',
                                            selectedGame == 'Badminton',
                                            () {
                                              setState(() {
                                                selectedGame = 'Badminton';
                                                selectedSportIndex = 2;
                                                mainContainerColor =
                                                    getColorForSport(2);
                                              });
                                              turfManagerHomeController
                                                  .updateTagFilter('badminton');
                                              fetchHeaderVideoByCategory(
                                                  'Badminton');
                                            },
                                            2,
                                          ),
                                          _buildGameIcon(
                                            context,
                                            'assets/svg/SVGRepo_iconCarrier.svg',
                                            'Tennis',
                                            selectedGame == 'Tennis',
                                            () {
                                              setState(() {
                                                selectedGame = 'Tennis';
                                                selectedSportIndex = 3;
                                                mainContainerColor =
                                                    getColorForSport(3);
                                              });
                                              turfManagerHomeController
                                                  .updateTagFilter('tennis');
                                              fetchHeaderVideoByCategory(
                                                  'Tennis');
                                            },
                                            3,
                                          ),
                                          _buildGameIcon(
                                            context,
                                            'assets/svg/swimming.svg',
                                            'Swimming',
                                            selectedGame == 'Swimming',
                                            () {
                                              setState(() {
                                                selectedGame = 'Swimming';
                                                selectedSportIndex = 4;
                                                mainContainerColor =
                                                    getColorForSport(4);
                                              });
                                              turfManagerHomeController
                                                  .updateTagFilter('swimming');
                                              fetchHeaderVideoByCategory(
                                                  'Swimming');
                                            },
                                            4,
                                          ),
                                          const SizedBox(width: 10),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 20),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10.0),
                      child: Column(
                        children: [
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: Container(
                                  height: 2,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.centerLeft,
                                      end: Alignment.centerRight,
                                      colors: [
                                        Theme.of(context).brightness ==
                                                Brightness.dark
                                            ? const Color(0xFF000000)
                                            : const Color(0xFFFFFFFF),
                                        Theme.of(context).brightness ==
                                                Brightness.dark
                                            ? const Color(0xFFFFFFFF)
                                            : const Color(0xFF000000),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12.0),
                                child: Text(
                                  "Offers",
                                  style: CustomTextStyle.titleMedium(context)
                                      .copyWith(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onSurface,
                                          fontWeight: FontWeight.bold,
                                          fontFamily: 'Poppins',
                                          fontSize: 18),
                                ),
                              ),
                              Expanded(
                                child: Container(
                                  height: 2,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.centerRight,
                                      end: Alignment.centerLeft,
                                      colors: [
                                        Theme.of(context).brightness ==
                                                Brightness.dark
                                            ? const Color(0xFF000000)
                                            : const Color(0xFFFFFFFF),
                                        Theme.of(context).brightness ==
                                                Brightness.dark
                                            ? const Color(0xFFFFFFFF)
                                            : const Color(0xFF000000),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),
                          CarouselSlider(
                            items: bannerImageUrl.map((url) {
                              return Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(16),
                                  color: Theme.of(context)
                                      .colorScheme
                                      .surfaceContainerHighest,
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(16),
                                  child: Image.network(
                                    url,
                                    fit: BoxFit.fill,
                                    width: double.infinity,
                                    height: double.infinity,
                                    loadingBuilder:
                                        (context, child, loadingProgress) {
                                      if (loadingProgress == null) return child;
                                      return const LoadingProgressIndicator();
                                    },
                                    errorBuilder:
                                        (context, error, stackTrace) =>
                                            Container(
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(6),
                                        color: Theme.of(context)
                                            .colorScheme
                                            .surfaceContainerHighest,
                                      ),
                                      child: Center(
                                        child: Icon(
                                          Icons.image_not_supported_outlined,
                                          size: 28,
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onSurfaceVariant,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                            options: CarouselOptions(
                              height: 85.0,
                              enlargeCenterPage: false,
                              autoPlay: true,
                              autoPlayCurve: Curves.fastOutSlowIn,
                              autoPlayAnimationDuration:
                                  const Duration(milliseconds: 300),
                              viewportFraction: 1.0,
                              onPageChanged: (index, reason) {
                                setState(() {});
                              },
                              pauseAutoPlayOnTouch: true,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: Container(
                                  height: 2,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.centerLeft,
                                      end: Alignment.centerRight,
                                      colors: [
                                        Theme.of(context).brightness ==
                                                Brightness.dark
                                            ? const Color(0xFF000000)
                                            : const Color(0xFFFFFFFF),
                                        Theme.of(context).brightness ==
                                                Brightness.dark
                                            ? const Color(0xFFFFFFFF)
                                            : const Color(0xFF000000),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12.0),
                                child: Text(
                                  "Popular Turfs",
                                  style: CustomTextStyle.titleMedium(context)
                                      .copyWith(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onSurface,
                                          fontWeight: FontWeight.bold,
                                          fontFamily: 'Poppins',
                                          fontSize: 18),
                                ),
                              ),
                              Expanded(
                                child: Container(
                                  height: 2,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.centerRight,
                                      end: Alignment.centerLeft,
                                      colors: [
                                        Theme.of(context).brightness ==
                                                Brightness.dark
                                            ? const Color(0xFF000000)
                                            : const Color(0xFFFFFFFF),
                                        Theme.of(context).brightness ==
                                                Brightness.dark
                                            ? const Color(0xFFFFFFFF)
                                            : const Color(0xFF000000),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Obx(() {
                            if (turfManagerHomeController
                                .isTurfListLoading.value) {
                              return SizedBox(
                                height:
                                    MediaQuery.sizeOf(context).height * 0.20,
                                child: const Center(
                                  child: LoadingProgressIndicator(),
                                ),
                              );
                            }
                            if (turfManagerHomeController.turfList.isEmpty) {
                              return SizedBox(
                                height:
                                    MediaQuery.sizeOf(context).height * 0.20,
                                width: MediaQuery.sizeOf(context).width,
                                child: Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.center,
                                    children: [
                                      SizedBox(
                                        height: 60,
                                        width: 70,
                                        child: Image.asset(
                                          'assets/turf_not_found.png',
                                          fit: BoxFit.cover,
                                        ),
                                      ),
                                      Text(
                                        'No Turfs Found!',
                                        style:
                                            CustomTextStyle.bodyMedium(context)
                                                .copyWith(
                                          color: AppColors.gray,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }
                            return SizedBox(
                              height: MediaQuery.sizeOf(context).height * 0.30,
                              width: MediaQuery.sizeOf(context).width,
                              child: ListView.builder(
                                scrollDirection: Axis.horizontal,
                                itemCount:
                                    turfManagerHomeController.turfList.length,
                                itemBuilder: (context, index) {
                                  TurfTemplate turf =
                                      turfManagerHomeController.turfList[index];
                                  return SizedBox(
                                    width:
                                        MediaQuery.sizeOf(context).width * 0.75,
                                    child: popularTurfCard(
                                      turf,
                                      currentMe!.email,
                                    ),
                                  );
                                },
                              ),
                            );
                          }),
                          Row(
                            children: [
                              Expanded(
                                child: Container(
                                  height: 2,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.centerLeft,
                                      end: Alignment.centerRight,
                                      colors: [
                                        Theme.of(context).brightness ==
                                                Brightness.dark
                                            ? const Color(0xFF000000)
                                            : const Color(0xFFFFFFFF),
                                        Theme.of(context).brightness ==
                                                Brightness.dark
                                            ? const Color(0xFFFFFFFF)
                                            : const Color(0xFF000000),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12.0),
                                child: Text(
                                  "Available Turfs",
                                  style: CustomTextStyle.titleMedium(context)
                                      .copyWith(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onSurface,
                                          fontWeight: FontWeight.bold,
                                          fontFamily: 'Poppins',
                                          fontSize: 18),
                                ),
                              ),
                              Expanded(
                                child: Container(
                                  height: 2,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.centerRight,
                                      end: Alignment.centerLeft,
                                      colors: [
                                        Theme.of(context).brightness ==
                                                Brightness.dark
                                            ? const Color(0xFF000000)
                                            : const Color(0xFFFFFFFF),
                                        Theme.of(context).brightness ==
                                                Brightness.dark
                                            ? const Color(0xFFFFFFFF)
                                            : const Color(0xFF000000),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Obx(() {
                            if (turfManagerHomeController
                                .isTurfListLoading.value) {
                              return SizedBox(
                                height:
                                    MediaQuery.sizeOf(context).height * 0.20,
                                child: const Center(
                                  child: LoadingProgressIndicator(),
                                ),
                              );
                            }
                            if (turfManagerHomeController.turfList.isEmpty) {
                              return SizedBox(
                                height:
                                    MediaQuery.sizeOf(context).height * 0.20,
                                width: MediaQuery.sizeOf(context).width,
                                child: Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.center,
                                    children: [
                                      SizedBox(
                                        height: 60,
                                        width: 70,
                                        child: Image.asset(
                                          'assets/turf_not_found.png',
                                          fit: BoxFit.cover,
                                        ),
                                      ),
                                      Text(
                                        'No Turfs Found!',
                                        style:
                                            CustomTextStyle.bodyMedium(context)
                                                .copyWith(
                                          color: AppColors.gray,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }
                            return Column(
                              children: turfManagerHomeController.turfList
                                  .map((turf) {
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 12.0),
                                  child: SizedBox(
                                    width:
                                        MediaQuery.sizeOf(context).width * 0.9,
                                    child: popularTurfCard(
                                      turf,
                                      currentMe!.email,
                                    ),
                                  ),
                                );
                              }).toList(),
                            );
                          }),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildGameIcon(BuildContext context, dynamic icon, String label,
      bool isSelected, VoidCallback onTap, int sportIndex) {
    Color sportColor = getColorForSportSelected(sportIndex);

    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 70,
        child: Column(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOut,
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: const Color(0xFF2A2A2A),
                border: Border.all(
                  color: isSelected ? sportColor : const Color(0xFF2A2A2A),
                  width: 2,
                ),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: sportColor.withOpacity(1),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ]
                    : [],
                borderRadius: BorderRadius.circular(16),
              ),
              child: AnimatedScale(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeInOut,
                scale: isSelected ? 1.0 : 0.95,
                child: TweenAnimationBuilder<double>(
                  duration: const Duration(milliseconds: 400),
                  tween: Tween(begin: 0.0, end: isSelected ? 1.0 : 0.0),
                  curve: Curves.elasticOut,
                  builder: (context, value, child) {
                    return Transform.rotate(
                      angle: value * 0.1,
                      child: Transform.scale(
                        scale: 1.0 + (value * 0.05),
                        child: child,
                      ),
                    );
                  },
                  child: AnimatedRotation(
                    duration: const Duration(milliseconds: 500),
                    turns: isSelected ? 0.02 : 0.0,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 1000),
                      transitionBuilder:
                          (Widget child, Animation<double> animation) {
                        return FadeTransition(
                          opacity: animation,
                          child: ScaleTransition(
                            scale: animation,
                            child: child,
                          ),
                        );
                      },
                      child: icon is String
                          ? (icon.endsWith('.svg')
                              ? SvgPicture.asset(
                                  icon,
                                  key: ValueKey<String>(icon),
                                  width: 30,
                                  height: 30,
                                  colorFilter: const ColorFilter.mode(
                                    Color(0XFFFDFDFD),
                                    BlendMode.srcIn,
                                  ),
                                )
                              : Image.asset(
                                  icon,
                                  key: ValueKey<String>(icon),
                                  width: 30,
                                  height: 30,
                                  color: const Color(0XFFFDFDFD),
                                ))
                          : Icon(
                              icon as IconData,
                              key: ValueKey<IconData>(icon),
                              color: const Color(0XFFFDFDFD),
                              size: 30,
                            ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 2000),
              style: CustomTextStyle.bodySmall(context).copyWith(
                color: isSelected ? Colors.white : Colors.white54,
                fontSize: 11,
                fontWeight: FontWeight.w500,
                fontFamily: 'Poppins',
              ),
              child: Text(
                label,
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 20),
            Container(
              height: 2,
              width: 70,
              color: Colors.white.withOpacity(0.1),
              child: Stack(
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 1000),
                      curve: Curves.easeInOut,
                      height: 4,
                      width: isSelected ? 70 : 0,
                      decoration: BoxDecoration(
                        color: sportColor,
                        borderRadius: BorderRadius.circular(1),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget popularTurfCard(
    TurfTemplate currentTurf,
    String email,
  ) {
    return _PopularTurfCard(
      currentTurf: currentTurf,
      email: email,
    );
  }
}

class _PopularTurfCard extends StatefulWidget {
  final TurfTemplate currentTurf;
  final String email;

  const _PopularTurfCard({
    required this.currentTurf,
    required this.email,
  });

  @override
  State<_PopularTurfCard> createState() => _PopularTurfCardState();
}

class _PopularTurfCardState extends State<_PopularTurfCard> {
  late bool isliked;
  FavouriteService favouriteService = FavouriteService();
  final OlaMapsService _olaMapsService = OlaMapsService();
  TurfManagerHomeController turfManagerHomeController =
      Get.find<TurfManagerHomeController>();

  @override
  void initState() {
    super.initState();
    isliked = widget.currentTurf.favTurfList.contains(widget.email);
  }

  String getDistanceString(TurfTemplate turf) {
    if (turf.latitude == null || turf.longitude == null) {
      return turf.location;
    }

    if (turfManagerHomeController.userPosition == null) {
      return turf.location;
    }

    final distance = _olaMapsService.calculateDistance(
      turfManagerHomeController.userPosition!.latitude,
      turfManagerHomeController.userPosition!.longitude,
      turf.latitude!,
      turf.longitude!,
    );

    final formattedDistance = _olaMapsService.formatDistance(distance);
    return '${turf.location} (~$formattedDistance)';
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Get.to(() => UserTurfDetailScreen(
              turf: widget.currentTurf,
              favourite: isliked,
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
          child: Stack(
            children: [
              Column(
                children: [
                  Stack(
                    children: [
                      SizedBox(
                        height: 180,
                        child: (widget.currentTurf.selectedImages.isNotEmpty)
                            ? CarouselSlider(
                                items: widget.currentTurf.selectedImages
                                    .map((url) {
                                  return ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: Image.network(
                                      url,
                                      loadingBuilder:
                                          (context, child, loadingProgress) {
                                        if (loadingProgress == null) {
                                          return child;
                                        }
                                        return const LoadingProgressIndicator();
                                      },
                                      errorBuilder:
                                          (context, error, stackTrace) =>
                                              Container(
                                        decoration: BoxDecoration(
                                          borderRadius:
                                              BorderRadius.circular(6),
                                          color: Theme.of(context)
                                              .colorScheme
                                              .surfaceContainerHighest,
                                        ),
                                        child: Center(
                                          child: Icon(
                                            Icons.image_not_supported_outlined,
                                            size: 32,
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onSurfaceVariant,
                                          ),
                                        ),
                                      ),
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
                                  pauseAutoPlayOnTouch: true,
                                ),
                              )
                            : Center(
                                child: Text(
                                  "No image right now",
                                  style: CustomTextStyle.headlineSmall(context)
                                      .copyWith(
                                          color: Theme.of(context)
                                              .secondaryHeaderColor),
                                ),
                              ),
                      ),
                      const Positioned(
                        top: 115,
                        left: 0,
                        right: 230,
                        child: Icon(Icons.sports_soccer,
                            size: 18, color: Colors.white),
                      ),
                    ],
                  ),
                  const SizedBox(height: 60),
                ],
              ),
              Positioned(
                top: 10,
                left: 10,
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Theme.of(context)
                            .colorScheme
                            .primary
                            .withOpacity(0.8),
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: Text(
                        "Bookable",
                        style: CustomTextStyle.labelMedium(context).copyWith(
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    if (turfManagerHomeController.userPosition != null &&
                        widget.currentTurf.latitude != null &&
                        widget.currentTurf.longitude != null)
                      Padding(
                        padding: const EdgeInsets.only(left: 6),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Theme.of(context)
                                .colorScheme
                                .primary
                                .withOpacity(0.8),
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.location_on,
                                size: 14,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 2),
                              Text(
                                "${_olaMapsService.calculateDistance(
                                      turfManagerHomeController
                                          .userPosition!.latitude,
                                      turfManagerHomeController
                                          .userPosition!.longitude,
                                      widget.currentTurf.latitude!,
                                      widget.currentTurf.longitude!,
                                    ).toStringAsFixed(1)} km",
                                style: CustomTextStyle.labelMedium(context)
                                    .copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Positioned(
                top: 10,
                right: 10,
                child: GestureDetector(
                  onTap: () async {
                    // Get the current user from the parent widget context
                    final parentState = context
                        .findAncestorStateOfType<_UserHomeScreensState>();
                    if (parentState?.currentMe == null) {
                      Get.snackbar('Error', 'User not loaded yet');
                      return;
                    }

                    // Show loading state immediately
                    setState(() {
                      isliked = !isliked;
                    });

                    try {
                      if (isliked) {
                        await favouriteService.updateFavTurf(
                            parentState!.currentMe!.email,
                            widget.currentTurf.docId.id);
                        Get.snackbar(
                          'Success',
                          'Added to favorites',
                          snackPosition: SnackPosition.BOTTOM,
                          duration: const Duration(seconds: 2),
                        );
                      } else {
                        await favouriteService.updateDisFavTurf(
                            parentState!.currentMe!.email,
                            widget.currentTurf.docId.id);
                        Get.snackbar(
                          'Success',
                          'Removed from favorites',
                          snackPosition: SnackPosition.BOTTOM,
                          duration: const Duration(seconds: 2),
                        );
                      }

                      // Refresh the turf list to get updated favorite status
                      turfManagerHomeController.fetchAllTurfs();
                    } catch (e) {
                      // Revert state if there's an error
                      setState(() {
                        isliked = !isliked;
                      });
                      Get.snackbar(
                        'Error',
                        'Failed to update favorites: $e',
                        snackPosition: SnackPosition.BOTTOM,
                        duration: const Duration(seconds: 3),
                      );
                    }
                  },
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: Colors.grey.withOpacity(0.5),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        child: isliked
                            ? const Icon(
                                FluentIcons.heart_20_filled,
                                key: ValueKey('filled'),
                                color: Colors.red,
                                size: 18,
                              )
                            : const Icon(
                                FluentIcons.heart_20_filled,
                                key: ValueKey('outlined'),
                                color: Colors.white,
                                size: 18,
                              ),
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
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Text(
                            widget.currentTurf.name,
                            style: CustomTextStyle.labelLarge(context).copyWith(
                              color: Theme.of(context).colorScheme.onSurface,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '₹${widget.currentTurf.pricePerHour}',
                            style:
                                CustomTextStyle.labelMedium(context).copyWith(
                              color: Theme.of(context).colorScheme.onSurface,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        getDistanceString(widget.currentTurf),
                        style: CustomTextStyle.labelMedium(context).copyWith(
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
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
  bool isliked = false;
  FavouriteService favouriteService = FavouriteService();
  int currentImage = 0;
  List<String> imageUrl = [];

  @override
  void initState() {
    super.initState();
    isliked = widget.currentTurf.favTurfList.contains(widget.email);
  }

  Color primaryColorWithAlpha(BuildContext context) {
    final bool isDarkMode = Theme.of(context).brightness == Brightness.dark;
    return Theme.of(context)
        .colorScheme
        .primary
        .withAlpha(isDarkMode ? 20 : 10);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
        onTap: () {
          Get.to(() => UserTurfDetailScreen(
                turf: widget.currentTurf,
                favourite: isliked,
              ));
        },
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
                        child: ClipRect(
                          child: widget.currentTurf.selectedImages.isNotEmpty
                              ? CarouselSlider(
                                  items: widget.currentTurf.selectedImages
                                      .map((url) {
                                    return ClipRRect(
                                      borderRadius: BorderRadius.circular(12),
                                      child: Image.network(
                                        url,
                                        width: double.infinity,
                                        fit: BoxFit.cover,
                                        loadingBuilder:
                                            (context, child, loadingProgress) {
                                          if (loadingProgress == null)
                                            return child;

                                          return const LoadingProgressIndicator();
                                        },
                                        errorBuilder:
                                            (context, error, stackTrace) =>
                                                Container(
                                          decoration: BoxDecoration(
                                            borderRadius:
                                                BorderRadius.circular(6),
                                            color: Theme.of(context)
                                                .colorScheme
                                                .surfaceContainerHighest,
                                          ),
                                          child: Center(
                                            child: Icon(
                                              Icons
                                                  .image_not_supported_outlined,
                                              size: 32,
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .onSurfaceVariant,
                                            ),
                                          ),
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                  options: CarouselOptions(
                                    height: MediaQuery.sizeOf(context).height *
                                        0.30,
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
                                      color: Colors.grey[600],
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                        ),
                      ),
                      Positioned(
                        top: 106,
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
                              Positioned(
                                left: 16,
                                child: Icon(
                                  Icons.sports_soccer,
                                  size: 18,
                                  color:
                                      Theme.of(context).colorScheme.onSurface,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 60),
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
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                      fontSize: 11,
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
                      onTap: () async {
                        setState(() {
                          isliked = !isliked;
                        });
                        isliked
                            ? {
                                await favouriteService.updateFavTurf(
                                    widget.email, widget.currentTurf.docId.id)
                              }
                            : {
                                await favouriteService.updateDisFavTurf(
                                    widget.email, widget.currentTurf.docId.id)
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
                            widget.currentTurf.name,
                            style: GoogleFonts.poppins(
                              color: Theme.of(context).colorScheme.onSurface,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                          const Spacer(),
                          const Icon(Icons.star,
                              size: 13, color: Colors.yellowAccent),
                          Text(
                            "3.7",
                            style: GoogleFonts.poppins(
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).colorScheme.onSurface,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            "(111)",
                            style: GoogleFonts.poppins(
                              color: Theme.of(context).colorScheme.onSurface,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          Text(
                            "Mission Road ( ~1.1 Kms)",
                            style: GoogleFonts.poppins(
                              color: Theme.of(context).colorScheme.onSurface,
                              fontSize: 12,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '₹ ${widget.currentTurf.pricePerHour} per person',
                            textAlign: TextAlign.right,
                            // Apply Poppins font
                            style: GoogleFonts.poppins(
                              color: Theme.of(context).colorScheme.primary,
                              fontWeight: FontWeight.bold,
                              fontSize: 11,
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
                              style:
                                  CustomTextStyle.labelMedium(context).copyWith(
                                fontWeight: FontWeight.bold,
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                          ],
                        ),
                      )
                    ],
                  ),
                ),
              ),
            ])));
  }
}

class _AnimatedSearchBar extends StatefulWidget {
  final VoidCallback onTap;

  const _AnimatedSearchBar({
    required this.onTap,
  });

  @override
  State<_AnimatedSearchBar> createState() => _AnimatedSearchBarState();
}

class _AnimatedSearchBarState extends State<_AnimatedSearchBar>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  final List<String> _turfNames = [
    'Akshara turfs',
    'Game Changer turf',
    'Green fields',
    'Champions ground',
    'Victory turf',
    'Elite sports club',
    'Mega sports zone',
    'Power play arena',
  ];

  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );

    _animation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOutCubic),
    );

    _startAnimation();
  }

  void _startAnimation() async {
    await Future.delayed(const Duration(seconds: 2));
    while (mounted) {
      await _controller.forward();
      if (mounted) {
        setState(() {
          _currentIndex = (_currentIndex + 1) % _turfNames.length;
        });
        _controller.reset();
      }
      await Future.delayed(const Duration(seconds: 2));
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      child: Container(
        height: 45,
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.15),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: Colors.white.withOpacity(0.2),
            width: 1,
          ),
        ),
        child: Row(
          children: [
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 8),
              child: Icon(
                Icons.search,
                color: Colors.white,
                size: 24,
              ),
            ),
            Expanded(
              child: Row(
                children: [
                  Text(
                    'Search ',
                    style: CustomTextStyle.bodyMedium(context).copyWith(
                      color: Colors.white.withOpacity(0.8),
                      fontSize: 18,
                      fontWeight: FontWeight.w500,
                      fontFamily: 'Poppins',
                    ),
                  ),
                  Expanded(
                    child: ClipRect(
                      child: SizedBox(
                        height: 24,
                        child: AnimatedBuilder(
                          animation: _animation,
                          builder: (context, child) {
                            final nextIndex =
                                (_currentIndex + 1) % _turfNames.length;
                            return Stack(
                              alignment: Alignment.centerLeft,
                              children: [
                                Transform.translate(
                                  offset: Offset(0, -_animation.value * 28),
                                  child: Opacity(
                                    opacity:
                                        (1 - _animation.value).clamp(0.0, 1.0),
                                    child: SizedBox(
                                      height: 24,
                                      child: Text(
                                        '"${_turfNames[_currentIndex]}"',
                                        style:
                                            CustomTextStyle.bodyMedium(context)
                                                .copyWith(
                                          color: Colors.white.withOpacity(0.8),
                                          fontSize: 16,
                                          fontFamily: 'Poppins',
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ),
                                ),
                                Transform.translate(
                                  offset:
                                      Offset(0, (1 - _animation.value) * 28),
                                  child: Opacity(
                                    opacity: _animation.value.clamp(0.0, 1.0),
                                    child: SizedBox(
                                      height: 24,
                                      child: Text(
                                        '"${_turfNames[nextIndex]}"',
                                        style:
                                            CustomTextStyle.bodyMedium(context)
                                                .copyWith(
                                          color: Colors.white.withOpacity(0.8),
                                          fontSize: 16,
                                          fontFamily: 'Poppins',
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            );
                          },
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
    );
  }
}

class _HeaderDelegate extends SliverPersistentHeaderDelegate {
  final Widget child;

  _HeaderDelegate({required this.child});

  @override
  double get minExtent => 420;

  @override
  double get maxExtent => 420;

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    return SizedBox.expand(child: child);
  }

  @override
  bool shouldRebuild(_HeaderDelegate oldDelegate) => true;
}
