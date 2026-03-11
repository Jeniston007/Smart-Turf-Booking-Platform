import 'package:turf/screens/admin/2turf_management/tabs/tornoment/details_controller/tournament_tab_controller.dart';
import 'package:turf/screens/admin/2turf_management/tabs/tornoment/templated_tour/team_template.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class TeamsListComponent extends StatefulWidget {
  const TeamsListComponent({
    super.key,
  });

  @override
  State<TeamsListComponent> createState() => _TeamsListComponentState();
}

class _TeamsListComponentState extends State<TeamsListComponent> {
  int selectedIndex = 0;
  @override
  Widget build(BuildContext context) {
    bool isPending(String playerName) {
      return playerName.trim().isEmpty ||
          playerName.toLowerCase().contains("turf");
    }

    TournamentTabController teamsListTabController =
        Get.find<TournamentTabController>();
    return Obx(() => Expanded(
            child: ListView.builder(
          itemCount: teamsListTabController.listofTeams.length,
          itemBuilder: (context, index) {
            Team currentTeam = teamsListTabController.listofTeams[index];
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
                teamsListTabController.updateTeamDetail(currentTeam);
                teamsListTabController.setPlayersList(currentTeam.id);
                teamsListTabController.toggleTab('teamDetails');
                teamsListTabController.toggleTab('playerList');
              },
              title: Text(
                currentTeam.teamName,
                style: TextStyle(
                  color: isPending(currentTeam.teamName)
                      ? Colors.redAccent.shade100
                      : Colors.green.shade900,
                ),
              ),
              trailing: const IconButton(
                  onPressed: null, icon: Icon(Icons.arrow_right_sharp)),
            );
          },
        )));
  }
}
