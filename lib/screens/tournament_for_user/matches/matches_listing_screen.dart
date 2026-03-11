import 'package:turf/components/loading_progress_indicator.dart';
import 'package:turf/screens/tournament_for_user/controller_for_listing/matches_handler.dart';
import 'package:turf/screens/tournament_for_user/matches/score_screen/live_score.dart';
import 'package:turf/screens/tournament_for_user/matches/score_screen/view_score.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:turf/widgets/back_button.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:turf/screens/admin/2turf_management/tabs/tornoment/templated_tour/match_templdate.dart';

class MatchesListingScreen extends StatelessWidget {
  final String tournamentId;

  const MatchesListingScreen({super.key, required this.tournamentId});

  @override
  Widget build(BuildContext context) {
    final MatchController matchController =
        Get.put(MatchController(tournamentId));

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('Matches'),
        leading: const BackButtonWidget(),
      ),
      body: Column(
        children: [
          _buildFilterButtons(context, matchController),
          Expanded(child: _buildMatchList(matchController)),
        ],
      ),
    );
  }

// 🔹 Filter Buttons
  Widget _buildFilterButtons(BuildContext context, MatchController controller) {
    // Map<String, Color> filterColors = {
    //   'All': Colors.blue,
    //   'Live': Colors.green,
    //   'Ended': Colors.red,
    //   'Upcoming': Colors.blue,
    // };

    List<String> filters = ['All', 'Live', 'Upcoming', 'Ended'];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: filters.map((filter) {
          return Obx(() {
            bool isSelected = controller.selectedFilter.value == filter;
            Color bgColor = isSelected
                ? Theme.of(context).colorScheme.primary
                : Colors.white;
            Color textColor = isSelected ? Colors.white : Colors.black;
            // Color borderColor =
            //     isSelected ? filterColors[filter]! : Colors.grey;

            return GestureDetector(
              onTap: () => controller.filterMatches(filter),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: bgColor.withOpacity(0.3),
                            blurRadius: 5,
                            offset: const Offset(0, 3),
                          )
                        ]
                      : [],
                ),
                child: Text(
                  filter,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                  ),
                ),
              ),
            );
          });
        }).toList(),
      ),
    );
  }

  // 🔹 Match List View
  Widget _buildMatchList(MatchController controller) {
    return Obx(() {
      if (controller.isLoading.value) {
        return const Center(child: LoadingProgressIndicator());
      }

      if (controller.filteredMatches.isEmpty) {
        return const Center(child: Text('No matches available.'));
      }

      return ListView.builder(
        itemCount: controller.filteredMatches.length,
        itemBuilder: (context, index) {
          return _buildMatchCard(context, controller.filteredMatches[index]);
        },
      );
    });
  }

// 🔹 Match Card
  Widget _buildMatchCard(BuildContext context, MatchTemplate match) {
    final textStyle = CustomTextStyle.bodyMedium(context).copyWith(
      color: Theme.of(context).colorScheme.onSurface,
    );
    void viewScore(MatchTemplate match) {
      Get.to(() => ViewScoreScreen(
            match: match,
            tourid: tournamentId,
          ));
    }

    void viewLiveScore(MatchTemplate match) {
      Get.to(() => LiveScoreScreen(
            match: match,
            tourid: tournamentId,
          ));
    }

    return Card(
      margin: const EdgeInsets.all(8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      elevation: 3,
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 🏆 Round Name
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      match.matchName,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),

                // 🏅 Team Names (VS Format)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        match.teamOnename,
                        textAlign: TextAlign.right,
                        style: textStyle,
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Text(
                      "VS",
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.red),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        match.teamTwoname,
                        textAlign: TextAlign.left,
                        style: textStyle,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),

                // 🏆 Winner & Loser Details (For Ended Matches)
                if (match.isEnded) ...[
                  const SizedBox(height: 5),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text("🏆 Winner",
                          style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.green)),
                      Text(
                        match.winner,
                        style: textStyle,
                      ),
                      const SizedBox(height: 5),
                      const Text("🔻 Loser",
                          style: TextStyle(
                              fontWeight: FontWeight.bold, color: Colors.red)),
                      Text(
                        match.loser,
                        style: textStyle,
                      ),
                    ],
                  ),
                ],

                const SizedBox(height: 10),

                // 📂 Action Button (Dynamic)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      if (match.isEnded) {
                        viewScore(match);
                      } else if (match.isStarted) {
                        viewLiveScore(match);
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: match.isEnded
                          ? Colors.orange
                          : match.isStarted
                              ? Colors.green
                              : Colors.grey,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
                    ),
                    child: Text(
                      match.isEnded
                          ? "View Score"
                          : match.isStarted
                              ? "See Live Score"
                              : "Wait to Start",
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // 🔴 Status Tag
          Positioned(
            right: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: match.isEnded
                    ? Colors.red
                    : match.isStarted
                        ? Colors.green
                        : Colors.blue,
                borderRadius: const BorderRadius.only(
                    bottomLeft: Radius.circular(15),
                    topRight: Radius.circular(15)),
              ),
              child: Text(
                _getMatchStatus(match),
                style: const TextStyle(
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

  // 🔹 Match Status Helper
  String _getMatchStatus(MatchTemplate match) {
    if (match.isStarted && !match.isEnded) return "Live";
    if (match.isStarted && match.isEnded) return "Ended";
    return "Upcoming";
  }
}
