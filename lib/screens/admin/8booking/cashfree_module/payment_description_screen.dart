// import 'package:turf/screens/admin/8booking/cashfree_module/payment_Screen.dart';
// import 'package:turf/theme/gradiant_elevated_button.dart';
// import 'package:flutter/material.dart';

// class PaymentDetailsScreen extends StatelessWidget {
//   final Map<String, dynamic> paymentDetails;

//   PaymentDetailsScreen({required this.paymentDetails});

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(
//         title: const Text('Payment Details'),
//       ),
//       body: Padding(
//         padding: const EdgeInsets.all(16.0),
//         child: Padding(
//           padding: const EdgeInsets.all(20),
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               Row(
//                 mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                 children: [
//                   const Text('Amount:',
//                       style:
//                           TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
//                   Text('₹${paymentDetails['amount']}',
//                       style: const TextStyle(
//                           fontSize: 16, fontWeight: FontWeight.bold))
//                 ],
//               ),
//               const SizedBox(height: 10),
//               Row(
//                 mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                 children: [
//                   const Text('Platform Fee:'),
//                   Text('₹${paymentDetails['platformFee']}')
//                 ],
//               ),
//               const SizedBox(height: 10),
//               Row(
//                 mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                 children: [
//                   const Text('Turf Offer:'),
//                   Text('₹${paymentDetails['turfOffer']}')
//                 ],
//               ),
//               const SizedBox(height: 10),
//               Row(
//                 mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                 children: [
//                   const Text('Coupon Discount:'),
//                   Text('₹${paymentDetails['couponDiscount']}')
//                 ],
//               ),
//               const Divider(thickness: 1, height: 30),
//               Row(
//                 mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                 children: [
//                   const Text('Final Amount:',
//                       style: TextStyle(
//                           fontSize: 18,
//                           fontWeight: FontWeight.bold,
//                           color: Colors.green)),
//                   Text('₹${paymentDetails['finalAmount']}',
//                       style: const TextStyle(
//                           fontSize: 18,
//                           fontWeight: FontWeight.bold,
//                           color: Colors.green))
//                 ],
//               ),
//               const SizedBox(height: 30),
//               Center(
//                 child: GradientButton(
//                   onPressed: () {
//                     Navigator.push(
//                       context,
//                       MaterialPageRoute(
//                         builder: (context) => PaymentProcessingScreen(
//                             finalAmount: paymentDetails['finalAmount']),
//                       ),
//                     );
//                   },
//                   widget: const Text('Proceed to Pay',
//                       style:
//                           TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
//                 ),
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
// }
