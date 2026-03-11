import 'package:turf/screens/admin/2turf_management/tabs/tornoment/details_controller/tournament_tab_controller.dart';
import 'package:turf/screens/admin/2turf_management/tabs/tornoment/templated_tour/player_template.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class PlayersListComponent extends StatefulWidget {
  const PlayersListComponent({super.key});

  @override
  State<PlayersListComponent> createState() => _PlayersListComponentState();
}

class _PlayersListComponentState extends State<PlayersListComponent> {
  int selectedIndex = 0;
  bool isPending(String playerName) {
    return playerName.trim().isEmpty ||
        playerName.toLowerCase().contains("turf");
  }

  @override
  Widget build(BuildContext context) {
    TournamentTabController playerListTabController =
        Get.find<TournamentTabController>();

    return Obx(() => Expanded(
          child: ListView.builder(
            itemCount: playerListTabController.listofPlayers.length,
            itemBuilder: (context, index) {
              Player currentPlayer =
                  playerListTabController.listofPlayers[index];
              return ListTile(
                selected: selectedIndex == index,
                selectedColor: Colors.blue,
                shape: Border(
                    left: selectedIndex == index
                        ? const BorderSide(width: 5, color: Colors.purple)
                        : const BorderSide(width: 0, color: Colors.white)),
                onTap: () {
                  setState(() {
                    selectedIndex = index;
                  });
                  playerListTabController.updatePlayerDetail(currentPlayer);
                  playerListTabController.toggleTab('playerDetails');
                },
                title: Text(
                  currentPlayer.playerName,
                  style: TextStyle(
                    color: isPending(currentPlayer.playerName)
                        ? Colors.redAccent.shade100
                        : Colors.green.shade100,
                  ),
                ),
                // subtitle: Text(currentPlayer.playerNumber.toString()),
                trailing: IconButton(
                  onPressed: () {},
                  icon: const Icon(Icons.arrow_right_sharp),
                ),
              );
            },
          ),
        ));
  }
}
