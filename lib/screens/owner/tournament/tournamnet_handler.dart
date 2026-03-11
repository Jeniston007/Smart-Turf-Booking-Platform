import 'package:turf/screens/admin/2turf_management/tabs/tornoment/templated_tour/tournoment_temp.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';

class OwnerEventFilterHandlerController extends GetxController {
  final String turfId;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  var tournaments = <Tournament>[].obs;
  var filteredTournaments = <Tournament>[].obs;
  var selectedFilter = "All".obs;
  var isLoading = false.obs;

  OwnerEventFilterHandlerController({required this.turfId});

  @override
  void onInit() {
    fetchTournaments();
    super.onInit();
  }

  Future<void> fetchTournaments() async {
    try {
      isLoading.value = true;

      // Query tournaments that match the turfId
      var snapshot = await _firestore
          .collection('Tournaments')
          .where('turf_id', isEqualTo: turfId)
          .get();

      var fetchedTournaments = snapshot.docs.map((doc) {
        return Tournament.fromMap(doc.data(), doc.id);
      }).toList();

      tournaments.assignAll(fetchedTournaments);
      applyFilter("All");
    } catch (e) {
      Get.snackbar("Error", "Failed to load tournaments: $e");
    } finally {
      isLoading.value = false;
    }
  }

  void applyFilter(String filter) {
    selectedFilter.value = filter;
    isLoading.value = true;

    Future.delayed(const Duration(milliseconds: 300), () {
      if (filter == "All") {
        filteredTournaments.assignAll(tournaments);
      } else if (filter == "Upcoming") {
        filteredTournaments.assignAll(
            tournaments.where((t) => !t.isstarted && !t.isended).toList());
      } else if (filter == "Ongoing") {
        filteredTournaments.assignAll(
            tournaments.where((t) => t.isstarted && !t.isended).toList());
      } else if (filter == "Ended") {
        filteredTournaments.assignAll(
            tournaments.where((t) => t.isstarted && t.isended).toList());
      }
      isLoading.value = false;
    });
  }
}
