import 'package:cloud_firestore/cloud_firestore.dart';

class Tournament {
  String id;
  String turfId;
  List<String> tourBanners;
  String tourName;
  String tourDescription;
  String tourRules;
  String tourSport;
  String tourPlaceType;
  String organizedBy;
  Timestamp tourBookingDateStart;
  Timestamp tourBookingDateEnd;
  Timestamp tourStartDate;
  String tourStartTime;
  String tourPlayerAgeGroup;
  int tourTeamCount;
  int tourTeamSize;
  double tourEntryFeePerTeam;
  bool isstarted;
  bool isended;

  String priceOne;
  String priceTwo;
  String priceThree;
  String totalPricePool;


  Tournament({
    this.id = '',
    required this.turfId,
    required this.tourBanners,
    required this.tourName,
    required this.tourDescription,
    required this.tourRules,
    required this.tourSport,
    required this.tourPlaceType,
    required this.organizedBy,
    required this.tourBookingDateStart,
    required this.tourBookingDateEnd,
    required this.tourStartDate,
    required this.tourStartTime,
    required this.tourPlayerAgeGroup,
    required this.tourTeamCount,
    required this.tourTeamSize,
    required this.tourEntryFeePerTeam,
    required this.isstarted,
    required this.isended,
    required this.priceOne,
    required this.priceTwo,
    required this.priceThree,
    required this.totalPricePool,
  });

  factory Tournament.fromMap(Map<String, dynamic> map, String documentId) {
    return Tournament(
      id: documentId,
      turfId: map['turf_id'] ?? '',
      tourBanners: List<String>.from(map['tour_banners'] ?? []),
      tourName: map['tour_name'] ?? '',
      tourDescription: map['tour_description'] ?? '',
      tourRules: map['tour_rules'] ?? '',
      tourSport: map['tour_sport'] ?? '',
      tourPlaceType: map['tour_place_type'] ?? '',
      organizedBy: map['organized_by'] ?? '',
      tourBookingDateStart: map['tour_booking_date_start'] ?? Timestamp.now(),
      tourBookingDateEnd: map['tour_booking_date_end'] ?? Timestamp.now(),
      tourStartDate: map['tour_start_date'] ?? Timestamp.now(),
      tourStartTime: map['tour_start_time'] ?? '',
      tourPlayerAgeGroup: map['tour_player_age_group'] ?? '',
      tourTeamCount: map['tour_team_count'] ?? 0,
      tourTeamSize: map['tour_team_size'] ?? 0,
      tourEntryFeePerTeam: (map['tour_entry_fee_per_team'] ?? 0.0).toDouble(),
      isstarted: map['is_started'] ?? false,
      isended: map['is_ended'] ?? false,
      priceOne: map['price_one']??'00',
      priceTwo: map['price_two']??'00',
      priceThree: map['price_three']??'00',
      totalPricePool: map['total_price_pool']??'00',

    );
  }

  Map<String, dynamic> toMap() {
    return {
      'turf_id': turfId,
      'tour_banners': tourBanners,
      'tour_name': tourName,
      'tour_description': tourDescription,
      'tour_rules': tourRules,
      'tour_sport': tourSport,
      'tour_place_type': tourPlaceType,
      'organized_by': organizedBy,
      'tour_booking_date_start': tourBookingDateStart,
      'tour_booking_date_end': tourBookingDateEnd,
      'tour_start_date': tourStartDate,
      'tour_start_time': tourStartTime,
      'tour_player_age_group': tourPlayerAgeGroup,
      'tour_team_count': tourTeamCount,
      'tour_team_size': tourTeamSize,
      'tour_entry_fee_per_team': tourEntryFeePerTeam,
      'is_started': isstarted,
      'is_ended': isended,
      'price_one':priceOne,'price_two':priceTwo,'price_three':priceThree,'total_price_pool':totalPricePool,

    };
  }
  
  Future<void> saveToFirestore() async {
    final docRef = FirebaseFirestore.instance.collection('Tournaments').doc();
    id = docRef.id;
    await docRef.set(toMap());
  }
}
