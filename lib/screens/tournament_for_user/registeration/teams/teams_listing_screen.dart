import 'package:turf/components/loading_progress_indicator.dart';
import 'package:turf/screens/admin/2turf_management/tabs/tornoment/templated_tour/team_template.dart';
import 'package:turf/screens/tournament_for_user/registeration/teams/team_register_screen.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:turf/widgets/back_button.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class TeamsListingRegistrationScreen extends StatelessWidget {
  final String tournamentId;

  const TeamsListingRegistrationScreen({super.key, required this.tournamentId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Teams"),
        leading: const BackButtonWidget(),
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('Tournaments')
                  .doc(tournamentId)
                  .collection('Teams')
                  .orderBy('team_no', descending: false)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: LoadingProgressIndicator());
                }
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return Center(
                    child: Text(
                      "No teams registered yet",
                      style: CustomTextStyle.bodyMedium(context).copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  );
                }

                return Padding(
                  padding: const EdgeInsets.all(15.0),
                  child: SingleChildScrollView(
                    child: Column(
                      children: snapshot.data!.docs.map((doc) {
                        Team team = Team.fromMap(
                          doc.data() as Map<String, dynamic>,
                          doc.id,
                        );

                        bool isAvailable =
                            RegExp(r'turf Team \d+').hasMatch(team.teamName);

                        return SizedBox(
                          height: MediaQuery.of(context).size.height * 0.32,
                          width: MediaQuery.of(context).size.width * 0.95,
                          child: Card(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12.0),
                            ),
                            elevation: 4,
                            clipBehavior: Clip.antiAlias,
                            child: Stack(
                              children: [
                                Positioned.fill(
                                  child: ColorFiltered(
                                    colorFilter: ColorFilter.mode(
                                      Colors.black.withOpacity(0.60),
                                      BlendMode.darken,
                                    ),
                                    child: Image.network(
                                      'https://img.freepik.com/premium-photo/sports-ball-digital-design_717906-1746.jpg', // Replace with your asset
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                ),
                                Positioned(
                                  top: 12,
                                  left: 12,
                                  child: Row(
                                    children: [
                                      Text(
                                        "Popular",
                                        style:
                                            CustomTextStyle.labelMedium(context)
                                                .copyWith(
                                          fontWeight: FontWeight.bold,
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onSurface,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      const Icon(
                                        FluentIcons.star_20_filled,
                                        color: Colors.amber,
                                        size: 16,
                                      ),
                                    ],
                                  ),
                                ),
                                Center(
                                  child: Text(
                                    team.teamName,
                                    style: CustomTextStyle.labelLarge(context)
                                        .copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface,
                                    ),
                                  ),
                                ),
                                Positioned(
                                  bottom: 0,
                                  left: 0,
                                  right: 0,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 22),
                                    decoration: BoxDecoration(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .surfaceContainer,
                                      borderRadius: const BorderRadius.only(
                                        topLeft: Radius.circular(0),
                                        topRight: Radius.circular(0),
                                        bottomLeft: Radius.circular(12),
                                        bottomRight: Radius.circular(12),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          "CSK Team",
                                          style: CustomTextStyle.labelLarge(
                                                  context)
                                              .copyWith(
                                            fontWeight: FontWeight.bold,
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onSurface,
                                          ),
                                        ),
                                        GestureDetector(
                                          onTap: () {
                                            if (isAvailable) {
                                              Get.to(() =>
                                                  TeamRegistrationScreen(
                                                    tournamentId: tournamentId,
                                                    teamId: team.id,
                                                  ));
                                            } else {
                                              ScaffoldMessenger.of(context)
                                                  .showSnackBar(
                                                const SnackBar(
                                                    content: Text(
                                                        '❌ Teams already Booked')),
                                              );
                                            }
                                          },
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 15, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: isAvailable
                                                  ? const Color.fromARGB(
                                                      255, 100, 29, 175)
                                                  : Colors.redAccent,
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              isAvailable
                                                  ? "Bookable"
                                                  : "Booked",
                                              style:
                                                  CustomTextStyle.labelMedium(
                                                          context)
                                                      .copyWith(
                                                fontWeight: FontWeight.bold,
                                                color: Theme.of(context)
                                                    .colorScheme
                                                    .onSurface,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
