import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

class TeamService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<void> createTeamsAndPlayers(
      String tournamentId, int teamCount, int teamSize) async {
    try {
      CollectionReference teamsCollection = _firestore
          .collection('Tournaments')
          .doc(tournamentId)
          .collection('Teams');

      for (int i = 0; i < teamCount; i++) {
        DocumentReference teamDoc = teamsCollection.doc();
        await teamDoc.set({
          'team_no': i + 1,
          'team_name': 'turf Team ${i + 1}',
          'team_from': '',
          'is_paid': false,
          'registered_on_date': Timestamp.now(),
          'registered_by': '',
          'contact_number': '',
          'captain_name': '',
          'captain_email': '',
          'win_count': 0,
          'lose_count': 0
        });

        CollectionReference playersCollection = teamDoc.collection('Players');
        for (int j = 0; j < teamSize; j++) {
          await playersCollection.doc().set({
            'user_docid': '',
            'player_name': 'turf Player ${j + 1}',
            'player_age': 0,
            'player_gender': '',
            'player_role_in_team': '',
            'player_weight': 0,
            'player_from': '',
            'player_number': j + 1,
            'player_phone_number': '',
            'player_review': ''
          });
        }
      }
    } catch (e) {
      debugPrint('Error creating teams and players: $e');
      throw Exception('Failed to create teams and players');
    }
  }
}
