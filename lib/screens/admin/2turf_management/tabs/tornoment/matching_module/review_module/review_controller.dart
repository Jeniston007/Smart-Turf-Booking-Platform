import 'package:turf/screens/admin/2turf_management/tabs/tornoment/templated_tour/player_template.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';

class ReviewController extends GetxController {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  var entityType = 'teams'.obs;
  var entityId = ''.obs;
  var entities = <Map<String, String>>[].obs;
  var tagPlayersList = <Map<String, String>>[].obs;

  final String tourId;
  final String matchId;

  ReviewController({required this.tourId, required this.matchId});

  @override
  void onInit() {
    super.onInit();
    fetchEntities();
  }

  void setEntityType(String type) {
    entityType.value = type;
    fetchEntities();
  }

  Future<void> fetchEntities() async {
    try {
      // Step 1: Get Team 1 and Team 2 names from Matches
      DocumentSnapshot matchSnapshot = await _firestore
          .collection('Tournaments')
          .doc(tourId)
          .collection('Matches')
          .doc(matchId)
          .get();

      if (!matchSnapshot.exists) {
        print("Match not found.");
        return;
      }

      String teamOneName = matchSnapshot['team_one_name'] ?? '';
      String teamTwoName = matchSnapshot['team_two_name'] ?? '';

      if (entityType.value == 'teams') {
        // Step 2: If entity type is 'teams', store team names directly
        entities.value = [
          {'id': teamOneName, 'name': teamOneName},
          {'id': teamTwoName, 'name': teamTwoName}
        ];
      } else {
        List<String> teamNames = [teamOneName, teamTwoName];
        List<Map<String, String>> playerList = [];

        for (String teamName in teamNames) {
          QuerySnapshot teamSnapshot = await _firestore
              .collection('Tournaments')
              .doc(tourId)
              .collection('Teams')
              .where('team_name', isEqualTo: teamName)
              .get();

          if (teamSnapshot.docs.isNotEmpty) {
            String teamId = teamSnapshot.docs.first.id;

            // Step 4: Get Players from Tournaments → tourId → Teams → teamId → Players
            QuerySnapshot playerSnapshot = await _firestore
                .collection('Tournaments')
                .doc(tourId)
                .collection('Teams')
                .doc(teamId)
                .collection('Players')
                .get();

            playerList.addAll(playerSnapshot.docs.map((doc) {
              Player player =
                  Player.fromMap(doc.data() as Map<String, dynamic>, doc.id);
              return {
                'id': player.id,
                'name': player.playerName,
                'user_id': player.userDocid,
                'from_team': teamName
              };
            }).toList());
          }
        }

        entities.value = playerList;
      }

      if (entities.isNotEmpty) {
        entityId.value = entities.first['id']!;
      }
    } catch (e) {
      print("Error fetching entities: $e");
    }
  }

  Future<void> getAllPlayersForSelectedTeam(String teamName) async {
    tagPlayersList.clear();
    List<Map<String, String>> playerList = [];
    QuerySnapshot teamSnapshot = await _firestore
        .collection('Tournaments')
        .doc(tourId)
        .collection('Teams')
        .where('team_name', isEqualTo: teamName)
        .get();

    if (teamSnapshot.docs.isNotEmpty) {
      String teamId = teamSnapshot.docs.first.id;

      // Step 4: Get Players from Tournaments → tourId → Teams → teamId → Players
      QuerySnapshot playerSnapshot = await _firestore
          .collection('Tournaments')
          .doc(tourId)
          .collection('Teams')
          .doc(teamId)
          .collection('Players')
          .get();

      playerList.addAll(playerSnapshot.docs.map((doc) {
        Player player =
            Player.fromMap(doc.data() as Map<String, dynamic>, doc.id);
        return {
          'id': player.id,
          'name': player.playerName,
          'user_id': player.userDocid
        };
      }).toList());
    }
    tagPlayersList.assignAll(playerList);
    print(tagPlayersList);
  }
}
