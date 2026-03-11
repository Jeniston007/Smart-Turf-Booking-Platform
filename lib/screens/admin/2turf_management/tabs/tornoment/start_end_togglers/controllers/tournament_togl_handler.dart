import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class TourStartEndHandler extends GetxController {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  RxBool isStart = false.obs;
  RxBool isEnd = false.obs;
  String tournamentId;

  TourStartEndHandler(this.tournamentId);

  @override
  void onInit() {
    super.onInit();
    fetchTournamentStatus();
  }

  void fetchTournamentStatus() {
    _firestore
        .collection('Tournaments')
        .doc(tournamentId)
        .snapshots()
        .listen((snapshot) {
      if (snapshot.exists) {
        isStart.value = snapshot['is_started'] ?? false;
        isEnd.value = snapshot['is_ended'] ?? false;
      }
    });
  }

  Future<void> updateTournamentField(String field, bool value) async {
    await _firestore
        .collection('Tournaments')
        .doc(tournamentId)
        .update({field: value});
  }
void confirmStartTournament(BuildContext context) {
  showDialog(
    context: context,
    builder: (BuildContext dialogContext) {
      return AlertDialog(
        title: const Text("Start Tournament"),
        content: const Text("Are you sure? This action cannot be undone."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () {
              updateTournamentField("is_started", true);
              Navigator.pop(dialogContext);
              
              // Show success message using ScaffoldMessenger
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text("Tournament has started successfully!"),
                  backgroundColor: Colors.green,
                  duration: Duration(seconds: 3),
                ),
              );
            },
            child: const Text("Confirm"),
          ),
        ],
      );
    },
  );
}

void confirmEndTournament(BuildContext context) {
  showDialog(
    context: context,
    builder: (BuildContext dialogContext) {
      return AlertDialog(
        title: const Text("End Tournament"),
        content: const Text("Are you sure? This action cannot be undone."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () {
              updateTournamentField("is_ended", true);
              Navigator.pop(dialogContext);
              
              // Show success message using ScaffoldMessenger
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text("Tournament has ended successfully!"),
                  backgroundColor: Colors.red,
                  duration: Duration(seconds: 3),
                ),
              );
            },
            child: const Text("Confirm"),
          ),
        ],
      );
    },
  );
}

}
