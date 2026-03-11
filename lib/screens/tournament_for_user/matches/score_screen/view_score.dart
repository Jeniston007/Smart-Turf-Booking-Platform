import 'package:animated_list_plus/animated_list_plus.dart';
import 'package:animated_list_plus/transitions.dart';
import 'package:turf/components/loading_progress_indicator.dart';
import 'package:turf/screens/admin/2turf_management/tabs/tornoment/templated_tour/match_templdate.dart';
import 'package:turf/screens/admin/2turf_management/tabs/tornoment/templated_tour/team_template.dart';
import 'package:turf/screens/tournament_for_user/matches/score_screen/score_data_handlers/view_score_handler.dart';
import 'package:turf/widgets/back_button.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class ViewScoreScreen extends StatelessWidget {
  final MatchTemplate match;
  final String tourid;

  const ViewScoreScreen({
    super.key,
    required this.match,
    required this.tourid,
  });

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(ViewScoreController(
      matchId: match.id,
      tourId: tourid,
      teamOneName: match.teamOnename,
      teamTwoName: match.teamTwoname,
    ));

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text("Score View"),
        leading: const BackButtonWidget(),
      ),
      body: Column(
        children: [
          const SizedBox(
            height: 20,
          ),
          Obx(() {
            if (controller.matchData.value == null ||
                controller.teamOne.value == null ||
                controller.teamTwo.value == null) {
              return const LoadingProgressIndicator();
            }

            return ScoreboardWidget(
              teamOne: controller.teamOne.value!,
              teamTwo: controller.teamTwo.value!,
              mName: match.matchName,
              teamOneScore: controller.teamOneScore.value,
              teamTwoScore: controller.teamTwoScore.value,
            );
          }),
          Expanded(
            // height: 300, // Set appropriate height
            child: Obx(() {
              if (controller.matchData.value == null ||
                  controller.teamOne.value == null ||
                  controller.teamTwo.value == null) {
                return const Center(child: LoadingProgressIndicator());
              }

              return AnimatedScoreboard(
                teamOne: controller.teamOne.value!,
                teamTwo: controller.teamTwo.value!,
                teamOneScore: controller.teamOneScore.value,
                teamTwoScore: controller.teamTwoScore.value,
              );
            }),
          ),
        ],
      ),
    );
  }
}

class ScoreboardWidget extends StatelessWidget {
  final Team teamOne;
  final Team teamTwo;
  final String mName;
  final int teamOneScore;
  final int teamTwoScore;

  const ScoreboardWidget({
    super.key,
    required this.teamOne,
    required this.teamTwo,
    required this.mName,
    required this.teamOneScore,
    required this.teamTwoScore,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 20),
        decoration: BoxDecoration(
          color: const Color(0xFF1A1A2E),
          borderRadius: BorderRadius.circular(12),
          boxShadow: const [
            BoxShadow(
              color: Colors.black26,
              blurRadius: 6,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          children: [
            Text(
              mName,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.greenAccent,
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(child: _teamColumn(teamOne, teamOneScore)),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 10),
                  child: Text(
                    'VS',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.greenAccent,
                    ),
                  ),
                ),
                Expanded(child: _teamColumn(teamTwo, teamTwoScore)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _teamColumn(Team team, int score) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const CircleAvatar(
          radius: 20,
        ),
        const SizedBox(height: 5),
        Text(
          score.toString(),
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 5),
        SizedBox(
          width: 80, // Set max width for text wrapping
          child: Text(
            team.teamName,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis, // Prevents overflow
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ),
        SizedBox(
          width: 80, // Match width for alignment
          child: Text(
            team.captainName,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis, // Prevents overflow
            style: const TextStyle(
              fontSize: 12,
              color: Colors.white54,
            ),
          ),
        ),
      ],
    );
  }
}

class AnimatedScoreboard extends StatefulWidget {
  final Team teamOne;
  final Team teamTwo;
  final int teamOneScore;
  final int teamTwoScore;

  const AnimatedScoreboard({
    super.key,
    required this.teamOne,
    required this.teamTwo,
    required this.teamOneScore,
    required this.teamTwoScore,
  });

  @override
  _AnimatedScoreboardState createState() => _AnimatedScoreboardState();
}

class _AnimatedScoreboardState extends State<AnimatedScoreboard> {
  late List<Map<String, dynamic>> _teams;

  @override
  void initState() {
    super.initState();
    _teams = [
      {'team': widget.teamOne, 'score': widget.teamOneScore},
      {'team': widget.teamTwo, 'score': widget.teamTwoScore},
    ];
    _sortTeams();
  }

  @override
  void didUpdateWidget(covariant AnimatedScoreboard oldWidget) {
    super.didUpdateWidget(oldWidget);

    // Update scores in the list
    _teams[0]['score'] = widget.teamOneScore;
    _teams[1]['score'] = widget.teamTwoScore;

    // Reorder with animation
    _sortTeams();
  }

  void _sortTeams() {
    setState(() {
      _teams.sort((a, b) => b['score'].compareTo(a['score']));
    });
  }

  @override
  Widget build(BuildContext context) {
    return ImplicitlyAnimatedList<Map<String, dynamic>>(
      items: _teams,
      areItemsTheSame: (a, b) => a['team'].teamName == b['team'].teamName,
      itemBuilder: (context, animation, item, index) {
        return SizeFadeTransition(
          animation: animation,
          child: _teamTile(item['team'], item['score'], index == 0),
        );
      },
    );
  }

  Widget _teamTile(Team team, int score, bool isleading) {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Stack(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 15),
            decoration: BoxDecoration(
              color: const Color(0xFF1A1A2E),
              borderRadius: BorderRadius.circular(12),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black26,
                  blurRadius: 6,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  team.teamName,
                  style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.white),
                ),
                Text(
                  "$score",
                  style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.greenAccent),
                ),
              ],
            ),
          ),
          if (isleading)
            Positioned(
              right: 0,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
                decoration: const BoxDecoration(
                  color: Colors.orange,
                  borderRadius: BorderRadius.only(
                      bottomLeft: Radius.circular(12),
                      topRight: Radius.circular(12)),
                ),
                child: const Text(
                  'Winner',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Colors.white, // White text for better contrast
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
