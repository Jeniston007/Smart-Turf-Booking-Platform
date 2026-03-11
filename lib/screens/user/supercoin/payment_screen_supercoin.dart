import 'dart:convert';
import 'package:turf/widgets/scaffold_gradient.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_cashfree_pg_sdk/api/cfpayment/cfwebcheckoutpayment.dart';
import 'package:flutter_cashfree_pg_sdk/api/cfpaymentgateway/cfpaymentgatewayservice.dart';
import 'package:flutter_cashfree_pg_sdk/api/cfsession/cfsession.dart';
import 'package:flutter_cashfree_pg_sdk/utils/cfenums.dart';
import 'package:http/http.dart' as http;

class SupercoinPaymentScreen extends StatefulWidget {
  const SupercoinPaymentScreen({super.key});

  @override
  _SupercoinPaymentScreenState createState() => _SupercoinPaymentScreenState();
}

class _SupercoinPaymentScreenState extends State<SupercoinPaymentScreen> {
  final currentUser = FirebaseAuth.instance.currentUser!;
  final String cloudFunctionUrl =
      'https://us-central1-turf.cloudfunctions.net/createOrderToken';

  String email = "";
  String contactNumber = "";
  double amount = 0.0;

  @override
  void initState() {
    super.initState();
    fetchUserDetails();
  }

  /// Fetch user details (amount, email, contact number) from Firestore
  Future<void> fetchUserDetails() async {
    var querySnapshot = await FirebaseFirestore.instance
        .collection('Users')
        .where('email', isEqualTo: currentUser.email)
        .limit(1)
        .get();

    if (querySnapshot.docs.isNotEmpty) {
      var userData = querySnapshot.docs.first.data();
      setState(() {
        email = userData['email'] ?? "";
        contactNumber = userData['contact_number'] ?? "";
        amount = double.tryParse(userData['amount'].toString()) ?? 0.0;
      });
    }
  }

  /// Fetch Order Token from Cloud Function
  /// Fetch Order Token from Cloud Function
  Future<String?> fetchOrderToken() async {
    try {
      final response = await http.post(
        Uri.parse(cloudFunctionUrl),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "amount": amount,
          "customer_id": currentUser.uid,
          "customer_email": email,
          "customer_phone": contactNumber,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data["payment_session_id"];
      } else {
        showSnackbar("Failed to fetch order token.");
        return null;
      }
    } catch (e) {
      showSnackbar("Network error. Please try again.");
      return null;
    }
  }

  /// Initiate Cashfree Payment
  void initiatePayment() async {
    // Block very small or zero amounts
    if (amount <= 0.49) {
      showSnackbar(
          'Payment failed, invalid payment amount please try again later');
      return;
    }

    String? sessionId = await fetchOrderToken();
    if (sessionId == null) return;

    try {
      var session = CFSessionBuilder()
          .setEnvironment(CFEnvironment.PRODUCTION)
          .setOrderId('order_${DateTime.now().millisecondsSinceEpoch}')
          .setPaymentSessionId(sessionId)
          .build();

      var cfWebCheckout =
          CFWebCheckoutPaymentBuilder().setSession(session).build();
      var cfPaymentGateway = CFPaymentGatewayService();

      /// Success & Failure Callbacks
      cfPaymentGateway.setCallback(
        (orderId) {
          savePaymentDetails(orderId, 'Success');
        },
        (error, orderId) {
          savePaymentDetails(orderId, 'Failed');
        },
      );

      /// Start Payment
      cfPaymentGateway.doPayment(cfWebCheckout);
    } catch (e) {
      showSnackbar("Payment Error: $e");
    }
  }

  /// Save Payment Details to Firestore
  Future<void> savePaymentDetails(String orderId, String status) async {
    await FirebaseFirestore.instance.collection('Supercoins-payments').add({
      'supercoin': (amount / 2).toInt(),
      'amount': amount,
      'date': Timestamp.now(),
      'buyer_id': currentUser.uid,
      'payment_id': orderId,
      'type': 'supercoin',
      'status': status,
    });

    if (status == 'Success') {
      updateSupercoinBalance();
    }
  }

  /// Update User's Supercoin Balance
  Future<void> updateSupercoinBalance() async {
    var userRef = await FirebaseFirestore.instance
        .collection('Users')
        .where('email', isEqualTo: currentUser.email)
        .limit(1)
        .get();

    if (userRef.docs.isNotEmpty) {
      String supercoinString = userRef.docs.first.get('supercoin') ?? "0";
      int currentSupercoin = int.tryParse(supercoinString) ?? 0;
      int updatedSupercoin = currentSupercoin + (amount ~/ 2);

      await FirebaseFirestore.instance
          .collection('Users')
          .doc(userRef.docs.first.id)
          .update({'supercoin': updatedSupercoin.toString()});
    }
  }

  /// Show Snackbar Message
  void showSnackbar(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(gradient: scaffoldGradient(context)),
      child: Center(
        child: ElevatedButton(
          onPressed: () => initiatePayment(),
          child: Text("Pay ₹${amount.toStringAsFixed(2)} with Cashfree"),
        ),
      ),
    );
  }
}
