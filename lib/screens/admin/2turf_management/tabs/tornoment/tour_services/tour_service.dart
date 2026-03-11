import 'package:turf/screens/admin/2turf_management/tabs/tornoment/templated_tour/tournoment_temp.dart';
import 'package:turf/screens/admin/2turf_management/tabs/tornoment/tour_services/tema_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

class TournamentService {
  final CollectionReference _tournamentCollection =
      FirebaseFirestore.instance.collection('Tournaments');

  final TeamService _teamService = TeamService();

  Future<void> createTournament(Tournament tournament) async {
    try {
      DocumentReference docRef = _tournamentCollection.doc();
      tournament.id = docRef.id;
      await docRef.set(tournament.toMap());
      await docRef.update(
          {'place_one_team': '', 'place_two_team': '', 'place_three_team': ''});

      // Call team creation after tournament is added
      await _teamService.createTeamsAndPlayers(
        tournament.id,
        tournament.tourTeamCount,
        tournament.tourTeamSize,
      );
    } catch (e) {
      debugPrint('Error creating tournament: $e');
      throw Exception('Failed to create tournament');
    }
  }

  Future<Tournament?> getTournamentById(String id) async {
    try {
      DocumentSnapshot doc = await _tournamentCollection.doc(id).get();
      if (doc.exists) {
        return Tournament.fromMap(doc.data() as Map<String, dynamic>, doc.id);
      }
      return null;
    } catch (e) {
      debugPrint('Error fetching tournament: $e');
      return null;
    }
  }

  Future<List<Tournament>> getAllTournaments() async {
    try {
      QuerySnapshot snapshot = await _tournamentCollection.get();
      return snapshot.docs
          .map((doc) =>
              Tournament.fromMap(doc.data() as Map<String, dynamic>, doc.id))
          .toList();
    } catch (e) {
      debugPrint('Error fetching tournaments: $e');
      return [];
    }
  }

  Future<void> updateTournament(Tournament tournament) async {
    try {
      await _tournamentCollection.doc(tournament.id).update(tournament.toMap());
    } catch (e) {
      debugPrint('Error updating tournament: $e');
      throw Exception('Failed to update tournament');
    }
  }

  Future<void> deleteTournament(String id) async {
    try {
      await _tournamentCollection.doc(id).delete();
    } catch (e) {
      debugPrint('Error deleting tournament: $e');
      throw Exception('Failed to delete tournament');
    }
  }
}
