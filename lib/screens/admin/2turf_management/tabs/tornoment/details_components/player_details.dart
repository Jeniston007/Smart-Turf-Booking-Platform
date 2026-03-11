import 'package:turf/screens/admin/2turf_management/tabs/tornoment/details_controller/tournament_tab_controller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class PlayerDetailsComponent extends StatelessWidget {
  const PlayerDetailsComponent({super.key});

  @override
  Widget build(BuildContext context) {
    TournamentTabController playerdetailsTabController =
        Get.find<TournamentTabController>();

    return Obx(() {
      final player = playerdetailsTabController.player.value;

      // Handle null player case
      if (player == null) {
        return const Expanded(
          child: Center(
            child: Text(
              "No player selected",
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
        );
      }

      return Expanded(
        child: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Column(
            children: [
              _buildDetailRow("Name", player.playerName),
              _buildDetailRow("Player No", player.playerNumber.toString()),
              _buildDetailRow("Contact", player.playerPhoneNumber),
              _buildDetailRow("From", player.playerFrom),
              _buildDetailRow("Gender", player.playerGender),
              _buildDetailRow("Role", player.playerRole),
              _buildDetailRow("Age", player.playerAge.toString()),
              _buildDetailRow("Weight", player.playerWeight.toString()),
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
          Expanded(
            child: Text(value, overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    );
  }
}
