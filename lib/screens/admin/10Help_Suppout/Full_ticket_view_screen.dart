import 'package:turf/theme/app_text_theme.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

class FullTicketViewScreen extends StatelessWidget {
  const FullTicketViewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ticketData = Get.arguments;

    String subject = ticketData['subject'] ?? 'N/A';
    String ticketId = ticketData['ticketId'] ?? 'N/A';
    String fromEmail = ticketData['fromEmail'] ?? 'N/A';
    String priority = ticketData['priority'] ?? 'Low';
    String type = ticketData['type'] ?? 'N/A';
    String body = ticketData['body'] ?? 'N/A';
    String reply = ticketData['reply'] ?? 'N/A';
    String status = ticketData['status'] ?? 'N/A';

    Timestamp? timeStamp = ticketData['timeStamp'] as Timestamp?;
    // Check if replayedAt is a Timestamp before calling toDate()
    Timestamp? replayedAt = ticketData['replayed_at'] is Timestamp
        ? ticketData['replayed_at'] as Timestamp?
        : null;

    String timeStampformattedDate = timeStamp != null
        ? DateFormat('dd-MM-yyyy').format(timeStamp.toDate())
        : 'N/A';
    String replayedAtformattedDate = replayedAt != null
        ? DateFormat('dd-MM-yyyy').format(replayedAt.toDate())
        : 'N/A'; // Use 'N/A' as default if no reply timestamp exists

    return Scaffold(
      appBar: AppBar(
        title: Text("Ticket ID: $ticketId"),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Subject: $subject",
                          style: CustomTextStyle.titleMedium(context).copyWith(
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).colorScheme.onSurface),
                        ),
                        const SizedBox(height: 8),
                        const Divider(),
                        Row(
                          children: [
                            Text(
                              "From: ",
                              style: CustomTextStyle.labelLarge(context)
                                  .copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface),
                            ),
                            Text(
                              fromEmail,
                              style: CustomTextStyle.labelLarge(context)
                                  .copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Text(
                              "Priority: ",
                              style: CustomTextStyle.labelLarge(context)
                                  .copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface),
                            ),
                            Text(
                              priority,
                              style:
                                  CustomTextStyle.labelLarge(context).copyWith(
                                      color: priority == 'High'
                                          ? Colors.red
                                          : priority == 'Medium'
                                              ? Colors.orange
                                              : Colors.green),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Text(
                              "Type: ",
                              style: CustomTextStyle.labelLarge(context)
                                  .copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface),
                            ),
                            Text(
                              type,
                              style: CustomTextStyle.labelLarge(context)
                                  .copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Text(
                              "Raised on: ",
                              style: CustomTextStyle.labelLarge(context)
                                  .copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface),
                            ),
                            Text(
                              timeStampformattedDate,
                              style: CustomTextStyle.labelLarge(context)
                                  .copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          body,
                          style: CustomTextStyle.labelLarge(context).copyWith(
                              color: Theme.of(context).colorScheme.onSurface),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            // Only show reply card if status is not 'Open' AND we have a valid reply/replayedAt
            if (status != 'Open' && replayedAt != null)
              SizedBox(
                width: double.infinity,
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          replayedAtformattedDate,
                          style: CustomTextStyle.labelMedium(context).copyWith(
                              color: Theme.of(context).colorScheme.onSurface),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          "Reply:",
                          style: CustomTextStyle.titleMedium(context).copyWith(
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).colorScheme.onSurface),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          reply,
                          style: CustomTextStyle.titleMedium(context).copyWith(
                              color: Theme.of(context).colorScheme.onSurface),
                        ),
                      ],
                    ),
                  ),
                ),
              )
          ],
        ),
      ),
    );
  }
}
