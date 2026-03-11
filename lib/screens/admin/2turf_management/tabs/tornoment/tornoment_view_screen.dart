import 'package:turf/screens/admin/2turf_management/tabs/tornoment/details_components/player_details.dart';
import 'package:turf/screens/admin/2turf_management/tabs/tornoment/details_components/players_list.dart';
import 'package:turf/screens/admin/2turf_management/tabs/tornoment/details_components/team_details.dart';
import 'package:turf/screens/admin/2turf_management/tabs/tornoment/details_components/team_list.dart';
import 'package:turf/screens/admin/2turf_management/tabs/tornoment/details_controller/tournament_tab_controller.dart';
import 'package:turf/screens/admin/2turf_management/tabs/tornoment/matching_module/match_dashboard.dart';
import 'package:turf/screens/admin/2turf_management/tabs/tornoment/matching_module/match_listing_screen.dart';
import 'package:turf/screens/admin/2turf_management/tabs/tornoment/matching_module/match_service.dart';
import 'package:turf/screens/admin/2turf_management/tabs/tornoment/matching_module/review_module/listing_review_screen.dart';
import 'package:turf/screens/admin/2turf_management/tabs/tornoment/start_end_togglers/tournament_toggler.dart';
import 'package:turf/screens/admin/2turf_management/tabs/tornoment/templated_tour/tournoment_temp.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class TournamentDetailScreen extends StatefulWidget {
  final String turfId;
  final String tournamentId;
  const TournamentDetailScreen(
      {super.key, required this.tournamentId, required this.turfId});

  @override
  State<TournamentDetailScreen> createState() => _TournamentDetailScreenState();
}

class _TournamentDetailScreenState extends State<TournamentDetailScreen> {
  late final TournamentTabController tourController;
  late MatchTemplateService matchTemplateService;
  @override
  void initState() {
    super.initState();
    tourController =
        Get.put(TournamentTabController(tourId: widget.tournamentId));
    tourController.setTeamsList().whenComplete(() {
      tourController.updateTeamDetail(tourController.listofTeams[0]);
      tourController.setPlayersList(tourController.listofTeams[0].id);
      tourController.updatePlayerDetail(tourController.listofPlayers[0]);
    });
    matchTemplateService = MatchTemplateService(
      tourId: widget.tournamentId,
    );
  }

  Future<DocumentSnapshot> _getTournamentDetails() async {
    return FirebaseFirestore.instance
        .collection('Tournaments')
        .doc(widget.tournamentId)
        .get();
  }

  List<String> tabsList = [
    "Teams",
    "Team details",
    "Players",
    "Players details",
  ];
  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Tournament Details'),
          bottom: const TabBar(
            tabs: [
              Tab(text: "Details"),
              Tab(text: "Matching"),
              Tab(text: "Reviews"),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildTeamsAndPlayersTab(),
            MatchTemplateListScreen(
              turfId: widget.turfId,
              matchService: matchTemplateService,
              tourId: widget.tournamentId,
              uid: FirebaseAuth.instance.currentUser!.uid,
            ),
            ListingReviewScreen(tourId: widget.tournamentId)
          ],
        ),
      ),
    );
  }

  Widget _buildTeamsAndPlayersTab() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: SingleChildScrollView(
        child: Stack(
          children: [
            Column(
              children: [
                FutureBuilder<DocumentSnapshot>(
                  future: _getTournamentDetails(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (!snapshot.hasData || !snapshot.data!.exists) {
                      return const Center(child: Text('Tournament not found'));
                    }
                    Tournament tournamentData = Tournament.fromMap(
                        snapshot.data!.data() as Map<String, dynamic>,
                        widget.tournamentId);
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Tournament Name: ${tournamentData.tourName}",
                            style: const TextStyle(
                                fontSize: 20, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        Text("Description: ${tournamentData.tourDescription}",
                            style: const TextStyle(fontSize: 16)),
                        const SizedBox(height: 8),
                        Text("Sport: ${tournamentData.tourSport}",
                            style: const TextStyle(fontSize: 16)),
                        const SizedBox(height: 8),
                        Text("Rules: ${tournamentData.tourRules}",
                            style: const TextStyle(fontSize: 16)),
                        const Divider(height: 20),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 20),
                SizedBox(
                  height: 500,
                  child: Row(
                    children: [
                      Expanded(
                          child: Column(
                        children: [
                          Text(
                            tabsList[0],
                            style: const TextStyle(
                                color: Colors.black,
                                fontWeight: FontWeight.bold,
                                fontSize: 20),
                          ),
                          const TeamsListComponent(),
                        ],
                      )),
                      Obx(() => tourController.isTeamDetailsTab.value
                          ? Expanded(
                              child: Card(
                              child: Column(
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      const SizedBox(),
                                      Text(
                                        tabsList[1],
                                        style: const TextStyle(
                                            color: Colors.black,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 20),
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.close,
                                            color: Colors.red),
                                        onPressed: () {
                                          if (!tourController
                                              .isPlayerListTab.value) {
                                            tourController
                                                .isTeamDetailsTab.value = false;
                                          } else {
                                            Get.snackbar("Warning",
                                                "Close Player List first");
                                          }
                                        },
                                      ),
                                    ],
                                  ),
                                  const TeamDetailsComponent(),
                                ],
                              ),
                            ))
                          : const SizedBox()),
                      Obx(() => tourController.isPlayerListTab.value
                          ? Expanded(
                              child: Card(
                              child: Column(
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      const SizedBox(),
                                      Text(
                                        tabsList[2],
                                        style: const TextStyle(
                                            color: Colors.black,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 20),
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.close,
                                            color: Colors.red),
                                        onPressed: () {
                                          if (!tourController
                                              .isPlayerdetailsTab.value) {
                                            tourController
                                                .isPlayerListTab.value = false;
                                          } else {
                                            Get.snackbar("Warning",
                                                "Close Player Details first");
                                          }
                                        },
                                      ),
                                    ],
                                  ),
                                  const PlayersListComponent(),
                                ],
                              ),
                            ))
                          : const SizedBox()),
                      Obx(() => tourController.isPlayerdetailsTab.value
                          ? Expanded(
                              child: Card(
                              child: Column(
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      const SizedBox(),
                                      Text(
                                        tabsList[3],
                                        style: const TextStyle(
                                            color: Colors.black,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 20),
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.close,
                                            color: Colors.red),
                                        onPressed: () {
                                          tourController
                                              .isPlayerdetailsTab.value = false;
                                        },
                                      ),
                                    ],
                                  ),
                                  const PlayerDetailsComponent(),
                                ],
                              ),
                            ))
                          : const SizedBox()),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                MatchesDashboard(tournamentId: widget.tournamentId),
              ],
            ),
            Positioned(
                right: 0,
                child: TournamentStartEndToggler(
                    tournamentId: widget.tournamentId))
          ],
        ),
      ),
    );
  }
}
