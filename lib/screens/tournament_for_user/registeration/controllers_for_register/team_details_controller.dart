import 'package:turf/screens/admin/2turf_management/tabs/tornoment/templated_tour/player_template.dart';
import 'package:turf/screens/admin/2turf_management/tabs/tornoment/templated_tour/team_template.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';

class TeamDetailsController extends GetxController {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final String userEmail;
  final String tournamentId;

  Rx<Team?> team = Rx<Team?>(null);
  RxList<Player> players = RxList<Player>([]);
  RxList<String> playersName = RxList<String>([]);
  RxBool isLoading = true.obs;

  TeamDetailsController({required this.userEmail, required this.tournamentId});

  @override
  void onInit() {
    super.onInit();
    fetchTeamId();
  }

  Future<void> fetchTeamId() async {
    try {
      isLoading.value = true;

      // Get the Team ID where captain_email matches userEmail
      QuerySnapshot teamSnapshot = await _firestore
          .collection('Tournaments')
          .doc(tournamentId)
          .collection('Teams')
          .where('captain_email', isEqualTo: userEmail)
          .get();

      if (teamSnapshot.docs.isNotEmpty) {
        String teamId = teamSnapshot.docs.first.id;
        fetchTeamDetails(teamId);
        fetchPlayers(teamId);
      } else {
        team.value = null;
      }
    } catch (e) {
      Get.snackbar("Error", "Failed to fetch team: ${e.toString()}");
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> fetchTeamDetails(String teamId) async {
    try {
      DocumentSnapshot teamDoc = await _firestore
          .collection('Tournaments')
          .doc(tournamentId)
          .collection('Teams')
          .doc(teamId)
          .get();

      if (teamDoc.exists) {
        team.value =
            Team.fromMap(teamDoc.data() as Map<String, dynamic>, teamDoc.id);
      }
    } catch (e) {
      Get.snackbar("Error", "Failed to fetch team details: ${e.toString()}");
    }
  }

  Future<void> fetchPlayers(String teamId) async {
    try {
      QuerySnapshot playerSnapshot = await _firestore
          .collection('Tournaments')
          .doc(tournamentId)
          .collection('Teams')
          .doc(teamId)
          .collection('Players')
          .get();

      players.assignAll(playerSnapshot.docs
          .map((doc) =>
              Player.fromMap(doc.data() as Map<String, dynamic>, doc.id))
          .toList());

      playersName
          .assignAll(players.map((player) => player.playerName).toList());
      players.sort(
        (a, b) => a.playerNumber.compareTo(b.playerNumber),
      );
    } catch (e) {
      Get.snackbar("Error", "Failed to fetch players: ${e.toString()}");
    }
  }
}
