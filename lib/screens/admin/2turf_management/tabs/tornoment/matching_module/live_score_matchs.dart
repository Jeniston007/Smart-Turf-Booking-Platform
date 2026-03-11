// ignore_for_file: avoid_print, use_build_context_synchronously

import 'package:turf/screens/admin/2turf_management/tabs/tornoment/matching_module/review_module/add_review_screen.dart';
import 'package:turf/screens/admin/2turf_management/tabs/tornoment/templated_tour/match_templdate.dart';
import 'package:turf/theme/gradiant_elevated_button.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

class ViewMatchsScreen extends StatefulWidget {
  final String tourId;
  final String matchId;
  final String uid;
  final MatchTemplate match;
  const ViewMatchsScreen(
      {super.key,
      required this.matchId,
      required this.tourId,
      required this.uid,
      required this.match});

  @override
  State<ViewMatchsScreen> createState() => _ViewMatchsScreenState();
}

class _ViewMatchsScreenState extends State<ViewMatchsScreen> {
  TextEditingController oneController = TextEditingController();
  TextEditingController twoController = TextEditingController();

  void showConfirmationOfWinner({
    required BuildContext context,
    required String tournamentId,
    required String matchId,
    required String teamOne,
    required String teamTwo,
  }) {
    String? selectedTeam;

    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text("Select Winner of the Match"),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text("Select a team Who wins the match:"),
                  const SizedBox(height: 10),

                  // Team One Selection
                  GestureDetector(
                    onTap: () {
                      setState(() => selectedTeam = teamOne);
                    },
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      margin: const EdgeInsets.symmetric(vertical: 5),
                      decoration: BoxDecoration(
                        color: selectedTeam == teamOne
                            ? Colors.green
                            : Colors.grey[300],
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Center(
                        child: Text(
                          teamOne,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: selectedTeam == teamOne
                                ? Colors.white
                                : Colors.black,
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Team Two Selection
                  GestureDetector(
                    onTap: () {
                      setState(() => selectedTeam = teamTwo);
                    },
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      margin: const EdgeInsets.symmetric(vertical: 5),
                      decoration: BoxDecoration(
                        color: selectedTeam == teamTwo
                            ? Colors.green
                            : Colors.grey[300],
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Center(
                        child: Text(
                          teamTwo,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: selectedTeam == teamTwo
                                ? Colors.white
                                : Colors.black,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context), // Close the dialog
                  child: const Text("Cancel"),
                ),
                GradientButton(
                  onPressed: () async {
                    if (selectedTeam == null) {
                      // Show warning if no team is selected
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content:
                              Text("Please select a team before Finalize!"),
                          backgroundColor: Colors.orange,
                          behavior: SnackBarBehavior.floating,
                          duration: Duration(seconds: 2),
                          margin: EdgeInsets.all(10),
                        ),
                      );
                      return;
                    }

                    try {
                      // Uncomment the deletion logic when ready
                      await FirebaseFirestore.instance
                          .collection('Tournaments')
                          .doc(tournamentId)
                          .collection('Matches')
                          .doc(matchId)
                          .update({
                        'winner': selectedTeam,
                        'is_ended': true,
                        'loser': selectedTeam == teamOne ? teamTwo : teamOne
                      });

                      Navigator.pop(context);
                      Navigator.pop(context);

                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: const Text("Match Winner set successfully!"),
                          backgroundColor: Colors.green,
                          behavior: SnackBarBehavior.floating,
                          duration: const Duration(seconds: 3),
                          margin: const EdgeInsets.all(10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      );
                    } catch (error) {
                      Navigator.pop(dialogContext); // Close the dialog
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text("Failed to Set Winner: $error"),
                          backgroundColor: Colors.red,
                          behavior: SnackBarBehavior.floating,
                          duration: const Duration(seconds: 3),
                          margin: const EdgeInsets.all(10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      );
                    }
                  },
                  widget: const Text("Finalize",
                      style: TextStyle(color: Colors.white)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> updateLiveScoreForTeamOne(String score) async {
    try {
      DocumentReference matchRef = FirebaseFirestore.instance
          .collection("Tournaments")
          .doc(widget.tourId)
          .collection("Matches")
          .doc(widget.matchId);

      DocumentSnapshot matchSnapshot = await matchRef.get();

      String existingScore = matchSnapshot['team_one_score']?.toString() == ''
          ? '0'
          : matchSnapshot['team_one_score']?.toString() ?? '0';

      int updatedScore = int.parse(existingScore) + int.parse(score);

      await matchRef.update({'team_one_score': updatedScore.toString()});
    } catch (e) {
      print("ERROR in updating live score for Team One: $e");
    }
  }

  Future<void> updateLiveScoreForTeamTwo(String score) async {
    try {
      DocumentReference matchRef = FirebaseFirestore.instance
          .collection("Tournaments")
          .doc(widget.tourId)
          .collection("Matches")
          .doc(widget.matchId);

      DocumentSnapshot matchSnapshot = await matchRef.get();

      String existingScore = matchSnapshot['team_two_score']?.toString() == ''
          ? '0'
          : matchSnapshot['team_two_score']?.toString() ?? '0';

      int updatedScore = int.parse(existingScore) + int.parse(score);

      await matchRef.update({'team_two_score': updatedScore.toString()});
    } catch (e) {
      print("ERROR in updating live score for Team Two: $e");
    }
  }

  late ScoreController scoreController;

  @override
  void initState() {
    super.initState();
    scoreController = Get.put(
        ScoreController(tournamentId: widget.tourId, matchId: widget.matchId));
  }

  @override
  void dispose() {
    scoreController.dispose();
    super.dispose();
  }

  Future<void> _startMatch() async {
    await FirebaseFirestore.instance
        .collection('Tournaments')
        .doc(widget.tourId)
        .collection('Matches')
        .doc(widget.matchId)
        .update({'is_started': true});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Enter the Live Score"),
        actions: [
          IconButton(
            onPressed: () {
              Get.to(() => AddReviewScreen(
                    matchId: widget.matchId,
                    tourId: widget.tourId,
                    match: widget.match, // Assuming match = matchId
                  ));
            },
            icon: const Icon(Icons.reviews),
          ),
        ],
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('Tournaments')
            .doc(widget.tourId)
            .collection('Matches')
            .doc(widget.matchId)
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          bool isStarted = snapshot.data?.get('is_started') ?? false;

          return isStarted
              ? _buildLiveMatchScore()
              : Center(
                  child: GradientButton(
                    onPressed: _startMatch,
                    widget: const Text("Start Match"),
                  ),
                );
        },
      ),
    );
  }

  Widget _buildLiveMatchScore() {
    return !widget.match.isEnded
        ? Column(
            children: [
              Row(
                spacing: 20,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Column(
                    spacing: 10,
                    children: [
                      Obx(() => Text(
                            "Team ${widget.match.teamOnename} Score: ${scoreController.teamOneScore.value}",
                            style: const TextStyle(
                                fontSize: 24, fontWeight: FontWeight.bold),
                          )),
                      SizedBox(
                        width: 250,
                        child: TextFormField(
                          controller: oneController,
                          decoration: InputDecoration(
                            labelText: "${widget.match.teamOnename}'s score",
                          ),
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                        ),
                      ),
                      GradientButton(
                          onPressed: () {
                            if (oneController.text.isNotEmpty) {
                              updateLiveScoreForTeamOne(oneController.text)
                                  .whenComplete(() => oneController.clear());
                            } else {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content: Text('❌ Score not be Empty ')),
                              );
                            }
                          },
                          widget: const Text("Update Team 1's score"))
                    ],
                  ),
                  Column(
                    spacing: 10,
                    children: [
                      Obx(() => Text(
                            "Team ${widget.match.teamTwoname} Score: ${scoreController.teamTwoScore.value}",
                            style: const TextStyle(
                                fontSize: 24, fontWeight: FontWeight.bold),
                          )),
                      SizedBox(
                        width: 250,
                        child: TextFormField(
                          controller: twoController,
                          decoration: InputDecoration(
                              labelText: "${widget.match.teamTwoname}'s score"),
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                        ),
                      ),
                      GradientButton(
                          onPressed: () {
                            print(scoreController.teamOneScore.value);
                            if (twoController.text.isNotEmpty) {
                              updateLiveScoreForTeamTwo(twoController.text)
                                  .whenComplete(() => twoController.clear());
                            } else {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content: Text('❌  Score not be Empty ')),
                              );
                            }
                          },
                          widget: const Text("Update Team 2's score"))
                    ],
                  ),
                ],
              ),
              const SizedBox(
                height: 20,
              ),
              GradientButton(
                  onPressed: () {
                    showConfirmationOfWinner(
                        context: context,
                        tournamentId: widget.tourId,
                        matchId: widget.matchId,
                        teamOne: widget.match.teamOnename,
                        teamTwo: widget.match.teamTwoname);
                  },
                  widget: const Text("update the winner"))
            ],
          )
        : Column(
            spacing: 20,
            children: [
              Row(
                spacing: 50,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Column(
                    spacing: 10,
                    children: [
                      Obx(() => Text(
                            "Team ${widget.match.teamOnename} Score: ${scoreController.teamOneScore.value}",
                            style: const TextStyle(
                                fontSize: 24, fontWeight: FontWeight.bold),
                          )),
                    ],
                  ),
                  Column(
                    spacing: 10,
                    children: [
                      Obx(() => Text(
                            "Team ${widget.match.teamTwoname} Score: ${scoreController.teamTwoScore.value}",
                            style: const TextStyle(
                                fontSize: 24, fontWeight: FontWeight.bold),
                          )),
                    ],
                  ),
                ],
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    decoration: const BoxDecoration(
                      borderRadius: BorderRadius.all(Radius.circular(20)),
                      gradient: LinearGradient(
                        colors: [
                          Color.fromARGB(255, 176, 98, 255),
                          Color.fromARGB(255, 140, 40, 239),
                          Color.fromARGB(255, 134, 39, 230),
                          Color.fromARGB(255, 126, 35, 218),
                          Color.fromARGB(255, 105, 27, 182),
                          Color.fromARGB(255, 90, 24, 154),
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(18.0),
                      child: Text(
                        "Winner of the match is: ${widget.match.winner}",
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.bold),
                      ),
                    ),
                  )
                ],
              )
            ],
          );
  }
}

class ScoreController extends GetxController {
  final String tournamentId;
  final String matchId;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  RxString teamOneScore = '0'.obs;
  RxString teamTwoScore = '0'.obs;

  ScoreController({required this.tournamentId, required this.matchId});

  @override
  void onInit() {
    super.onInit();
    _bindOneScoreStream();
    _bindTwoScoreStream();
  }

  void _bindOneScoreStream() {
    teamOneScore.bindStream(_firestore
        .collection('Tournaments')
        .doc(tournamentId)
        .collection('Matches')
        .doc(matchId)
        .snapshots()
        .map((snapshot) {
      final data = snapshot.data();
      return (data?['team_one_score'] ?? 0)
          .toString(); // Ensure numeric conversion
    }));
  }

  void _bindTwoScoreStream() {
    teamTwoScore.bindStream(_firestore
        .collection('Tournaments')
        .doc(tournamentId)
        .collection('Matches')
        .doc(matchId)
        .snapshots()
        .map((snapshot) {
      final data = snapshot.data();
      return (data?['team_two_score'] ?? 0)
          .toString(); // Ensure numeric conversion
    }));
  }
}
