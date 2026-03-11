import 'package:turf/screens/admin/2turf_management/tabs/tornoment/templated_tour/tournoment_temp.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';

class MyEventListingController extends GetxController {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  var userTournaments = <Tournament>[].obs;
  var selectedFilter = "My Teams".obs;
  var isLoading = false.obs;

  final String userId;
  final String userEmail;

  MyEventListingController({required this.userId, required this.userEmail});

  @override
  void onInit() {
    fetchUserTournaments();
    super.onInit();
  }

  Future<void> fetchUserTournaments() async {
    try {
      isLoading.value = true;
      userTournaments.clear();

      if (selectedFilter.value == "My Teams") {
        await fetchMyTeamsTournaments();
      } else {
        await fetchMeAsPlayerTournaments();
      }
    } catch (e) {
      Get.snackbar("Error", "Failed to load events: $e");
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> fetchMyTeamsTournaments() async {
    List<Tournament> myTeamsTournaments = [];
    // 🔹 Query Tournaments where the user is a Team Captain
    var tournamentSnapshot = await _firestore.collection('Tournaments').get();

    for (var tour in tournamentSnapshot.docs) {
      var teamsSnapshot = await FirebaseFirestore.instance
          .collection("Tournaments")
          .doc(tour.id)
          .collection('Teams')
          .where('captain_email', isEqualTo: userEmail)
          .get();
      print("No of Teams docs in tournament:${teamsSnapshot.docs}");
      if (teamsSnapshot.docs.isNotEmpty) {
        myTeamsTournaments.add(Tournament.fromMap(tour.data(), tour.id));
      }
    }
    userTournaments.assignAll(myTeamsTournaments);
  }
// aa6adb50-d3d1-11ef-a978-49b33871c999"

  Future<void> fetchMeAsPlayerTournaments() async {
    List<Tournament> playerTournaments = [];

    // 🔹 Query Tournaments where the user is a Player
    var tournamentSnapshot = await _firestore.collection('Tournaments').get();

    for (var tour in tournamentSnapshot.docs) {
      var teamsSnapshot = await tour.reference.collection('Teams').get();

      for (var team in teamsSnapshot.docs) {
        var playersSnapshot = await team.reference
            .collection('Players')
            .where('user_docid', isEqualTo: userId)
            .get();

        if (playersSnapshot.docs.isNotEmpty) {
          playerTournaments.add(Tournament.fromMap(tour.data(), tour.id));
          break;
        } else {
          print("No players data founded");
        }
      }
    }

    userTournaments.assignAll(playerTournaments);
  }

  void checkerForensureData() {
    print(userTournaments);
  }

  void applyFilter(String filter) {
    selectedFilter.value = filter;
    fetchUserTournaments();
  }
}
