// ignore_for_file: unnecessary_null_comparison

import 'package:turf/screens/admin/2turf_management/tabs/tornoment/details_controller/tournament_tab_controller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class TeamDetailsComponent extends StatelessWidget {
  const TeamDetailsComponent({super.key});

  @override
  Widget build(BuildContext context) {
    TournamentTabController teamDetailTabController =
        Get.find<TournamentTabController>();

    return Obx(() {
      final team = teamDetailTabController.team.value;
      if (team == null) {
        return const Expanded(child: Center(child: Text("No team selected")));
      }

      return Expanded(
        child: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildDetailRow('Team Name', team.teamName),
              _buildDetailRow('From', team.teamFrom),
              _buildDetailRow('Registered By', team.registeredBy),
              _buildDetailRow('Contact', team.contactNumber),
              _buildDetailRow(
                  'Registered On',
                  team.registeredOn != null
                      ? team.registeredOn.toDate().toString().split(' ')[0]
                      : 'N/A'),
              _buildDetailRow('Paid', team.isPaid ? 'Yes' : 'No'),
              _buildDetailRow('Capton Name', team.captainName),
            ],
          ),
        ),
      );
    });
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        children: [
          Text(
            '$label: ',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          Expanded(child: Text(value, overflow: TextOverflow.ellipsis)),
        ],
      ),
    );
  }
}
