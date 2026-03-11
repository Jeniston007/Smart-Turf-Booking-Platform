import 'package:cloud_firestore/cloud_firestore.dart';

class MatchTemplate {
  String id;
  String matchName;
  String teamOnename;
  String teamTwoname;
  String winner;
  String loser;
  String teamOneScore;
  String teamTwoScore;
  Timestamp startTime;
  Timestamp endTime;
  bool isStarted; 
  bool isEnded;  

  MatchTemplate({
    this.id = '',
    required this.matchName,
    required this.teamOnename,
    required this.teamTwoname,
    required this.winner,
    required this.loser,
    required this.teamOneScore,
    required this.teamTwoScore,
    required this.startTime,
    required this.endTime,
    required this.isStarted, // 🔹 Initialize new field
    required this.isEnded,   // 🔹 Initialize new field
  });

  Map<String, dynamic> toMap() {
    return {
      'match_name': matchName,
      'team_one_name': teamOnename,
      'team_two_name': teamTwoname,
      'winner': winner,
      'loser': loser,
      'team_one_score': teamOneScore,
      'team_two_score': teamTwoScore,
      'start_time': startTime,
      'end_time': endTime,
      'is_started': isStarted, 
      'is_ended': isEnded,     
    };
  }

  factory MatchTemplate.fromMap(Map<String, dynamic> map, String id) {
    return MatchTemplate(
      id: id,
      matchName: map['match_name'] ?? '',
      teamOnename: map['team_one_name'] ?? '',
      teamTwoname: map['team_two_name'] ?? '',
      winner: map['winner'] ?? '',
      loser: map['loser'] ?? '',
      teamOneScore: map['team_one_score'] ?? '0',
      teamTwoScore: map['team_two_score'] ?? '0',
      startTime: map['start_time'] ?? Timestamp.now(),
      endTime: map['end_time'] ?? Timestamp.now(),
      isStarted: map['is_started'] ?? false, // 🔹 Parse new field
      isEnded: map['is_ended'] ?? false,     // 🔹 Parse new field
    );
  }
}
