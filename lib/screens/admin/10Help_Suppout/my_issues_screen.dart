import 'package:turf/theme/app_text_theme.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class MyIssueScreen extends StatefulWidget {
  const MyIssueScreen({super.key});

  @override
  State<MyIssueScreen> createState() => _MyIssueScreenState();
}

class _MyIssueScreenState extends State<MyIssueScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  @override
  Widget build(BuildContext context) {
    final user = _auth.currentUser;

    if (user == null) {
      return const Center(
        child: Text("User not logged in."),
      );
    }

    return Scaffold(
        body: StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('Tickets')
          .where('from_email', isEqualTo: user.email)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Center(child: Text("No messages found."));
        }
        var sentMessages = snapshot.data!.docs;

        return ListView.builder(
          itemCount: sentMessages.length,
          itemBuilder: (context, index) {
            var message = sentMessages[index];

            Timestamp timeStamp = message['time_stamp'] ?? Timestamp.now();

            // Fix: Pass null if 'replayed_at' is null, not a string,
            // to be compatible with the Timestamp check in FullTicketViewScreen.
            var replayedAt = message['replayed_at'] is Timestamp
                ? message['replayed_at']
                : null;

            return Padding(
              padding: const EdgeInsets.all(8.0),
              child: ListTile(
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
                title: Text(message['subject'] ?? "No Subject"),
                subtitle: Text("Type: ${message['type'] ?? "N/A"}"),
                trailing: Text(
                  message['priority'] ?? "Low",
                  style: CustomTextStyle.labelMedium(context).copyWith(
                      color: message['priority'] == 'High'
                          ? Colors.red
                          : message['priority'] == 'Medium'
                              ? Colors.orange
                              : Colors.green),
                ),
                onTap: () {
                  Get.toNamed(
                    '/fullticketviewscreen',
                    arguments: {
                      'ticketId': message['ticket_id'] ?? "No ID",
                      'subject': message['subject'] ?? "No Subject",
                      'priority': message['priority'] ?? "Low",
                      'type': message['type'] ?? "N/A",
                      'body': message['body'] ?? "No Body",
                      'fromEmail': message['from_email'] ?? "No Email",
                      'timeStamp': timeStamp,
                      'reply': message['reply'] ?? "No reply",
                      'status': message['status'] ?? "No status",
                      'replayed_at':
                          replayedAt, // Updated to pass null if no Timestamp
                    },
                  );
                },
              ),
            );
          },
        );
      },
    ));
  }
}
