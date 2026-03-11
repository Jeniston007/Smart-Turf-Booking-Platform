// ignore_for_file: avoid_print, use_build_context_synchronously

import 'package:turf/screens/admin/2turf_management/tabs/tornoment/add_tornoment_screen.dart';
import 'package:turf/screens/admin/2turf_management/tabs/tornoment/templated_tour/tournoment_temp.dart';
import 'package:turf/screens/admin/2turf_management/tabs/tornoment/tornoment_view_screen.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';

class TournamentListScreen extends StatelessWidget {
  final String turfId;

  TournamentListScreen({super.key, required this.turfId});
  final currentUser = FirebaseAuth.instance.currentUser;
  Future<void> showDialogToDeleteTournament(
      BuildContext context, String tourId) async {
    return showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text("Delete Tournament"),
          content:
              const Text("Are you sure you want to delete this tournament?"),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text("Cancel"),
            ),
            TextButton(
              onPressed: () async {
                await deleteTournament(tourId)
                    .whenComplete(() => Navigator.of(context).pop());
              },
              child: const Text("Delete", style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );
  }

  Future<void> deleteTournament(String tourId) async {
    try {
      await FirebaseFirestore.instance
          .collection("Tournaments")
          .doc(tourId)
          .delete();
    } catch (e) {
      print("ERROR IN DELETE ACTION:$e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StreamBuilder(
        stream: FirebaseFirestore.instance
            .collection('Tournaments')
            .where('turf_id', isEqualTo: turfId)
            .snapshots(),
        builder: (context, AsyncSnapshot<QuerySnapshot> snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return Center(
                child: Text(
              'No tournaments available.',
              style: CustomTextStyle.bodyMedium(context)
                  .copyWith(color: Theme.of(context).colorScheme.onSurface),
            ));
          }

          return ListView.builder(
            itemCount: snapshot.data!.docs.length,
            itemBuilder: (context, index) {
              var tournament = snapshot.data!.docs[index];
              Tournament tournamentData = Tournament.fromMap(
                  tournament.data() as Map<String, dynamic>, tournament.id);
              return Card(
                margin: const EdgeInsets.all(8),
                child: ListTile(
                  title: Text(tournamentData.tourName),
                  subtitle: Text(
                      'Start Date: ${tournamentData.tourStartDate.toDate()}'),
                  trailing: IconButton(
                    onPressed: () =>
                        showDialogToDeleteTournament(context, tournament.id),
                    icon: const Icon(
                      Icons.delete,
                      color: Colors.red,
                    ),
                  ),
                  onTap: () {
                    Get.to(() => TournamentDetailScreen(
                          tournamentId: tournament.id,
                          turfId: turfId,
                        ));
                  },
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        child: const Icon(Icons.add),
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => AddTournamentScreen(turfId: turfId),
            ),
          );
        },
      ),
    );
  }
}
