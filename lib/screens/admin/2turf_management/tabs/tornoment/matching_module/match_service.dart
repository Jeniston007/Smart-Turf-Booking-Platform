// ignore_for_file: avoid_print

import 'package:turf/screens/admin/2turf_management/tabs/tornoment/templated_tour/match_templdate.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class MatchTemplateService {
  final String tourId;
  late final CollectionReference _matchTemplateCollection;

  MatchTemplateService({required this.tourId}) {
    _matchTemplateCollection = FirebaseFirestore.instance
        .collection('Tournaments')
        .doc(tourId)
        .collection('Matches');
  }

  // Add a new Match Template
  Future<String> addMatchTemplate(MatchTemplate matchTemplate) async {
    try {
      DocumentReference docRef =
          await _matchTemplateCollection.add(matchTemplate.toMap());
      return docRef.id; // Return MatchTemplate ID
    } catch (e) {
      print("Error adding MatchTemplate: $e");
      return "";
    }
  }

  Future<void> updateMatchTemplate(
      String matchTemplateId, MatchTemplate matchTemplate) async {
    try {
      await _matchTemplateCollection.doc(matchTemplateId).update({
        'match_name': matchTemplate.matchName,
        'team_one_name': matchTemplate.teamOnename,
        'team_two_name': matchTemplate.teamTwoname,
        'start_time': matchTemplate.startTime,
        'end_time': matchTemplate.endTime,
      });
    } catch (e) {
      print("Error updating MatchTemplate: $e");
    }
  }

  Future<void> updateMatchStatus(
      String matchTemplateId, MatchTemplate matchTemplate) async {
    try {
      await _matchTemplateCollection.doc(matchTemplateId).update({
        'is_started': matchTemplate.matchName,
      });
    } catch (e) {
      print("Error updating MatchTemplate: $e");
    }
  }

  Future<void> deleteMatchTemplate(String matchTemplateId) async {
    try {
      await _matchTemplateCollection.doc(matchTemplateId).delete();
    } catch (e) {
      print("Error deleting MatchTemplate: $e");
    }
  }

  Future<MatchTemplate?> getMatchTemplateById(String matchTemplateId) async {
    try {
      DocumentSnapshot doc =
          await _matchTemplateCollection.doc(matchTemplateId).get();
      if (doc.exists) {
        return MatchTemplate.fromMap(
            doc.data() as Map<String, dynamic>, doc.id);
      }
    } catch (e) {
      print("Error fetching MatchTemplate: $e");
    }
    return null;
  }

  Stream<List<MatchTemplate>> getMatchTemplatesStream() {
    return _matchTemplateCollection.snapshots().map((snapshot) {
      return snapshot.docs
          .map((doc) =>
              MatchTemplate.fromMap(doc.data() as Map<String, dynamic>, doc.id))
          .toList();
    });
  }
}
