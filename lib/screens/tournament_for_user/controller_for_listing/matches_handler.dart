import 'package:turf/screens/admin/2turf_management/tabs/tornoment/templated_tour/match_templdate.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';

class MatchController extends GetxController {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final String tournamentId;

  // RxLists to store different match categories
  RxList<MatchTemplate> allMatches = <MatchTemplate>[].obs;
  RxList<MatchTemplate> filteredMatches = <MatchTemplate>[].obs;

  // Currently selected filter
  RxString selectedFilter = 'Live'.obs;

  // Loading indicator
  RxBool isLoading = false.obs;

  // Constructor to receive tournamentId
  MatchController(this.tournamentId);

  @override
  void onInit() {
    super.onInit();
    fetchAllMatches(); // Fetch all matches for the tournament
  }

  // Fetch all matches from the subcollection inside tournament
  void fetchAllMatches() async {
    try {
      isLoading.value = true;

      var snapshot = await _firestore
          .collection('Tournaments')
          .doc(tournamentId)
          .collection('Matches')
          .get();

      List<MatchTemplate> fetchedMatches = snapshot.docs
          .map(
            (doc) => MatchTemplate.fromMap(doc.data(), doc.id),
          )
          .toList();

      allMatches.assignAll(fetchedMatches);
      filterMatches(selectedFilter.value); // Apply initial filter
    } catch (e) {
      print("Error fetching matches: $e");
    } finally {
      isLoading.value = false;
    }
  }

  // 🔹 Apply filter based on selected option
  void filterMatches(String filterType) {
    selectedFilter.value = filterType;
    isLoading.value = true; // Show loader during filter change

    switch (filterType) {
      case 'Live':
        filteredMatches.assignAll(
            allMatches.where((m) => m.isStarted && !m.isEnded).toList());
        break;
      case 'Ended':
        filteredMatches.assignAll(
            allMatches.where((m) => m.isStarted && m.isEnded).toList());
        break;
      case 'Upcoming':
        filteredMatches.assignAll(
            allMatches.where((m) => !m.isStarted && !m.isEnded).toList());
        break;
      default:
        filteredMatches.assignAll(allMatches); // Show all matches
    }

    isLoading.value = false; // Hide loader after applying filter
  }
}
