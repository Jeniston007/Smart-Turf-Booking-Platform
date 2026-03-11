// import 'package:turf/screens/admin/templates/booking_template.dart';
// import 'package:turf/theme/app_color.dart';
// import 'package:turf/theme/app_text_theme.dart';
// import 'package:turf/widgets/back_button.dart';
// import 'package:firebase_auth/firebase_auth.dart';
// import 'package:flutter/material.dart';
// import 'package:cloud_firestore/cloud_firestore.dart';

// class BookingHistoryListScreen extends StatelessWidget {
//   BookingHistoryListScreen({super.key});

//   final currentUser = FirebaseAuth.instance.currentUser!;

//   @override
//   Widget build(BuildContext context) {
//     return Container(
//       decoration: const BoxDecoration(
//         gradient: LinearGradient(
//           begin: Alignment.topCenter,
//           end: Alignment.bottomCenter,
//           colors: [
//             AppColors.primary,
//             Color.fromARGB(255, 40, 13, 102),
//             Colors.black,
//           ],
//           stops: [0.01, 0.1, 0.5],
//         ),
//       ),
//       child: Scaffold(

//         appBar: AppBar(
//           leading: const BackButtonWidget(
//             color: AppColors.white,
//           ),
//           title: Text(
//             "Booking History",
//             style: CustomTextStyle.titleMedium(context).copyWith(
//               fontWeight: FontWeight.bold,
//               color: Theme.of(context).colorScheme.surface,
//             ),
//           ),
//           backgroundColor: Colors.transparent,
//         ),
//         body: StreamBuilder<QuerySnapshot>(
//           stream: FirebaseFirestore.instance
//               .collection('Bookings-History')
//               .where("user_id", isEqualTo: currentUser.email)
//               .snapshots(),
//           builder: (context, snapshot) {
//             if (snapshot.connectionState == ConnectionState.waiting) {
//               return const Center(child: CircularProgressIndicator());
//             }

//             if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
//               return const Center(child: Text("No bookings found"));
//             }

//             List<BookingHistory> bookings = snapshot.data!.docs
//                 .map((doc) => BookingHistory.fromFirestore(doc))
//                 .toList();

//             return ListView.builder(
//               itemCount: bookings.length,
//               itemBuilder: (context, index) {
//                 BookingHistory booking = bookings[index];

//                 return cardForHistory(context, booking);
//               },
//             );
//           },
//         ),
//       ),
//     );
//   }

//   Widget cardForHistory(BuildContext context, BookingHistory book) {
//     return Padding(
//       padding: const EdgeInsets.all(8.0),
//       child: Card(
//         color: Theme.of(context).colorScheme.onSurface,
//         child: Padding(
//           padding: const EdgeInsets.all(8.0),
//           child: Column(
//             mainAxisAlignment: MainAxisAlignment.start,
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               Row(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   Padding(
//                     padding: const EdgeInsets.all(8.0),
//                     child: Container(
//                       width: MediaQuery.of(context).size.width * 0.2,
//                       height: MediaQuery.of(context).size.height * 0.1,
//                       decoration: BoxDecoration(
//                         borderRadius: BorderRadius.circular(10),
//                         color: Theme.of(context).colorScheme.secondary,
//                       ),
//                       child: Icon(
//                         Icons.sports_soccer,
//                         size: 40,
//                         color: Theme.of(context).colorScheme.surface,
//                       ),
//                     ),
//                   ),
//                   Expanded(
//                     child: Column(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       children: [
//                         const SizedBox(
//                           height: 10,
//                         ),
//                         Row(
//                           mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                           children: [
//                             Expanded(
//                               child: Text(
//                                 book.turfId,
//                                 style: CustomTextStyle.titleLarge(context)
//                                     .copyWith(
//                                   fontWeight: FontWeight.bold,
//                                   color: Theme.of(context).colorScheme.surface,
//                                 ),
//                                 overflow: TextOverflow.ellipsis,
//                               ),
//                             ),
//                             Text(
//                               book.id,
//                               style:
//                                   CustomTextStyle.titleSmall(context).copyWith(
//                                 color: Theme.of(context).colorScheme.surface,
//                               ),
//                             ),
//                           ],
//                         ),
//                         const SizedBox(height: 2),
//                         Text(
//                           book.userId,
//                           style: CustomTextStyle.bodySmall(context).copyWith(
//                             color: Theme.of(context).colorScheme.surface,
//                           ),
//                         ),
//                         const SizedBox(height: 8),
//                         Text(
//                           'no of slots:${book.noOfSlots} Timings: 5:00 PM - 7:00 PM',
//                           style: CustomTextStyle.bodyMedium(context).copyWith(
//                             color: Theme.of(context).colorScheme.surface,
//                           ),
//                         ),
//                         const SizedBox(height: 8),
//                         Text(
//                           'total-₹${book.totalAmount} paid - ₹${book.paidAmount}',
//                           style: CustomTextStyle.bodyLarge(context).copyWith(
//                             color: Theme.of(context).colorScheme.surface,
//                           ),
//                           overflow: TextOverflow.ellipsis,
//                         ),
//                       ],
//                     ),
//                   ),
//                 ],
//               ),
//               // const Divider(),
//               if (book.isAdvance)
//                 Row(
//                   mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                   children: [
//                     Card(
//                       color: AppColors.darkBlue,
//                       child: Padding(
//                         padding: const EdgeInsets.all(8.0),
//                         child: Text(
//                           'Pay ₹${book.pendingAmount}',
//                           style: CustomTextStyle.bodyMedium(context).copyWith(
//                             color: Theme.of(context).colorScheme.surface,
//                           ),
//                         ),
//                       ),
//                     ),
//                     // TextButton(
//                     //   onPressed: () {
//                     //     showDialog(
//                     //       context: context,
//                     //       builder: (BuildContext context) {
//                     //         return AlertDialog(
//                     //           backgroundColor:
//                     //               Theme.of(context).colorScheme.onSurface,
//                     //           title: Text(
//                     //             'Refund Status',
//                     //             style: CustomTextStyle.titleLarge(context).copyWith(
//                     //               color: Theme.of(context).colorScheme.surface,
//                     //             ),
//                     //           ),
//                     //           content: Column(
//                     //             mainAxisSize: MainAxisSize.min,
//                     //             children: [
//                     //               Row(
//                     //                 mainAxisAlignment:
//                     //                     MainAxisAlignment.spaceBetween,
//                     //                 children: [
//                     //                   Expanded(
//                     //                     child: Text(
//                     //                       'Initiation',
//                     //                       style:
//                     //                           CustomTextStyle.titleMedium(context)
//                     //                               .copyWith(
//                     //                         fontWeight: FontWeight.bold,
//                     //                         color: Theme.of(context)
//                     //                             .colorScheme
//                     //                             .surface,
//                     //                       ),
//                     //                       overflow: TextOverflow.ellipsis,
//                     //                     ),
//                     //                   ),
//                     //                   Text(
//                     //                     '26/01/2024 4:00pm',
//                     //                     style: CustomTextStyle.titleMedium(context)
//                     //                         .copyWith(
//                     //                       color:
//                     //                           Theme.of(context).colorScheme.surface,
//                     //                     ),
//                     //                   ),
//                     //                 ],
//                     //               ),
//                     //               const SizedBox(
//                     //                 height: 10,
//                     //               ),
//                     //               Row(
//                     //                 mainAxisAlignment:
//                     //                     MainAxisAlignment.spaceBetween,
//                     //                 children: [
//                     //                   Expanded(
//                     //                     child: Text(
//                     //                       'Status',
//                     //                       style:
//                     //                           CustomTextStyle.titleMedium(context)
//                     //                               .copyWith(
//                     //                         fontWeight: FontWeight.bold,
//                     //                         color: Theme.of(context)
//                     //                             .colorScheme
//                     //                             .surface,
//                     //                       ),
//                     //                       overflow: TextOverflow.ellipsis,
//                     //                     ),
//                     //                   ),
//                     //                   Text(
//                     //                     'Completed',
//                     //                     style: CustomTextStyle.titleMedium(context)
//                     //                         .copyWith(
//                     //                       color: AppColors.green,
//                     //                     ),
//                     //                   ),
//                     //                 ],
//                     //               ),
//                     //             ],
//                     //           ),
//                     //           actions: [
//                     //             TextButton(
//                     //               onPressed: () {
//                     //                 Navigator.of(context).pop();
//                     //               },
//                     //               child: Text(
//                     //                 'Close',
//                     //                 style: CustomTextStyle.titleMedium(context)
//                     //                     .copyWith(
//                     //                   color: Theme.of(context).colorScheme.surface,
//                     //                 ),
//                     //               ),
//                     //             ),
//                     //           ],
//                     //         );
//                     //       },
//                     //     );
//                     //   },
//                     //   child: Text(
//                     //     'Check Progress',
//                     //     style: CustomTextStyle.bodyMedium(context).copyWith(
//                     //       color: Colors.white,
//                     //     ),
//                     //   ),
//                     // )
//                   ],
//                 )
//             ],
//           ),
//         ),
//       ),
//     );
//   }
// }
