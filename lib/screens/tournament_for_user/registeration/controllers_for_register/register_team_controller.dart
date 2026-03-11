// ignore_for_file: avoid_print, use_build_context_synchronously

import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_cashfree_pg_sdk/api/cfpayment/cfwebcheckoutpayment.dart';
import 'package:flutter_cashfree_pg_sdk/api/cfpaymentgateway/cfpaymentgatewayservice.dart';
import 'package:flutter_cashfree_pg_sdk/api/cfsession/cfsession.dart';
import 'package:flutter_cashfree_pg_sdk/utils/cfenums.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;

class TeamController extends GetxController {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  String tournamentId;
  String teamId;
  BuildContext context;
  bool isLoading = false;
  bool isPhoneNumberValid = true;
  bool showUserList = false;

  String teamName = "";
  String teamFrom = "";
  String contactNumber = "";
  double amount = 0;
  Map<String, String>? selectedCaptain;
  List<Map<String, String>> usersList = [];
  List<Map<String, String>> filteredUsersList = [];
  final currentUser = FirebaseAuth.instance.currentUser;
  TextEditingController teamNameController = TextEditingController();
  TextEditingController teamFromController = TextEditingController();
  TextEditingController phoneNumberController = TextEditingController();
  TextEditingController captainController = TextEditingController();

  TeamController(this.tournamentId, this.teamId, this.context);

  @override
  void onInit() {
    super.onInit();
    fetchTeamDetails();
    fetchUsers();
    fetchTeamRegisterPrice();
  }

  Future<void> fetchTeamDetails() async {
    try {
      isLoading = true;
      update();

      DocumentSnapshot teamDoc = await _firestore
          .collection('Tournaments')
          .doc(tournamentId)
          .collection('Teams')
          .doc(teamId)
          .get();

      if (teamDoc.exists) {
        Map<String, dynamic> data = teamDoc.data() as Map<String, dynamic>;

        teamName = data['team_name'] ?? "";
        teamFrom = data['team_from'] ?? "";
        contactNumber = data['contact_number'] ?? "";

        teamNameController.text = teamName;
        teamFromController.text = teamFrom;
        phoneNumberController.text = contactNumber;

        if (data['captain_email'] != null && data['captain_name'] != null) {
          selectedCaptain = {
            'name': data['captain_name'],
            'email': data['captain_email'],
          };
          captainController.text = selectedCaptain!['name']!;
        } else {
          selectedCaptain = null;
        }
      }
    } catch (e) {
      Get.snackbar("Error", "Error fetching team details: ${e.toString()}");
    } finally {
      isLoading = false;
      update();
    }
  }

  Future<void> fetchUsers() async {
    try {
      isLoading = true;
      update();

      QuerySnapshot usersSnapshot = await _firestore
          .collection('Users')
          .where('user_type', isEqualTo: 'User')
          .get();

      usersList = usersSnapshot.docs
          .map((doc) => {
                'name': doc['name']?.toString() ?? "",
                'email': doc['email']?.toString() ?? "",
              })
          .toList();

      filteredUsersList = List.from(usersList);
    } catch (e) {
      Get.snackbar("Error", "Error fetching users: ${e.toString()}");
    } finally {
      isLoading = false;
      update();
    }
  }

  Future<void> fetchTeamRegisterPrice() async {
    try {
      isLoading = true;
      update();

      final docSnapshot =
          await _firestore.collection('Tournaments').doc(tournamentId).get();

      if (docSnapshot.exists && docSnapshot.data() != null) {
        amount =
            (docSnapshot.data()?['tour_entry_fee_per_team'] ?? 0) as double;
      } else {
        amount = 0; // Default value if the field doesn't exist
      }
    } catch (e) {
      Get.snackbar(
          "Error", "Error fetching team registration price: ${e.toString()}");
    } finally {
      isLoading = false;
      update();
    }
  }

  void filterUsers(String query) {
    if (query.isEmpty) {
      filteredUsersList = List.from(usersList);
    } else {
      filteredUsersList = usersList
          .where((user) =>
              user['name']!.toLowerCase().contains(query.toLowerCase()) ||
              user['email']!.toLowerCase().contains(query.toLowerCase()))
          .toList();
    }
    update();
  }

  void selectCaptain(Map<String, String> captain) {
    selectedCaptain = captain;
    captainController.text = captain['name']!;
    update();
  }

  void clearCaptainSelection() {
    selectedCaptain = null;
    captainController.clear();
    update();
  }

  void validatePhoneNumber(String value) {
    isPhoneNumberValid = RegExp(r'^\d{10}$').hasMatch(value);
    update();
  }

  Future<void> updateTeamDetails(BuildContext context) async {
    if (teamNameController.text.isEmpty ||
        teamFromController.text.isEmpty ||
        phoneNumberController.text.isEmpty ||
        selectedCaptain == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('❌ Please fill all fields correctly')),
      );
      return;
    }

    String newTeamName = teamNameController.text.trim().toLowerCase();
    String newCaptainEmail = selectedCaptain!['email'] ?? '';

    // Check if the team name contains "turf"
    if (newTeamName.contains("turf")) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("❌ Team name cannot contain 'turf'")),
      );
      return;
    }

    try {
      isLoading = true;
      update();

      // **Check if the team name already exists**
      QuerySnapshot existingTeams = await _firestore
          .collection('Tournaments')
          .doc(tournamentId)
          .collection('Teams')
          .where('team_name', isEqualTo: newTeamName)
          .get();

      if (existingTeams.docs.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('❌ This team name is already taken!')),
        );
        return;
      }

      // **Check if the captain is already leading another team**
      QuerySnapshot existingCaptain = await _firestore
          .collection('Tournaments')
          .doc(tournamentId)
          .collection('Teams')
          .where('captain_email', isEqualTo: newCaptainEmail)
          .get();

      if (existingCaptain.docs.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('❌ This captain is already leading a team!')),
        );
        return;
      }

      // **Update the team details**
      await _firestore
          .collection('Tournaments')
          .doc(tournamentId)
          .collection('Teams')
          .doc(teamId)
          .update({
        'team_name': teamNameController.text,
        'team_from': teamFromController.text,
        'registered_by': newCaptainEmail,
        'registered_on_date': Timestamp.now(),
        'contact_number': phoneNumberController.text,
        'captain_email': newCaptainEmail,
        'captain_name': selectedCaptain!['name'],
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('✅ Team details updated successfully!')),
      );
      Get.back();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text("❌ Error updating team details: ${e.toString()}")),
      );
    } finally {
      isLoading = false;
      update();
    }
  }

  //payment handler functions
  void _handlePaymentError(response) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Payment Failed! Error: ${response.message}')),
    );
  }

  void initiatePayment() async {
    if (teamNameController.text.isEmpty ||
        teamFromController.text.isEmpty ||
        phoneNumberController.text.isEmpty ||
        selectedCaptain == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('❌ Please fill all fields correctly')),
      );
      return;
    }

    String newTeamName = teamNameController.text.trim().toLowerCase();
    String newCaptainEmail = selectedCaptain!['email'] ?? '';

    // Check if the team name contains "turf"
    if (newTeamName.contains("turf")) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("❌ Team name cannot contain 'turf'")),
      );
      return;
    }

    try {
      isLoading = true;
      update();

      // **Check if the team name already exists**
      QuerySnapshot existingTeams = await _firestore
          .collection('Tournaments')
          .doc(tournamentId)
          .collection('Teams')
          .where('team_name', isEqualTo: newTeamName)
          .get();

      if (existingTeams.docs.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('❌ This team name is already taken!')),
        );
        return;
      }

      // **Check if the captain is already leading another team**
      QuerySnapshot existingCaptain = await _firestore
          .collection('Tournaments')
          .doc(tournamentId)
          .collection('Teams')
          .where('captain_email', isEqualTo: newCaptainEmail)
          .get();

      if (existingCaptain.docs.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('❌ This captain is already leading a team!')),
        );
        return;
      }

      print("🔄 Fetching user contact number...");

      // Fetch the user's phone number
      String? phoneNumber = await getUserPhoneNumber(currentUser!.uid);

      if (phoneNumber == null) {
        print("⚠️ Failed to get user's contact number");
        showSnackbar("Failed to fetch user contact number");
        return;
      }

      print("📞 User Contact Number: $phoneNumber");

      print("🔄 Fetching order token...");

      String? sessionId = await fetchOrderToken(amount.toDouble(),
          currentUser!.uid, currentUser!.email!, phoneNumber);

      if (sessionId == null) {
        print("⚠️ Failed to get session ID");
        return;
      }

      print("✅ Session ID received: $sessionId");

      try {
        var session = CFSessionBuilder()
            .setEnvironment(
                CFEnvironment.PRODUCTION) // Use SANDBOX for live payments
            .setOrderId(
                'order_${DateTime.now().millisecondsSinceEpoch}') // Unique order ID
            .setPaymentSessionId(sessionId)
            .build();

        var cfWebCheckout =
            CFWebCheckoutPaymentBuilder().setSession(session).build();

        var cfPaymentGateway = CFPaymentGatewayService();

        /// Success & Failure Callbacks
        cfPaymentGateway.setCallback((orderId) {
          print("✅ Payment Successful: $orderId");
          showSnackbar("Payment Successful: $orderId");
          _handlePaymentSuccess(orderId);
        }, (error, orderId) {
          print("❌ Payment Failed: $error");
          showSnackbar("Payment Failed: $error");
          _handlePaymentError(orderId);
        });

        print("🚀 Initiating payment...");
        cfPaymentGateway.doPayment(cfWebCheckout);
      } catch (e) {
        print("❌ Payment Error: $e");
        showSnackbar("Payment Error: $e");
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text("❌ Error updating team details: ${e.toString()}")),
      );
    } finally {
      update();
    }
  }

  final String cloudFunctionUrl =
      'https://us-central1-turf.cloudfunctions.net/createOrderToken';
  Future<String?> fetchOrderToken(
      double amount, String customerId, String email, String phone) async {
    try {
      final response = await http.post(
        Uri.parse(cloudFunctionUrl),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "amount": amount,
          "customer_id": customerId,
          "customer_email": email,
          "customer_phone": phone,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data["payment_session_id"];
      } else {
        print("⚠️ Failed to get order token: ${response.body}");
        showSnackbar("Failed to fetch order token. Try again.");
        return null;
      }
    } catch (e) {
      print("❌ Error fetching order token: $e");
      showSnackbar("Network error. Please check your internet connection.");
      return null;
    }
  }

  void _handlePaymentSuccess(String orderId) async {
    // Store payment details in Firestore
    await storePaymentData(orderId, amount.toString(), amount.toString());

    await updateTeamDetails(context)
        .whenComplete(() => ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                  content: Text('✅ Payment Successful! Order ID: $orderId')),
            ));
  }

  Future<void> storePaymentData(
      String orderId, String totalAmount, String paidAmount) async {
    try {
      await FirebaseFirestore.instance
          .collection('TeamRegisterPayments')
          .doc(orderId)
          .set({
        'orderId': orderId,
        'userId': currentUser!.uid,
        'email': currentUser!.email,
        'totalAmount': totalAmount,
        'paidAmount': paidAmount,
        'turf_id': tournamentId,
        'timestamp': FieldValue.serverTimestamp(),
      });

      print("✅ Payment data stored successfully in Firestore!");
    } catch (e) {
      print("❌ Error storing payment data: $e");
    }
  }

  Future<String?> getUserPhoneNumber(String email) async {
    try {
      QuerySnapshot userSnapshot = await FirebaseFirestore.instance
          .collection('Users') // Ensure this matches Firebase
          .where('email', isEqualTo: currentUser!.email) // Querying by email
          .limit(1) // Ensure only one result is fetched
          .get();

      if (userSnapshot.docs.isNotEmpty) {
        String? contactNumber = userSnapshot.docs.first.get('contact_number');
        return contactNumber;
      } else {
        print("⚠️ No user found with this email");
        return null;
      }
    } catch (e) {
      print("❌ Error fetching contact number: $e");
      return null;
    }
  }

  /// Display snackbars for user feedback
  void showSnackbar(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}
