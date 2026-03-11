// ignore_for_file: non_constant_identifier_names

import 'package:cloud_firestore/cloud_firestore.dart';

class TurfTemplate {
  final DocumentSnapshot docId;
  final String name;
  final String city;
  final List<dynamic> manager_ids;
  final List<dynamic> owner_ids;
  final String turfCode;
  final String location;
  final String getDirection;
  final String contactNumber;
  final String pricePerHour;
  final List<dynamic> facilities;
  final Map<String, dynamic> equipmentDetails;
  final String turfType;
  final String turfSize;
  final String turCategory;
  final String description;
  final Map<String, Map<String, String>> availability;
  final Timestamp createdAt;

  final List<String> availableSports;
  final List<dynamic> selectedImages;
  final List<dynamic> selectedDays;
  final List<dynamic> selectedHolidays;
  final List<dynamic> favTurfList;
  final double? latitude;
  final double? longitude;

  TurfTemplate(
      {required this.docId,
      required this.name,
      required this.city,
      required this.manager_ids,
      required this.owner_ids,
      required this.turfCode,
      required this.location,
      required this.getDirection,
      required this.contactNumber,
      required this.pricePerHour,
      required this.facilities,
      required this.equipmentDetails,
      required this.turfType,
      required this.turfSize,
      required this.turCategory,
      required this.description,
      required this.availability,
      required this.availableSports,
      required this.selectedImages,
      required this.selectedDays,
      required this.selectedHolidays,
      required this.favTurfList,
      required this.createdAt,
      this.latitude,
      this.longitude});

  factory TurfTemplate.fromFirestore(DocumentSnapshot doc) {
    var data = doc.data() as Map<String, dynamic>;
    Map<String, Map<String, String>> availability = {};
    if (data['turf_availability'] != null) {
      final availData = data['turf_availability'] as Map<String, dynamic>;
      availData.forEach((day, times) {
        if (times is Map) {
          availability[day] = {
            'start_time': times['start_time'] ?? '9:00 AM',
            'end_time': times['end_time'] ?? '6:00 PM',
          };
        }
      });
    }

    Map<String, dynamic> equipmentMap = {};
    if (data['equipment_details'] is Map) {
      // Ensure correct typing from Firestore
      equipmentMap = Map<String, dynamic>.from(data['equipment_details']);
    }

    return TurfTemplate(
      docId: doc,
      name: data['name'] as String? ?? '-',
      city: data['city'] as String? ?? '-',
      manager_ids: List<dynamic>.from(data['manager_id'] ?? []),
      favTurfList: List<dynamic>.from(data['fav_turf'] ?? []),
      owner_ids: List<String>.from(data['owner_ids'] ?? []),
      turfCode: data['turf_code'] as String? ?? '-',
      location: data['location'] as String? ?? '-',
      getDirection: data['get_direction'] as String? ?? '-',
      contactNumber: data['contact_number'] as String? ?? '-',
      pricePerHour: data['price_per_hour'] as String? ?? '-',
      facilities: List<String>.from(data['facilities'] ?? []),
      equipmentDetails: equipmentMap,
      turfType: data['turf_type'] as String? ?? '-',
      turfSize: data['turf_size'] as String? ?? '-',
      turCategory: data['turf_category'] as String? ?? '-',
      description: data['turf_description'] as String? ?? '-',
      availableSports: List<String>.from(data['turf_available_sports'] ?? []),
      selectedImages: List<String>.from(data['images'] ?? []),
      selectedDays: List<String>.from(data['turf_working_days'] ?? []),
      selectedHolidays: List<String>.from(data['turf_holidays'] ?? []),
      availability: availability,
      createdAt: data['created_at'] as Timestamp? ?? Timestamp.now(),
      latitude: data['latitude'] as double?,
      longitude: data['longitude'] as double?,
    );
  }
  List<String> get equipmentNames => equipmentDetails.keys.toList();
}
