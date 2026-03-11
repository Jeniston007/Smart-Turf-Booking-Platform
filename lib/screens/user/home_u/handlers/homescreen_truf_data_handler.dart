import 'package:turf/screens/admin/templates/turf_template.dart';
import 'package:turf/services/proximity_search_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';

class TurfManagerHomeController extends GetxController {
  final RxString tagFilter = ''.obs; // Changed from 'Cricket' to empty
  final RxString cityfilter = ''.obs;

  final RxList<TurfTemplate> turfList = <TurfTemplate>[].obs;
  final List<TurfTemplate> allTurfs = <TurfTemplate>[]; // master list

  final ProximitySearchService _proximityService = ProximitySearchService();
  Position? userPosition;

  // New state variables for loading
  final RxBool isTurfListLoading = true.obs;
  final RxBool isInitialCitySet = false.obs;

  // Fetch all turfs initially
  Future<void> fetchAllTurfs() async {
    try {
      final snapshot =
          await FirebaseFirestore.instance.collection('Turfs').get();

      allTurfs.clear();
      allTurfs.addAll(
        snapshot.docs.map((doc) => TurfTemplate.fromFirestore(doc)).toList(),
      );

      // Apply initial filter
      applyFilters();
    } catch (e) {
      print("Error fetching all turfs: $e");
    }
  }

  // Get user's current location
  Future<void> getUserLocation() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.deniedForever ||
          permission == LocationPermission.denied) {
        print("Location permission denied");
        return;
      }

      userPosition = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      // Re-apply filters with location-based sorting
      applyFilters();
    } catch (e) {
      print("Error getting location: $e");
    }
  }

  // Apply local filtering based on both tag and city, then sort by distance
  void applyFilters() async {
    // Guard Clause:
    // Don't filter, sort, or update the list until the city is set.
    // isTurfListLoading will remain true until updateCityFilter is called.
    if (!isInitialCitySet.value) {
      return;
    }

    final tagFilterValue = tagFilter.value;
    final cityFilterValue = cityfilter.value;

    var filteredTurfs = allTurfs.where((turf) {
      // Check sport filter - case-sensitive exact match (since data is now standardized)
      bool sportMatch = true;
      if (tagFilterValue.isNotEmpty) {
        final sports = turf.availableSports.map((s) => s.trim());
        sportMatch = sports.contains(tagFilterValue);
      }

      // Check city filter - case insensitive exact match
      bool cityMatch = true;
      if (cityFilterValue.isNotEmpty) {
        cityMatch = turf.city.toLowerCase().trim() ==
            cityFilterValue.toLowerCase().trim();
      }

      return sportMatch && cityMatch;
    }).toList();

    // Sort by proximity if user location is available
    if (userPosition != null) {
      try {
        final turfsWithDistance =
            await _proximityService.filterTurfsByProximity(
          turfs: filteredTurfs,
          userLat: userPosition!.latitude,
          userLng: userPosition!.longitude,
        );

        // Update list with sorted turfs (closest first)
        turfList.value = turfsWithDistance.map((t) => t.turf).toList();
      } catch (e) {
        print("Error sorting by proximity: $e");
        turfList.value = filteredTurfs;
      }
    } else {
      turfList.value = filteredTurfs;
    }

    // Set loading to false *after* the list is updated
    isTurfListLoading.value = false;
  }

  // Update tag filter and re-filter locally
  void updateTagFilter(String newFilter) {
    isTurfListLoading.value = true;
    tagFilter.value = newFilter;
    applyFilters();
  }

  // Update city filter and re-filter locally
  void updateCityFilter(String newFilter) {
    isTurfListLoading.value = true;
    cityfilter.value = newFilter;

    // This is the first time we set the city, so we can now unlock
    // the applyFilters method.
    if (!isInitialCitySet.value) {
      isInitialCitySet.value = true;
    }

    applyFilters();
  }

  // Clear all filters
  void clearFilters() {
    isTurfListLoading.value = true;
    tagFilter.value = '';
    cityfilter.value = '';
    applyFilters();
  }

  @override
  void onInit() {
    super.onInit();
    isTurfListLoading.value = true; // Ensure we start in a loading state
    fetchAllTurfs();
    getUserLocation(); // Fetch user location for proximity sorting
  }
}
