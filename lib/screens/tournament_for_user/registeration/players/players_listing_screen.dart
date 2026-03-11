import 'package:turf/components/loading_progress_indicator.dart';
import 'package:turf/screens/admin/2turf_management/tabs/tornoment/templated_tour/player_template.dart';
import 'package:turf/screens/tournament_for_user/registeration/players/player_register_screen.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class TeamDetailsPlayersListScreen extends StatelessWidget {
  final String tournamentId;
  final String teamId;
  final List<String> listofExsistingPlayername;
  final bool isplayer;

  const TeamDetailsPlayersListScreen(
      {super.key,
      required this.tournamentId,
      required this.teamId,
      required this.listofExsistingPlayername,
      required this.isplayer});

  /// **Determine Player Status**
  String getPlayerStatus(String playerName) {
    return (playerName.contains("turf") || playerName.isEmpty)
        ? "Pending"
        : "Updated";
  }

  /// **Navigate to Update Player Screen**
  void _navigateToUpdateScreen(BuildContext context, Player player) {
    Get.to(() => PlayerUpdateScreen(
          tournamentId: tournamentId,
          teamId: teamId,
          playerId: player.id,
          playerNames: listofExsistingPlayername,
        ));
  }

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection("Tournaments")
            .doc(tournamentId)
            .collection("Teams")
            .doc(teamId)
            .collection("Players")
            .orderBy('player_number', descending: false)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: LoadingProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text("No players found"));
          }

          List<Player> players = snapshot.data!.docs
              .map((doc) =>
                  Player.fromMap(doc.data() as Map<String, dynamic>, doc.id))
              .toList();

          return ListView.builder(
            itemCount: players.length,
            itemBuilder: (context, index) {
              final player = players[index];
              String status = getPlayerStatus(player.playerName);

              return _buildPlayerCard(context, player, status);
            },
          );
        },
      ),
    );
  }

  /// **Reusable Player Card**
  Widget _buildPlayerCard(BuildContext context, Player player, String status) {
    /// **Check if player status is pending**
    bool isPending(String playerName) {
      return playerName.trim().isEmpty ||
          playerName.toLowerCase().contains("turf");
    }

    return Card(
      child: ListTile(
        onTap: () {
          isPending(player.playerName) && !isplayer
              ? _navigateToUpdateScreen(context, player)
              : _showPlayerDetails(context, player);
        },
        title: Text(
          player.playerName,
          style: CustomTextStyle.bodyMedium(context).copyWith(
            color: Theme.of(context).colorScheme.onSurface,
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Text(
          player.playerRole,
          style: CustomTextStyle.bodyMedium(context).copyWith(
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        trailing: Text(
          status,
          style: CustomTextStyle.bodySmall(context).copyWith(
            color: status == "Pending" ? Colors.red : Colors.green,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  /// **Show Player Details in Dialog**
  void _showPlayerDetails(BuildContext context, Player player) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          player.playerName,
          style: CustomTextStyle.bodyLarge(context).copyWith(
            fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _playerDetailRow(context, "Role", player.playerRole),
            _playerDetailRow(context, "Age", player.playerAge.toString()),
            _playerDetailRow(context, "Weight", player.playerWeight.toString()),
            _playerDetailRow(context, "Gender", player.playerGender),
            _playerDetailRow(context, "From", player.playerFrom),
            _playerDetailRow(context, "Phone", player.playerPhoneNumber),
            // _playerDetailRow("Review", player.playerReview),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Close"),
          ),
        ],
      ),
    );
  }

  /// **Reusable Detail Row Widget**
  Widget _playerDetailRow(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Text(
            "$label: ",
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
                )),
          ),
        ],
      ),
    );
  }
}
