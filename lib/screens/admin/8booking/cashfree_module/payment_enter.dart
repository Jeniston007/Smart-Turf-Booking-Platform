// // Import necessary packages

// import 'package:turf/screens/admin/8booking/cashfree_module/payment_description_screen.dart';
// import 'package:turf/theme/gradiant_elevated_button.dart';
// import 'package:flutter/material.dart';

// class EnterPaymentDetailsScreen extends StatefulWidget {
//   @override
//   _EnterPaymentDetailsScreenState createState() =>
//       _EnterPaymentDetailsScreenState();
// }

// class _EnterPaymentDetailsScreenState extends State<EnterPaymentDetailsScreen> {
//   final _formKey = GlobalKey<FormState>();

//   double? amount;
//   double? platformFee;
//   double? turfOffer;
//   double? couponDiscount;
//   double finalAmount = 0;

//   void calculateFinalAmount() {
//     setState(() {
//       finalAmount = (amount ?? 0) +
//           (platformFee ?? 0) -
//           (turfOffer ?? 0) -
//           (couponDiscount ?? 0);
//     });
//   }

//   void navigateToDetailsScreen() {
//     if (_formKey.currentState!.validate()) {
//       _formKey.currentState!.save();
//       Navigator.push(
//         context,
//         MaterialPageRoute(
//           builder: (context) => PaymentDetailsScreen(
//             paymentDetails: {
//               'amount': amount,
//               'platformFee': platformFee,
//               'turfOffer': turfOffer,
//               'couponDiscount': couponDiscount,
//               'finalAmount': finalAmount,
//             },
//           ),
//         ),
//       );
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(
//         title: const Text('Enter Payment Details'),
//       ),
//       body: Padding(
//         padding: const EdgeInsets.all(16.0),
//         child: Form(
//           key: _formKey,
//           child: Column(
//             spacing: 15,
//             children: [
//               TextFormField(
//                 decoration: const InputDecoration(labelText: 'Amount'),
//                 keyboardType: TextInputType.number,
//                 validator: (value) => value == null || value.isEmpty
//                     ? 'Please enter amount'
//                     : null,
//                 onChanged: (value) {
//                   amount = double.tryParse(value);
//                   calculateFinalAmount();
//                 },
//               ),
//               TextFormField(
//                 decoration: const InputDecoration(labelText: 'Platform Fee'),
//                 keyboardType: TextInputType.number,
//                 validator: (value) => value == null || value.isEmpty
//                     ? 'Please enter platform fee'
//                     : null,
//                 onChanged: (value) {
//                   platformFee = double.tryParse(value);
//                   calculateFinalAmount();
//                 },
//               ),
//               TextFormField(
//                 decoration: const InputDecoration(labelText: 'Turf Offer'),
//                 keyboardType: TextInputType.number,
//                 validator: (value) => value == null || value.isEmpty
//                     ? 'Please enter turf offer'
//                     : null,
//                 onChanged: (value) {
//                   turfOffer = double.tryParse(value);
//                   calculateFinalAmount();
//                 },
//               ),
//               TextFormField(
//                 decoration: const InputDecoration(labelText: 'Coupon Discount'),
//                 keyboardType: TextInputType.number,
//                 validator: (value) => value == null || value.isEmpty
//                     ? 'Please enter coupon discount'
//                     : null,
//                 onChanged: (value) {
//                   couponDiscount = double.tryParse(value);
//                   calculateFinalAmount();
//                 },
//               ),
//               const SizedBox(height: 20),
//               Text('Final Amount: ₹$finalAmount',
//                   style: const TextStyle(
//                       fontSize: 18, fontWeight: FontWeight.bold)),
//               const SizedBox(height: 20),
//               GradientButton(
//                 onPressed: navigateToDetailsScreen,
//                 widget: const Text('Next'),
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
// }
