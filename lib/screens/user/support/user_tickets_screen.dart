import 'package:turf/components/loading_progress_indicator.dart';
import 'package:turf/screens/user/support/user_raise_ticket_screen.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:turf/widgets/scaffold_gradient.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'dart:ui';
import 'package:get/get.dart';


class UserTicketsScreen extends StatefulWidget {
  const UserTicketsScreen({super.key});

  @override
  State<UserTicketsScreen> createState() => _UserTicketsScreenState();
}

class _UserTicketsScreenState extends State<UserTicketsScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  String _selectedFilter = 'All';

  Map<String, String> _groupTicketsByDate(List<QueryDocumentSnapshot> tickets) {
    Map<String, List<QueryDocumentSnapshot>> grouped = {
      'Today': [],
      'This Week': [],
      'Last Month': [],
    };

    DateTime now = DateTime.now();
    DateTime todayStart = DateTime(now.year, now.month, now.day);
    DateTime weekStart = todayStart.subtract(Duration(days: now.weekday - 1));
    DateTime monthStart = DateTime(now.year, now.month, 1);

    for (var ticket in tickets) {
      Timestamp ts = ticket['time_stamp'] ?? Timestamp.now();
      DateTime ticketDate = ts.toDate();
      DateTime ticketDateOnly =
          DateTime(ticketDate.year, ticketDate.month, ticketDate.day);

      if (ticketDateOnly == todayStart) {
        grouped['Today']!.add(ticket);
      } else if (ticketDateOnly.isAfter(weekStart) &&
          ticketDateOnly.isBefore(todayStart)) {
        grouped['This Week']!.add(ticket);
      } else if (ticketDateOnly.isAfter(monthStart)) {
        grouped['Last Month']!.add(ticket);
      }
    }

    return grouped.map((key, value) => MapEntry(key, value.length.toString()));
  }

  @override
  Widget build(BuildContext context) {
    final user = _auth.currentUser;

    if (user == null) {
      return const Center(
        child: Text(
          "User not logged in.",
          style: TextStyle(fontFamily: 'Poppins'),
        ),
      );
    }

    return Scaffold(
      floatingActionButton: GestureDetector(
        onTap: () {
          Get.to(() => const UserRaiseTicketScreen());
        },
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.purple.shade400, Colors.purple.shade600],
            ),
            borderRadius: BorderRadius.circular(50),
            boxShadow: [
              BoxShadow(
                color: Colors.purple.withOpacity(0.4),
                blurRadius: 20,
                spreadRadius: 2,
              ),
            ],
          ),
          padding: const EdgeInsets.all(16),
          child: const Icon(FluentIcons.add_16_filled, color: Colors.white),
        ),
      ),
      body: Container(
        decoration: BoxDecoration(gradient: scaffoldGradient(context)),
        child: Column(
          children: [
            const SizedBox(height: 50),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Stack(
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: GestureDetector(
                      onTap: () => Get.back(),
                      child: Container(
                        width: 44.0,
                        height: 44.0,
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFF972DDB),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: const Color(0xFF972DDB),
                          ),
                        ),
                        child: const Icon(
                          FluentIcons.arrow_left_16_filled,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ),
                  ),
                  Center(
                    child: Text(
                      'Raised Tickets',
                      style: CustomTextStyle.titleMedium(context).copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontWeight: FontWeight.bold,
                        fontSize: 24,
                        fontFamily: 'Poppins',
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Row(
                children: [
                  _buildFilterButton('All'),
                  const SizedBox(width: 12),
                  _buildFilterButton('This Week'),
                  const SizedBox(width: 12),
                  _buildFilterButton('Last Month'),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('Tickets')
                    .where('from_email', isEqualTo: user.email)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: LoadingProgressIndicator());
                  }
                  if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                    return Center(
                      child: Text(
                        "No tickets found.",
                        style: CustomTextStyle.bodyMedium(context).copyWith(
                          color: Theme.of(context).colorScheme.onSurface,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'Poppins',
                        ),
                      ),
                    );
                  }

                  var tickets = snapshot.data!.docs;
                  Map<String, List<QueryDocumentSnapshot>> groupedTickets = {};
                  DateTime now = DateTime.now();
                  DateTime todayStart = DateTime(now.year, now.month, now.day);
                  DateTime weekStart =
                      todayStart.subtract(Duration(days: now.weekday - 1));
                  DateTime monthStart = DateTime(now.year, now.month, 1);

                  groupedTickets['Today'] = [];
                  groupedTickets['This Week'] = [];
                  groupedTickets['Last Month'] = [];

                  for (var ticket in tickets) {
                    Timestamp ts = ticket['time_stamp'] ?? Timestamp.now();
                    DateTime ticketDate = ts.toDate();
                    DateTime ticketDateOnly = DateTime(
                        ticketDate.year, ticketDate.month, ticketDate.day);

                    if (ticketDateOnly == todayStart) {
                      groupedTickets['Today']!.add(ticket);
                    } else if (ticketDateOnly.isAfter(weekStart) &&
                        ticketDateOnly.isBefore(todayStart)) {
                      groupedTickets['This Week']!.add(ticket);
                    } else if (ticketDateOnly.isAfter(monthStart)) {
                      groupedTickets['Last Month']!.add(ticket);
                    }
                  }

                  return ListView.builder(
                    itemCount: groupedTickets.length,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    itemBuilder: (context, groupIndex) {
                      String groupName =
                          groupedTickets.keys.toList()[groupIndex];
                      List<QueryDocumentSnapshot> groupTickets =
                          groupedTickets[groupName]!;

                      if (groupTickets.isEmpty) {
                        return const SizedBox.shrink();
                      }

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 16, bottom: 12),
                            child: Text(
                              groupName,
                              style:
                                  CustomTextStyle.titleMedium(context).copyWith(
                                color: Theme.of(context).colorScheme.onSurface,
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                                fontFamily: 'Poppins',
                              ),
                            ),
                          ),
                          ...groupTickets.map((ticket) {
                            Timestamp timeStamp =
                                ticket['time_stamp'] ?? Timestamp.now();
                            DateTime dateTime = timeStamp.toDate();
                            String formattedTime =
                                '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')} ${dateTime.hour >= 12 ? 'PM' : 'AM'}';
                            String dayName = _getDayName(dateTime);

                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: _buildGlassTicketCard(
                                context,
                                ticket,
                                formattedTime,
                                dayName,
                                dateTime,
                              ),
                            );
                          }).toList(),
                        ],
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterButton(String label) {
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedFilter = label;
        });
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(25),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: _selectedFilter == label
                  ? Colors.purple.withOpacity(0.8)
                  : Colors.white.withOpacity(0.1),
              borderRadius: BorderRadius.circular(25),
              border: Border.all(
                color: _selectedFilter == label
                    ? Colors.purple
                    : Colors.white.withOpacity(0.2),
              ),
            ),
            child: Text(
              label,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurface,
                fontWeight: FontWeight.w600,
                fontSize: 13,
                fontFamily: 'Poppins',
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGlassTicketCard(
    BuildContext context,
    QueryDocumentSnapshot ticket,
    String formattedTime,
    String dayName,
    DateTime dateTime,
  ) {
    Color priorityColor = ticket['priority'] == 'High'
        ? Colors.red
        : ticket['priority'] == 'Medium'
            ? Colors.orange
            : Colors.green;

    return GestureDetector(
      onTap: () {
        Get.toNamed(
          '/userfullticketviewscreen',
          arguments: {
            'ticketId': ticket['ticket_id'] ?? "No ID",
            'subject': ticket['subject'] ?? "No Subject",
            'priority': ticket['priority'] ?? "Low",
            'type': ticket['type'] ?? "N/A",
            'body': ticket['body'] ?? "No Body",
            'fromEmail': ticket['from_email'] ?? "No Email",
            'timeStamp': ticket['time_stamp'] ?? Timestamp.now(),
            'reply': ticket['reply'] ?? "No reply",
            'status': ticket['status'] ?? "No status",
            'replayed_at': ticket['replayed_at'] ?? "No replayed_at",
          },
        );
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white
                  .withOpacity(0.15), // Changed to transparent background
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: Colors.white.withOpacity(0.2),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.purple.shade400,
                          Colors.purple.shade600
                        ],
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      _getIconForType(ticket['type'] ?? 'N/A'),
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          ticket['subject'] ?? "No Subject",
                          style: CustomTextStyle.bodyMedium(context).copyWith(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurface, // This should now be visible
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                            fontFamily: 'Poppins',
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          ticket['body'] != null
                              ? (ticket['body'] as String).length > 45
                                  ? '${ticket['body'].substring(0, 45)}...'
                                  : ticket['body']
                              : "No description",
                          style: CustomTextStyle.bodySmall(context).copyWith(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withOpacity(
                                    0.8), // Slightly transparent for description
                            fontSize: 12,
                            fontFamily: 'Poppins',
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        formattedTime,
                        style: TextStyle(
                          color: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withOpacity(0.8),
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          fontFamily: 'Poppins',
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        dateTime.day == DateTime.now().day ? 'Today' : dayName,
                        style: TextStyle(
                          color: priorityColor,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          fontFamily: 'Poppins',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _getDayName(DateTime dateTime) {
    List<String> days = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday'
    ];
    return days[dateTime.weekday - 1];
  }

  IconData _getIconForType(String type) {
    switch (type.toLowerCase()) {
      case 'refund':
        return FluentIcons.arrow_sync_16_filled;
      case 'payment':
        return FluentIcons.wallet_16_filled;
      case 'booking':
        return FluentIcons.calendar_16_filled;
      default:
        return FluentIcons.rocket_16_filled;
    }
  }
}
