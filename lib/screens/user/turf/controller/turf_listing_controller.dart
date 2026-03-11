import 'package:turf/screens/admin/templates/turf_template.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

class DropDownController extends GetxController {
  RxString dropdownValue = ''.obs;
  RxList<String> dropDownOption = <String>[].obs;
  RxMap<String, String> selectedDropdowns = <String, String>{}.obs;

  void setOptions(List<String> options) {
    dropDownOption.value = options;
  }

  void setValue(String value) {
    dropdownValue.value = value;
  }
}

class TurfListingController extends GetxController {
  final DropDownController controller = Get.put(DropDownController());
  RxList<TurfTemplate> popularTurf = <TurfTemplate>[].obs;
  RxList<String> imageUrl = <String>[].obs;
  RxBool isLoading = true.obs;
  // Add this private field to your controller to keep all turfs:
  List<TurfTemplate>? _allTurfs;
  RxList<String> turfplaces = <String>['none'].obs;
  RxList<String> turfSports = <String>['none'].obs;

  final currentUser = FirebaseAuth.instance.currentUser!;

  @override
  void onInit() {
    super.onInit();

    fetchTurfTemplates().whenComplete(() {
      isLoading.value = false;
    });
  }

  void filterTurfs() {
    final sports =
        Get.find<DropDownController>(tag: 'sports').dropdownValue.value;
    final price =
        Get.find<DropDownController>(tag: 'price').dropdownValue.value;
    final place =
        Get.find<DropDownController>(tag: 'place').dropdownValue.value;

    _allTurfs ??= List<TurfTemplate>.from(popularTurf);

    // Filter logic
    List<TurfTemplate> filtered = _allTurfs!.where((turf) {
      final matchesSport =
          sports.isEmpty || turf.availableSports.contains(sports);
      final matchesPlace = place.isEmpty || turf.city == place;
      return matchesSport && matchesPlace;
    }).toList();

    // Sorting logic for price
    if (price == 'Low to High') {
      filtered.sort((a, b) =>
          double.parse(a.pricePerHour).compareTo(double.parse(b.pricePerHour)));
    } else if (price == 'High to Low') {
      filtered.sort((a, b) =>
          double.parse(b.pricePerHour).compareTo(double.parse(a.pricePerHour)));
    }

    popularTurf.value = filtered;
  }

  Future<void> fetchTurfTemplates() async {
    QuerySnapshot querySnapshot =
        await FirebaseFirestore.instance.collection('Turfs').get();

    popularTurf.value = querySnapshot.docs
        .map((doc) => TurfTemplate.fromFirestore(doc))
        .toList();
    _allTurfs = List<TurfTemplate>.from(popularTurf);

    // Fetch unique places
    turfplaces.addAll(querySnapshot.docs
        .map((place) => place.get('city') as String)
        .toSet()
        .toList());
    turfplaces.value = turfplaces.reversed.toList();

    // Fetch unique sports from all turfs
    final Set<String> allSports = {};
    for (final turf in popularTurf) {
      allSports.addAll(turf.availableSports);
    }
    turfSports.addAll(allSports.toList());
    turfSports.value = turfSports.reversed.toList();

    print('$turfplaces /n $turfSports');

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
}
