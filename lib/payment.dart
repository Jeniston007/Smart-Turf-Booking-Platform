// import 'dart:convert';
// import 'package:turf/theme/gradiant_elevated_button.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter_cashfree_pg_sdk/api/cfpayment/cfwebcheckoutpayment.dart';
// import 'package:flutter_cashfree_pg_sdk/api/cfpaymentgateway/cfpaymentgatewayservice.dart';
// import 'package:flutter_cashfree_pg_sdk/api/cfsession/cfsession.dart';
// import 'package:flutter_cashfree_pg_sdk/utils/cfenums.dart';
// import 'package:http/http.dart' as http;

// class PaymentScreen extends StatefulWidget {
//   const PaymentScreen({super.key});

//   @override
//   State<PaymentScreen> createState() => _PaymentScreenState();
// }

// class _PaymentScreenState extends State<PaymentScreen> {
//   /// Base URL for Firebase Cloud Function
//   final String cloudFunctionUrl =
//       'https://us-central1-turf.cloudfunctions.net/createOrderToken';

//   /// Fetch order token from Firebase Cloud Function
//   Future<String?> fetchOrderToken(
//       double amount, String customerId, String email, String phone) async {
//     try {
//       final response = await http.post(
//         Uri.parse(cloudFunctionUrl),
//         headers: {"Content-Type": "application/json"},
//         body: jsonEncode({
//           "amount": amount,
//           "customer_id": customerId,
//           "customer_email": email,
//           "customer_phone": phone,
//         }),
//       );

//       if (response.statusCode == 200) {
//         final data = jsonDecode(response.body);
//         return data["payment_session_id"];
//       } else {
//         print("⚠️ Failed to get order token: ${response.body}");
//         showSnackbar("Failed to fetch order token. Try again.");
//         return null;
//       }
//     } catch (e) {
//       print("❌ Error fetching order token: $e");
//       showSnackbar("Network error. Please check your internet connection.");
//       return null;
//     }
//   }

//   /// Initiate Cashfree Payment Process
//   void initiatePayment() async {
//     print("🔄 Fetching order token...");

//     String? sessionId = await fetchOrderToken(
//         1.0, "cust_123", "pm2826468@gmail.com", "8072792628");

//     if (sessionId == null) {
//       print("⚠️ Failed to get session ID");
//       return;
//     }

//     print("✅ Session ID received: $sessionId");

//     try {
//       var session = CFSessionBuilder()
//           .setEnvironment(
//               CFEnvironment.PRODUCTION) // Use SANDBOX for live payments
//           .setOrderId('order_123') // Unique order ID
//           .setPaymentSessionId(sessionId)
//           .build();

//       var cfWebCheckout =
//           CFWebCheckoutPaymentBuilder().setSession(session).build();

//       var cfPaymentGateway = CFPaymentGatewayService();

//       /// Success & Failure Callbacks
//       cfPaymentGateway.setCallback((orderId) {
//         print("✅ Payment Successful: $orderId");
//         showSnackbar("Payment Successful: $orderId");
//       }, (error, orderId) {
//         print("❌ Payment Failed: $error");
//         showSnackbar("Payment Failed: $error");
//       });

//       /// Start the payment process
//       print("🚀 Initiating payment...");
//       cfPaymentGateway.doPayment(cfWebCheckout);
//     } catch (e) {
//       print("❌ Payment Error: $e");
//       showSnackbar("Payment Error: $e");
//     }
//   }

//   /// Display snackbars for user feedback
//   void showSnackbar(String message) {
//     ScaffoldMessenger.of(context)
//         .showSnackBar(SnackBar(content: Text(message)));
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(title: const Text("Cashfree Payment")),
//       body: Center(
//         child: GradientButton(
//           onPressed: initiatePayment,
//           widget: const Text("Pay ₹1.0"),
//         ),
//       ),
//     );
//   }
// }
