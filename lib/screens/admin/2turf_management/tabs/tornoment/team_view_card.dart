// import 'package:turf/screens/admin/2turf_management/tabs/tornoment/templated_tour/team_template.dart';
// import 'package:flutter/material.dart';

// class TeamTemplate extends StatefulWidget {
//   final Team team;

//   const TeamTemplate({super.key, required this.team});

//   @override
//   _TeamTemplateState createState() => _TeamTemplateState();
// }

// class _TeamTemplateState extends State<TeamTemplate> {
//   bool showSportDetails = false;

//   @override
//   Widget build(BuildContext context) {
//     return SizedBox(
//       width: 300,
//       child: GestureDetector(
//         onTap: () => setState(() => showSportDetails = !showSportDetails),
//         child: Card(
//           shape:
//               RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
//           elevation: 4,
//           child: Padding(
//             padding: const EdgeInsets.all(12.0),
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               mainAxisSize: MainAxisSize.min,
//               children: [
//                 ListTile(
//                   title: Text(widget.team.teamName,
//                       style: const TextStyle(fontWeight: FontWeight.bold)),
//                   trailing: Icon(showSportDetails
//                       ? Icons.keyboard_arrow_up
//                       : Icons.keyboard_arrow_down),
//                 ),
//                 AnimatedCrossFade(
//                   duration: const Duration(milliseconds: 300),
//                   firstChild: Container(),
//                   secondChild: Padding(
//                     padding: const EdgeInsets.all(8.0),
//                     child: Column(
//                       children: [
//                         _buildDetailRow('From', widget.team.teamFrom),
//                         _buildDetailRow(
//                             'Registered By', widget.team.registeredBy),
//                         _buildDetailRow('Contact', widget.team.contactNumber),
//                         _buildDetailRow(
//                             'Registered On',
//                             widget.team.registeredOn
//                                 .toDate()
//                                 .toString()
//                                 .split(' ')[0]),
//                         _buildDetailRow(
//                             'Paid', widget.team.isPaid ? 'Yes' : 'No'),
//                       ],
//                     ),
//                   ),
//                   crossFadeState: showSportDetails
//                       ? CrossFadeState.showSecond
//                       : CrossFadeState.showFirst,
//                 ),
//               ],
//             ),
//           ),
//         ),
//       ),
//     );
//   }

//   Widget _buildDetailRow(String label, String value) {
//     return Padding(
//       padding: const EdgeInsets.symmetric(vertical: 4.0),
//       child: Row(
//         children: [
//           Text(
//             '$label: ',
//             style: const TextStyle(fontWeight: FontWeight.bold),
//           ),
//           Expanded(child: Text(value, overflow: TextOverflow.ellipsis)),
//         ],
//       ),
//     );
//   }
// }
