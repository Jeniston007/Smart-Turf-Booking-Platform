import 'package:turf/theme/app_text_theme.dart';
import 'package:turf/theme/theme_handler.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../widgets/back_button.dart';
import '../../../widgets/scaffold_gradient.dart';

class UserFullTicketViewScreen extends StatelessWidget {
  const UserFullTicketViewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ticketData = Get.arguments;

    String subject = ticketData['subject'];
    String ticketId = ticketData['ticketId'];
    String fromEmail = ticketData['fromEmail'];
    String priority = ticketData['priority'];
    String type = ticketData['type'];
    String body = ticketData['body'];
    String reply = ticketData['reply'];
    String status = ticketData['status'];

    Timestamp timeStamp = ticketData['timeStamp'];
    Timestamp replayedAt = ticketData['replayed_at'];

    String timeStampformattedDate =
        DateFormat('dd-MM-yyyy').format(timeStamp.toDate());
    String replayedAtformattedDate =
        DateFormat('dd-MM-yyyy').format(replayedAt.toDate());

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(gradient: scaffoldGradient(context)),
        child: Column(
          children: [
            const SizedBox(height: 50),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Row(
                children: [
                  BackButtonWidget(
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Ticket ID: $ticketId',
                    overflow: TextOverflow.ellipsis,
                    style: CustomTextStyle.titleMedium(context).copyWith(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(15),
                  color: ThemeHandler.aprimaryColorWithAlpha(context),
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
                            style: CustomTextStyle.bodyMedium(context).copyWith(
                                fontWeight: FontWeight.bold,
                                color: Theme.of(context).colorScheme.onSurface),
                          ),
                          const SizedBox(height: 8),
                          Divider(
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                          Row(
                            children: [
                              Text(
                                "From: ",
                                style: CustomTextStyle.bodyMedium(context)
                                    .copyWith(
                                        fontWeight: FontWeight.bold,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface),
                              ),
                              Text(
                                fromEmail,
                                style: CustomTextStyle.bodyMedium(context)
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
                                style: CustomTextStyle.bodyMedium(context)
                                    .copyWith(
                                        fontWeight: FontWeight.bold,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface),
                              ),
                              Text(
                                priority,
                                style: CustomTextStyle.bodyMedium(context)
                                    .copyWith(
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
                                style: CustomTextStyle.bodyMedium(context)
                                    .copyWith(
                                        fontWeight: FontWeight.bold,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface),
                              ),
                              Text(
                                type,
                                style: CustomTextStyle.bodyMedium(context)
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
                                style: CustomTextStyle.bodyMedium(context)
                                    .copyWith(
                                        fontWeight: FontWeight.bold,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface),
                              ),
                              Text(
                                timeStampformattedDate,
                                style: CustomTextStyle.bodyMedium(context)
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
                            style: CustomTextStyle.bodyMedium(context).copyWith(
                                color: Theme.of(context).colorScheme.onSurface),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 5),
            if (status != 'Open')
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: SizedBox(
                  width: double.infinity,
                  child: Container(
                    decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(15),
                        color: ThemeHandler.aprimaryColorWithAlpha(context)),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            replayedAtformattedDate,
                            style: CustomTextStyle.bodyMedium(context).copyWith(
                                color: Theme.of(context).colorScheme.onSurface),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            "Reply:",
                            style: CustomTextStyle.bodyMedium(context).copyWith(
                                fontWeight: FontWeight.bold,
                                color: Theme.of(context).colorScheme.onSurface),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            reply,
                            style: CustomTextStyle.bodyMedium(context).copyWith(
                                color: Theme.of(context).colorScheme.onSurface),
                          ),
                        ],
                      ),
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
