class Player {
  String id;
  String userDocid;
  String playerName;
  String playerGender;

  int playerAge;
  int playerWeight;
  String playerFrom;
  int playerNumber;
  String playerPhoneNumber;
  String playerReview;
  String playerRole;

  Player({
    this.id = '',
    required this.userDocid,
    required this.playerName,
    required this.playerGender,
    required this.playerAge,
    required this.playerWeight,
    required this.playerFrom,
    required this.playerNumber,
    required this.playerPhoneNumber,
    required this.playerReview,
    required this.playerRole,
  });

  Map<String, dynamic> toMap() {
    return {
      'user_docid': userDocid,
      'player_name': playerName,
      'player_age': playerAge,
      'player_gender': playerGender,
      'player_role_in_team': playerRole,
      'player_weight': playerWeight,
      'player_from': playerFrom,
      'player_number': playerNumber,
      'player_phone_number': playerPhoneNumber,
      'player_review': playerReview
    };
  }

  factory Player.fromMap(Map<String, dynamic> map, String id) {
    return Player(
      id: id,
      userDocid: map['user_docid'] ?? '',
      playerName: map['player_name'] ?? 'Unknown',
      playerGender: map['player_gender'] ?? '',
      playerAge: map['player_age'] is int
          ? map['player_age']
          : int.tryParse(map['player_age'].toString()) ?? 0,
      playerWeight: map['player_weight'] is int
          ? map['player_weight']
          : int.tryParse(map['player_weight'].toString()) ?? 0,
      playerFrom: map['player_from'] ?? '',
      playerNumber: map['player_number'] is int
          ? map['player_number']
          : int.tryParse(map['player_number'].toString()) ?? 0,
      playerPhoneNumber: map['player_phone_number'] ?? '',
      playerReview: map['player_review'] ?? '',
      playerRole: map['player_role_in_team'] ?? '',
    );
  }
}
