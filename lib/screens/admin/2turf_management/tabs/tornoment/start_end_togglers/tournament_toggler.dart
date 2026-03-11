import 'package:turf/screens/admin/2turf_management/tabs/tornoment/start_end_togglers/controllers/tournament_togl_handler.dart';
import 'package:turf/theme/gradiant_elevated_button.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class TournamentStartEndToggler extends StatelessWidget {
  final String tournamentId;
  const TournamentStartEndToggler({super.key, required this.tournamentId});

  @override
  Widget build(BuildContext context) {
    final TourStartEndHandler controller =
        Get.put(TourStartEndHandler(tournamentId));

    return Obx(() {
      if (!controller.isStart.value) {
        // Tournament not started yet
        return GradientButton(
          onPressed: () {
            controller.confirmStartTournament(context);
          },
          widget: const Text("Start Tournament"),
        );
      } else if (!controller.isEnd.value) {
        // Tournament started but not ended
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text("Start"),
            Switch(
              value: controller.isEnd.value,
              onChanged: (value) {
                if (value) {
                  controller.confirmEndTournament(context);
                }
              },
            ),
            const Text("End"),
          ],
        );
      } else {
        // Tournament ended
        return const Text(
          "This tournament has officially ended.",
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        );
      }
    });
  }
}
