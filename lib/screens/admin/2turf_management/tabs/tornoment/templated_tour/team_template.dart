import 'package:cloud_firestore/cloud_firestore.dart';

class Team {
  String id;
  int teamNo;
  String teamName;
  String teamFrom;
  bool isPaid;
  Timestamp registeredOn;
  String registeredBy;
  String contactNumber;
  String captainEmail;
  String captainName;
  int winCount;
  int loseCount;

  Team({
    this.id = '',
    required this.teamNo,
    required this.teamName,
    required this.teamFrom,
    this.isPaid = false,
    required this.registeredOn,
    required this.registeredBy,
    required this.contactNumber,
    required this.captainName,
    required this.captainEmail,
    required this.winCount,
    required this.loseCount,

  });

  Map<String, dynamic> toMap() {
    return {
      'team_no': teamNo,
      'team_name': teamName,
      'team_from': teamFrom,
      'is_paid': isPaid,
      'registered_on_date': registeredOn.toDate(),
      'registered_by': registeredBy,
      'contact_number': contactNumber,
      'captain_email':captainEmail,
      'captain_name': captainName,
      'lose_count':loseCount,'win_count':winCount
    };
  }

  factory Team.fromMap(Map<String, dynamic> map, String id) {
    return Team(
      id: id ?? "",
      teamNo: map['team_no'],
      teamName: map['team_name'],
      teamFrom: map['team_from'],
      isPaid: map['is_paid'] ?? false,
      registeredOn: (map['registered_on_date'] as Timestamp),
      registeredBy: map['registered_by'],
      contactNumber: map['contact_number'],
      captainEmail: map['captain_email'],
      captainName: map['captain_name'],
      winCount: map['win_count'] as int,
      loseCount: map['lose_count'] as int
    );
  }
}
