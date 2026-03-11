import 'package:turf/firebase/firebase_service.dart';
import 'package:turf/theme/app_color.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:turf/theme/gradiant_elevated_button.dart';
import 'package:turf/widgets/back_button.dart';
import 'package:turf/widgets/loading_screen.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; // Added import for Timestamp

class RaisedTicketReplyScreen extends StatefulWidget {
  final String ticketID;

  const RaisedTicketReplyScreen({super.key, required this.ticketID});

  @override
  State<RaisedTicketReplyScreen> createState() =>
      _RaisedTicketReplyScreenState();
}

class _RaisedTicketReplyScreenState extends State<RaisedTicketReplyScreen> {
  final TextEditingController replyController = TextEditingController();
  final TicketDataReferance ticketDataReferance = TicketDataReferance();

  String subject = '';
  String selectedStatus = 'Open';
  String body = '';
  String priority = '';
  String type = '';
  String reply = '';
  String replayedAt = '';
  String createAt = '';

  String ticketId = '';
  String fromEmail = '';
  String status = '';

  bool loading = false;

  @override
  void initState() {
    super.initState();

    _fetchTicketData();
  }

  @override
  void dispose() {
    replyController.dispose();
    super.dispose();
  }

  Future<void> _fetchTicketData() async {
    try {
      final ticketData = await ticketDataReferance.getTicket(widget.ticketID);
      if (ticketData != null) {
        setState(() {
          subject = ticketData['subject'] ?? '';
          body = ticketData['body'] ?? '';
          priority = ticketData['priority'] ?? '';
          type = ticketData['type'] ?? '';

          replyController.text = ticketData['reply'] ?? '';

          // Added check for Timestamp type to prevent error
          final replayedAtTimestamp = ticketData['replayed_at'] is Timestamp
              ? ticketData['replayed_at'] as Timestamp?
              : null;

          replayedAt = replayedAtTimestamp != null
              ? DateFormat('dd/MM/yyyy : hh.mm a')
                  .format(replayedAtTimestamp.toDate())
              : '';

          final createAtTimestamp = ticketData['time_stamp'] is Timestamp
              ? ticketData['time_stamp'] as Timestamp?
              : null;

          createAt = createAtTimestamp != null
              ? DateFormat('dd/MM/yyyy : hh.mm a')
                  .format(createAtTimestamp.toDate())
              : '';

          ticketId = ticketData['ticket_id'] ?? '';
          fromEmail = ticketData['from_email'] ?? '';
          selectedStatus = ticketData['status'] ?? '';
        });
      } else {
        Get.snackbar('Error', 'User not found',
            snackPosition: SnackPosition.BOTTOM);
      }
    } catch (e) {
      Get.snackbar('Error', 'Failed to fetch user data: $e',
          snackPosition: SnackPosition.BOTTOM);
    }
  }

  Future<void> _updateTicket() async {
    setState(() {
      loading = true;
    });
    try {
      await ticketDataReferance
          .updateTicket(
        documentId: widget.ticketID,
        subject: subject,
        body: body,
        priority: priority,
        type: type,
        reply: replyController.text,
        replayedAt: replayedAt,
        status: selectedStatus,
      )
          .whenComplete(() {
        setState(() {
          loading = false;
        });
        Get.back();
        Get.snackbar('Success', 'Ticket updated successfully!',
            snackPosition: SnackPosition.BOTTOM);
      });
    } catch (e) {
      Get.snackbar('Error', 'Failed to update Ticket: $e',
          snackPosition: SnackPosition.BOTTOM);
    }
  }

  @override
  Widget build(BuildContext context) {
    return loading
        ? const LoadingScreen()
        : Scaffold(
            appBar: AppBar(
              leading: const BackButtonWidget(),
              title: Text('Ticket Details: $ticketId}'),
              actions: [
                Container(
                  margin: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      color: (priority == 'Low')
                          ? Colors.green.withOpacity(0.1)
                          : (priority == 'High')
                              ? Colors.red.withOpacity(0.1)
                              : Colors.orange.withOpacity(0.1)),
                  child: Padding(
                    padding: const EdgeInsets.all(4.0),
                    child: Text(
                      priority,
                      style: CustomTextStyle.labelLarge(context).copyWith(
                          color: (priority == 'Low')
                              ? Colors.green
                              : (priority == 'High')
                                  ? Colors.red
                                  : Colors.orange),
                    ),
                  ),
                ),
              ],
            ),
            body: Padding(
              padding: const EdgeInsets.all(16.0),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Subject: $subject',
                        style: CustomTextStyle.labelLarge(context).copyWith(
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).colorScheme.onSurface)),
                    const SizedBox(height: 8),
                    Text('Email: $fromEmail',
                        style: CustomTextStyle.labelLarge(context).copyWith(
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).colorScheme.onSurface)),

                    const SizedBox(height: 8),
                    Text('Type: $type',
                        style: CustomTextStyle.labelLarge(context).copyWith(
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).colorScheme.onSurface)),
                    const SizedBox(height: 8),
                    // Text('Requested: ${widget.ticket.timeStamp.toDate().toLocal()}',
                    //     style: CustomTextStyle.labelLarge(context).copyWith(
                    //         fontWeight: FontWeight.bold,
                    //         color: Theme.of(context).colorScheme.onSurface)),
                    const SizedBox(height: 8),
                    Text('Body: $body',
                        style: CustomTextStyle.labelLarge(context).copyWith(
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).colorScheme.onSurface)),
                    const SizedBox(height: 16),
                    Text('Reply:',
                        style: CustomTextStyle.labelLarge(context).copyWith(
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).colorScheme.onSurface)),
                    const SizedBox(height: 8),
                    TextFormField(
                      maxLines: 8,
                      controller: replyController,
                      style: TextStyle(
                        color: Theme.of(context).brightness == Brightness.dark
                            ? Colors.white
                            : Colors.black,
                      ),
                      decoration: InputDecoration(
                        filled: true,
                        fillColor:
                            Theme.of(context).brightness == Brightness.dark
                                ? const Color(0xFF2C2C2C)
                                : Colors.white,
                        hintText: 'Your reply here...',
                        hintStyle: CustomTextStyle.labelLarge(context).copyWith(
                          color: Theme.of(context).brightness == Brightness.dark
                              ? Colors.white54
                              : AppColors.gray,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(
                            color:
                                Theme.of(context).brightness == Brightness.dark
                                    ? Colors.white54
                                    : AppColors.gray,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),
                    Text('Status:',
                        style: CustomTextStyle.labelLarge(context).copyWith(
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).colorScheme.onSurface)),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: 300,
                      child: DropdownButtonFormField<String>(
                        initialValue: selectedStatus,
                        onChanged: (value) {
                          setState(() {
                            selectedStatus = value!;
                          });
                        },
                        items: ['Open', 'In Progress', 'Pending', 'Closed']
                            .map((status) => DropdownMenuItem<String>(
                                  value: status,
                                  child: Text(
                                    status,
                                    style: CustomTextStyle.labelLarge(context)
                                        .copyWith(
                                            fontWeight: FontWeight.bold,
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onSurface),
                                  ),
                                ))
                            .toList(),
                      ),
                    ),
                    const SizedBox(height: 32),
                    Center(
                        child: GradientButton(
                            onPressed: _updateTicket,
                            widget: const Text(
                              'Submit',
                            ))),
                  ],
                ),
              ),
            ),
          );
  }
}
