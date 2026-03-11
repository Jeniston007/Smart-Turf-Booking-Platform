import 'package:turf/screens/admin/2turf_management/tabs/tornoment/templated_tour/match_templdate.dart';
import 'package:turf/screens/admin/2turf_management/tabs/tornoment/templated_tour/team_template.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';

class LiveScoreController extends GetxController {
  String tourId;
  String matchId;
  String teamOneName;
  String teamTwoName;

  LiveScoreController({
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
    fetchTeams();
    listenToLiveScore();
  }

  /// **Fetch Team Data Based on Team Names**
  void fetchTeams() async {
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
  }

  /// **Listen to Live Score Updates in Firestore**
  void listenToLiveScore() {
    _firestore
        .collection("Tournaments")
        .doc(tourId)
        .collection('Matches')
        .doc(matchId)
        .snapshots()
        .listen((snapshot) {
      if (snapshot.exists) {
        var data = snapshot.data()!;
        matchData.value = MatchTemplate.fromMap(data, snapshot.id);

        teamOneScore.value = int.tryParse(data['team_one_score'] ?? '0') ?? 0;
        teamTwoScore.value = int.tryParse(data['team_two_score'] ?? '0') ?? 0;
      }
    });
  }

  /// **Update Score Manually (Optional)**
  void updateScore(int teamOneNewScore, int teamTwoNewScore) {
    _firestore.collection('Matches').doc(matchId).update({
      'team_one_score': teamOneNewScore.toString(),
      'team_two_score': teamTwoNewScore.toString(),
    });
  }
}
