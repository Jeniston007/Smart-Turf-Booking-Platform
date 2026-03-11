import 'dart:developer';
import 'package:turf/screens/admin/2turf_management/tabs/tornoment/templated_tour/player_template.dart';
import 'package:turf/screens/admin/2turf_management/tabs/tornoment/templated_tour/team_template.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';

class TournamentTabController extends GetxController {
  final String tourId; // Make it final to prevent accidental modifications

  TournamentTabController({required this.tourId});

  RxBool isTeamDetailsTab = true.obs;
  RxBool isPlayerListTab = true.obs;
  RxBool isPlayerdetailsTab = true.obs;

  RxList<Player> listofPlayers = <Player>[].obs;
  RxList<Team> listofTeams = <Team>[].obs;
  Rx<Player?> player = Rx<Player?>(null);
  Rx<Team?> team = Rx<Team?>(null);
  RxInt selectedTeamIndex = 0.obs;
  RxInt selectedPlayerIndex = 0.obs;
  Future<void> setTeamsList() async {
    try {
      final teamsData = await FirebaseFirestore.instance
          .collection('Tournaments')
          .doc(tourId)
          .collection('Teams')
          .get();

      listofTeams.value = teamsData.docs.isNotEmpty
          ? teamsData.docs
              .map((doc) => Team.fromMap(doc.data(), doc.id))
              .toList()
          : [];
      listofTeams.sort((a, b) => a.teamNo.compareTo(b.teamNo));
    } catch (e) {
      log('Error fetching teams: $e');
      Get.snackbar('Error', 'Failed to load teams');
    }
  }

  Future<void> setPlayersList(String teamId) async {
    try {
      final playersData = await FirebaseFirestore.instance
          .collection('Tournaments')
          .doc(tourId)
          .collection('Teams')
          .doc(teamId)
          .collection('Players')
          .get();

      listofPlayers.value = playersData.docs.isNotEmpty
          ? playersData.docs
              .map((doc) => Player.fromMap(doc.data(), doc.id))
              .toList()
          : [];

      listofPlayers.sort(
        (a, b) => a.playerNumber.compareTo(b.playerNumber),
      );
    } catch (e) {
      log('Error fetching players: $e');
      Get.snackbar('Error', 'Failed to load players');
    }
  }

  void updatePlayerDetail(Player selectedPlayer) {
    player.value = selectedPlayer;
  }

  void updateTeamDetail(Team selectedTeam) {
    team.value = selectedTeam;
  }

  void toggleTab(String tabName) {
    if (tabName == 'teamDetails') {
      isTeamDetailsTab.value = true;
    }
    if (tabName == 'playerList' && isTeamDetailsTab.value) {
      isPlayerListTab.value = true;
    }
    if (tabName == 'playerDetails' && isPlayerListTab.value) {
      isPlayerdetailsTab.value = true;
    }
  }
}
