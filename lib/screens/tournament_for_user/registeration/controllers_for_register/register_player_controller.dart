import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class PlayerUpdateController extends GetxController {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final String tournamentId;
  final String teamId;
  final String playerId;

  RxBool isLoading = false.obs;
  Rxn<Map<String, dynamic>> player = Rxn<Map<String, dynamic>>();

  TextEditingController nameController = TextEditingController();
  TextEditingController ageController = TextEditingController();
  TextEditingController genderController = TextEditingController();
  TextEditingController roleController = TextEditingController();
  TextEditingController weightController = TextEditingController();
  TextEditingController fromController = TextEditingController();
  TextEditingController numberController = TextEditingController();
  TextEditingController phoneController = TextEditingController();

  RxString selectedPlayerEmail = "".obs;
  RxString selectedPlayerName = "".obs;
  RxString selectedPlayerDocId = "".obs;

  List<Map<String, String>> usersList = [];
  List<Map<String, String>> filteredUsersList = [];

  PlayerUpdateController({
    required this.tournamentId,
    required this.teamId,
    required this.playerId,
  });

  @override
  void onInit() {
    super.onInit();
    fetchPlayerDetails();
    fetchUsers();
  }

  Future<void> fetchPlayerDetails() async {
    try {
      isLoading.value = true;
      final doc = await _firestore
          .collection('Tournaments')
          .doc(tournamentId)
          .collection('Teams')
          .doc(teamId)
          .collection('Players')
          .doc(playerId)
          .get();

      if (!doc.exists) {
        print("❌ Player document not found!");
        return;
      }

      final data = doc.data()!;
      player.value = data;

      nameController.text = data['player_name'] ?? '';
      ageController.text = data['player_age'].toString();
      genderController.text = data['player_gender'] ?? '';
      roleController.text = data['player_role_in_team'] ?? '';
      weightController.text = data['player_weight'].toString();
      fromController.text = data['player_from'] ?? '';
      numberController.text = data['player_number'].toString();
      phoneController.text = data['player_phone_number'] ?? '';

      selectedPlayerName.value = data['player_name'] ?? '';
      selectedPlayerDocId.value = data['user_docid'] ?? '';

      print("✅ Player details fetched successfully!");
    } catch (e) {
      print("🔥 Error fetching player details: $e");
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> fetchUsers() async {
    try {
      isLoading.value = true;

      QuerySnapshot usersSnapshot = await _firestore
          .collection('Users')
          .where('user_type', isEqualTo: 'User')
          .get();

      usersList = usersSnapshot.docs
          .map((doc) => {
                'name': doc['name']?.toString() ?? "",
                'email': doc['email']?.toString() ?? "",
                'uid': doc.id,
              })
          .toList();

      filteredUsersList = List.from(usersList);
    } catch (e) {
      Get.snackbar("Error", "Error fetching users: ${e.toString()}");
    } finally {
      isLoading.value = false;
    }
  }

  void filterUsers(String query) {
    filteredUsersList = query.isEmpty
        ? List.from(usersList)
        : usersList
            .where((user) =>
                user['name']!.toLowerCase().contains(query.toLowerCase()) ||
                user['email']!.toLowerCase().contains(query.toLowerCase()))
            .toList();
    update();
  }

  void selectPlayer(Map<String, String> pickedPlayer) {
    nameController.text = pickedPlayer['name']!;
    selectedPlayerEmail.value = pickedPlayer['email']!;
    selectedPlayerDocId.value = pickedPlayer['uid']!;
    filteredUsersList.clear();
    update();
  }

  Future<void> updatePlayer(BuildContext context) async {
    if (nameController.text.isEmpty ||
        ageController.text.isEmpty ||
        phoneController.text.isEmpty ||
        selectedPlayerEmail.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('❌ Please fill all fields correctly')),
      );
      return;
    }

    if (nameController.text.toLowerCase().contains("turf")) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("❌ Player name cannot contain 'turf'")),
      );
      return;
    }

    try {
      isLoading.value = true;

      // 🔹 Fetch existing player UIDs from the team
      QuerySnapshot playersSnapshot = await _firestore
          .collection('Tournaments')
          .doc(tournamentId)
          .collection('Teams')
          .doc(teamId)
          .collection('Players')
          .get();

      List<String> existingPlayerUids = playersSnapshot.docs
          .map((doc) => doc['user_docid'].toString())
          .toList();

      // 🔹 Check if player already exists in the team
      if (existingPlayerUids.contains(selectedPlayerDocId.value)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text("❌ Player is already registered in this team!")),
        );
        return;
      }

      // 🔹 Proceed with update if player does not exist
      await _firestore
          .collection('Tournaments')
          .doc(tournamentId)
          .collection('Teams')
          .doc(teamId)
          .collection('Players')
          .doc(playerId)
          .update({
        'player_name': nameController.text,
        'player_age': int.tryParse(ageController.text) ?? 0,
        'player_gender': genderController.text,
        'player_role_in_team': roleController.text,
        'player_weight': double.tryParse(weightController.text) ?? 0.0,
        'player_from': fromController.text,
        'player_number': int.tryParse(numberController.text) ?? 0,
        'player_phone_number': phoneController.text,
        'user_docid': selectedPlayerDocId.value,
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('✅ Player updated successfully!')),
      );
      Get.back();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('🔥 Error updating player: $e')),
      );
    } finally {
      isLoading.value = false;
    }
  }
}
