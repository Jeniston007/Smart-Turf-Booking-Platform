// ignore_for_file: unnecessary_null_comparison

import 'package:turf/components/loading_progress_indicator.dart';
import 'package:turf/screens/tournament_for_user/registeration/controllers_for_register/team_details_controller.dart';
import 'package:turf/screens/tournament_for_user/registeration/players/players_listing_screen.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:turf/widgets/back_button.dart';
import 'package:turf/widgets/scaffold_gradient.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class TeamDetailsScreen extends StatelessWidget {
  final String userEmail;
  final String tournamentId;
  final bool isplayer;
  const TeamDetailsScreen(
      {super.key,
      required this.userEmail,
      required this.tournamentId,
      required this.isplayer});

  @override
  Widget build(BuildContext context) {
    final TeamDetailsController controller = Get.put(TeamDetailsController(
        userEmail: userEmail, tournamentId: tournamentId));

    return Stack(
      children: [
        Container(
          decoration: BoxDecoration(gradient: scaffoldGradient(context)),
        ),
        Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
              backgroundColor: Colors.transparent,
              leading: const BackButtonWidget(),
              title: const Text("My Team Details")),
          body: Obx(() {
            if (controller.isLoading.value) {
              return const Center(child: LoadingProgressIndicator());
            }

            if (controller.team.value == null) {
              return Center(
                  child: Text(
                "No team registered.",
                style: CustomTextStyle.bodyMedium(context).copyWith(
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ));
            }

            return Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Team General Details
                  Container(
                    child: Padding(
                      padding: const EdgeInsets.all(12.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildDetailRow(context, 'Team Name',
                              controller.team.value!.teamName),
                          _buildDetailRow(
                              context, 'From', controller.team.value!.teamFrom),
                          _buildDetailRow(context, 'Registered By',
                              controller.team.value!.registeredBy),
                          _buildDetailRow(context, 'Contact',
                              controller.team.value!.contactNumber),
                          _buildDetailRow(
                              context,
                              'Registered On',
                              controller.team.value!.registeredOn != null
                                  ? controller.team.value!.registeredOn
                                      .toDate()
                                      .toString()
                                      .split(' ')[0]
                                  : 'N/A'),
                          _buildDetailRow(context, 'Paid',
                              controller.team.value!.isPaid ? 'Yes' : 'No'),
                          _buildDetailRow(context, 'Capton Name',
                              controller.team.value!.captainName),
                          _buildDetailRow(context, 'Capton Email',
                              controller.team.value!.captainEmail),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Player List
                  Text("Players",
                      style: CustomTextStyle.titleMedium(context).copyWith(
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.primary)),
                  TeamDetailsPlayersListScreen(
                    tournamentId: tournamentId,
                    teamId: controller.team.value!.id,
                    listofExsistingPlayername: controller.playersName,
                    isplayer: isplayer,
                  )
                ],
              ),
            );
          }),
        )
      ],
    );
  }

  Widget _buildDetailRow(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        children: [
          Text(
            '$label: ',
            style: CustomTextStyle.bodyMedium(context).copyWith(
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          Expanded(
              child: Text(value,
                  overflow: TextOverflow.ellipsis,
                  style: CustomTextStyle.bodyMedium(context).copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                  ))),
        ],
      ),
    );
  }
}
