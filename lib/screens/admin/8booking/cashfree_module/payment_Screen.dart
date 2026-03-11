// import 'dart:convert';
// import 'package:turf/theme/gradiant_elevated_button.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter_cashfree_pg_sdk/api/cfpayment/cfdropcheckoutpayment.dart';
// import 'package:flutter_cashfree_pg_sdk/api/cfpaymentgateway/cfpaymentgatewayservice.dart';
// import 'package:flutter_cashfree_pg_sdk/api/cfsession/cfsession.dart';
// import 'package:flutter_cashfree_pg_sdk/utils/cfenums.dart';
// import 'package:http/http.dart' as http;

// class PaymentProcessingScreen extends StatefulWidget {
//   final double finalAmount;

//   const PaymentProcessingScreen({Key? key, required this.finalAmount})
//       : super(key: key);

//   @override
//   _PaymentProcessingScreenState createState() =>
//       _PaymentProcessingScreenState();
// }

// class _PaymentProcessingScreenState extends State<PaymentProcessingScreen> {
//   final CFPaymentGatewayService _cfPaymentGatewayService =
//       CFPaymentGatewayService();

//   /// 🔹 Fetch the Order Token from your backend API
//   Future<String?> fetchOrderToken(
//       double amount, String customerId, String email, String phone) async {
//     try {
//       final response = await http.post(
//         Uri.parse(
//             'https://us-central1-turf.cloudfunctions.net/createOrderToken'), // 🔹 Replace with your API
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
//         return null;
//       }
//     } catch (e) {
//       print("❌ Error: $e");
//       return null;
//     }
//   }

//   /// 🔹 Initiate Payment
//   void initiatePayment() async {
//     String? sessionId = await fetchOrderToken(
//         widget.finalAmount, "cust_123", "user@example.com", "1234567890");

//     if (sessionId == null) {
//       print("❌ Failed to get session ID");
//       ScaffoldMessenger.of(context).showSnackBar(
//           const SnackBar(content: Text("Failed to initiate payment.")));
//       return;
//     }

//     try {
//       var session = CFSessionBuilder()
//           .setEnvironment(
//               CFEnvironment.PRODUCTION) // Change to SANDBOX for live payments
//           .setOrderId('order_123') // Replace with actual order ID
//           .setPaymentSessionId(sessionId)
//           .build();

//       var dropCheckout =
//           // ignore: deprecated_member_use
//           CFDropCheckoutPaymentBuilder().setSession(session).build();

//       _cfPaymentGatewayService.setCallback((orderId) {
//         print("✅ Payment Successful: $orderId");
//         ScaffoldMessenger.of(context).showSnackBar(
//             SnackBar(content: Text("Payment Successful: $orderId")));
//       }, (error, orderId) {
//         print("❌ Payment Failed: $error");
//         ScaffoldMessenger.of(context)
//             .showSnackBar(SnackBar(content: Text("Payment Failed: $error")));
//       });

//       _cfPaymentGatewayService.doPayment(dropCheckout);
//     } catch (e) {
//       print("❌ Payment Error: $e");
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(
//         title: const Text('Payment Processing'),
//       ),
//       body: Center(
//         child: GradientButton(
//           onPressed: initiatePayment,
//           widget: const Text('Pay Now'),
//         ),
//       ),
//     );
//   }
// }
