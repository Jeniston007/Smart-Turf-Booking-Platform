import 'package:turf/screens/admin/2turf_management/tabs/tornoment/templated_tour/tournoment_temp.dart';
import 'package:turf/screens/admin/templates/turf_template.dart';
import 'package:turf/screens/admin/templates/user_template.dart';
import 'package:turf/services/proximity_search_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';

class AppSearchController extends GetxController {
  final currentUser = FirebaseAuth.instance.currentUser!;
  final ProximitySearchService _proximityService = ProximitySearchService();

  RxList<String> imageUrl = <String>[].obs;
  RxList<TurfTemplate> popularTurf = <TurfTemplate>[].obs;
  RxList<TurfWithDistance> turfsWithDistance = <TurfWithDistance>[].obs;
  RxBool isLoading = true.obs;
  RxBool isLoadingLocation = false.obs;
  RxString searchQuery = ''.obs;
  Rx<UUser?> currentMe = Rx<UUser?>(null);
  RxList<Tournament> tournaments = <Tournament>[].obs;
  TextEditingController searchController = TextEditingController();

  // Location-based filtering
  Rx<Position?> userPosition = Rx<Position?>(null);
  RxString selectedDistanceFilter =
      'all'.obs; // 'all', 'nearby', 'medium', 'far'
  RxDouble maxDistanceKm = 30.0.obs; // Default max distance
  RxBool useProximitySearch = false.obs;

  final RxInt currentIndex = 0.obs;
  final RxList<bool> isHoverList = [false, false].obs;

  final List<String> imageUrls = [
    'https://i.pinimg.com/originals/f0/68/17/f06817a3672704b4e429821ea0b0e929.jpg',
    'https://5.imimg.com/data5/LC/IL/MY-14051731/football-turf-1000x1000.jpg',
  ];

  void changeTab(int index) {
    currentIndex.value = index;
    clearSearchField();
  }

  void clearSearchField() {
    searchController.clear();
    searchQuery.value = '';
  }

  @override
  void dispose() {
    super.dispose();
    searchController.dispose();
  }

  @override
  void onInit() {
    super.onInit();
    searchQuery.value = '';
    _fetchUser().then((_) {
      fetchTurfTemplates();
      fetchTournaments();
    }).whenComplete(() {
      isLoading.value = false;
    });
  }

  @override
  void onReady() {
    super.onReady();
    searchQuery.value = '';
    searchController.clear();
  }

  Future<void> _fetchUser() async {
    final userRef = await FirebaseFirestore.instance
        .collection('Users')
        .where('uid', isEqualTo: currentUser.uid)
        .limit(1)
        .get();
    if (userRef.docs.isNotEmpty) {
      currentMe.value =
          userRef.docs.map((value) => UUser.fromFirestore(value)).toList()[0];
    }
  }

  Future<void> fetchTurfTemplates() async {
    if (currentMe.value == null) {
      isLoading.value = false;
      return;
    }
    QuerySnapshot querySnapshot =
        await FirebaseFirestore.instance.collection('Turfs').get();

    popularTurf.value = querySnapshot.docs
        .map((doc) => TurfTemplate.fromFirestore(doc))
        .toList();
    imageUrl.clear();
    for (TurfTemplate element in popularTurf) {
      if (element.selectedImages.isNotEmpty) {
        for (var image in element.selectedImages) {
          if (image is String) {
            imageUrl.add(image);
          } else {
            if (kDebugMode) {
              print(
                  'Warning: Non-string element found in selectedImages: $image');
            }
          }
        }
      }
    }
  }

  Future<void> fetchTournaments() async {
    try {
      isLoading.value = true; // ✅ Show Loader

      var snapshot =
          await FirebaseFirestore.instance.collection('Tournaments').get();
      var fetchedTournaments = snapshot.docs.map((doc) {
        return Tournament.fromMap(doc.data(), doc.id);
      }).toList();
      tournaments.value = fetchedTournaments;
    } catch (e) {
      Get.snackbar("Error", "Failed to load tournaments: $e");
    } finally {
      isLoading.value = false; // ✅ Hide Loader
    }
  }

  void onSearchQueryChanged(String value) {
    searchQuery.value = value;
  }

  /// Get user's current location
  Future<void> getUserLocation() async {
    try {
      isLoadingLocation.value = true;

      // Check permission
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          Get.snackbar('Permission Denied',
              'Location permission is required for proximity search');
          isLoadingLocation.value = false;
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        Get.snackbar(
          'Permission Required',
          'Please enable location permission from settings',
          duration: const Duration(seconds: 3),
        );
        isLoadingLocation.value = false;
        return;
      }

      // Get position
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      userPosition.value = position;
      useProximitySearch.value = true;

      // Apply proximity filtering
      await applyProximityFilter();
    } catch (e) {
      debugPrint('Error getting location: $e');
      Get.snackbar('Error', 'Failed to get your location');
    } finally {
      isLoadingLocation.value = false;
    }
  }

  /// Apply proximity-based filtering to turfs
  Future<void> applyProximityFilter() async {
    if (userPosition.value == null || popularTurf.isEmpty) {
      turfsWithDistance.value = [];
      return;
    }

    try {
      isLoading.value = true;

      // Determine distance categories to include
      List<String>? categories;
      if (selectedDistanceFilter.value != 'all') {
        categories = [selectedDistanceFilter.value];
      }

      // Filter and sort turfs by proximity
      final filtered = await _proximityService.filterTurfsByProximity(
        turfs: popularTurf,
        userLat: userPosition.value!.latitude,
        userLng: userPosition.value!.longitude,
        maxDistanceKm: maxDistanceKm.value,
        distanceCategories: categories,
      );

      turfsWithDistance.value = filtered;

      debugPrint('Filtered ${filtered.length} turfs by proximity');
    } catch (e) {
      debugPrint('Error applying proximity filter: $e');
    } finally {
      isLoading.value = false;
    }
  }

  /// Change distance filter
  void changeDistanceFilter(String filter) {
    selectedDistanceFilter.value = filter;
    if (useProximitySearch.value) {
      applyProximityFilter();
    }
  }

  /// Toggle proximity search on/off
  Future<void> toggleProximitySearch() async {
    if (!useProximitySearch.value) {
      await getUserLocation();
    } else {
      useProximitySearch.value = false;
      turfsWithDistance.clear();
    }
  }

  /// Update max distance filter
  void updateMaxDistance(double distance) {
    maxDistanceKm.value = distance;
    if (useProximitySearch.value) {
      applyProximityFilter();
    }
  }

  /// Get filtered turfs (with or without proximity)
  List<TurfTemplate> get filteredTurfs {
    if (useProximitySearch.value && turfsWithDistance.isNotEmpty) {
      return turfsWithDistance.map((t) => t.turf).toList();
    }
    return popularTurf;
  }

  /// Get statistics about turf distribution
  Map<String, dynamic> get turfDistributionStats {
    if (turfsWithDistance.isEmpty) return {};
    return _proximityService.getTurfDistributionStats(turfsWithDistance);
  }
}
