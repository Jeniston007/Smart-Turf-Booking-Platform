import 'package:turf/screens/admin/2turf_management/tabs/tornoment/templated_tour/match_templdate.dart';
import 'package:turf/screens/admin/2turf_management/tabs/tornoment/templated_tour/team_template.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';

class ViewScoreController extends GetxController {
  final String tourId;
  final String matchId;
  final String teamOneName;
  final String teamTwoName;

  ViewScoreController({
    required this.tourId,
    required this.matchId,
    required this.teamOneName,
    required this.teamTwoName,
  });

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Rx<Team?> teamOne = Rx<Team?>(null);
  Rx<Team?> teamTwo = Rx<Team?>(null);
  Rx<MatchTemplate?> matchData = Rx<MatchTemplate?>(null);

  RxInt teamOneScore = 0.obs;
  RxInt teamTwoScore = 0.obs;

  @override
  void onInit() {
    super.onInit();
    fetchMatchDetails();
  }

  /// **Fetch Match & Team Data (Once)**
  void fetchMatchDetails() async {
    try {
      // Fetch match details
      var matchSnapshot = await _firestore
          .collection("Tournaments")
          .doc(tourId)
          .collection('Matches')
          .doc(matchId)
          .get();

      if (matchSnapshot.exists) {
        var data = matchSnapshot.data()!;
        matchData.value = MatchTemplate.fromMap(data, matchSnapshot.id);

        teamOneScore.value = int.tryParse(data['team_one_score'] ?? '0') ?? 0;
        teamTwoScore.value = int.tryParse(data['team_two_score'] ?? '0') ?? 0;
      }

      // Fetch teams data
      var teamOneQuery = await _firestore
          .collection("Tournaments")
          .doc(tourId)
          .collection('Teams')
          .where('team_name', isEqualTo: teamOneName)
          .get();

      var teamTwoQuery = await _firestore
          .collection("Tournaments")
          .doc(tourId)
          .collection('Teams')
          .where('team_name', isEqualTo: teamTwoName)
          .get();

      if (teamOneQuery.docs.isNotEmpty) {
        teamOne.value = Team.fromMap(
            teamOneQuery.docs.first.data(), teamOneQuery.docs.first.id);
      }

      if (teamTwoQuery.docs.isNotEmpty) {
        teamTwo.value = Team.fromMap(
            teamTwoQuery.docs.first.data(), teamTwoQuery.docs.first.id);
      }
    } catch (e) {
      print("Error fetching match details: $e");
    }
  }
}
