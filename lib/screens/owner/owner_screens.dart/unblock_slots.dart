import 'package:turf/components/loading_progress_indicator.dart';
import 'package:turf/components/network_check/network_status_helper.dart';
import 'package:turf/components/network_check/network_widget.dart';
import 'package:turf/screens/user/booking/booking_service.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:turf/widgets/back_button.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';

class UnblockSlotsScreen extends StatefulWidget {
  final DocumentSnapshot turfId;
  final String turfSize;
  const UnblockSlotsScreen({
    super.key,
    required this.turfId,
    required this.turfSize,
  });

  @override
  State<UnblockSlotsScreen> createState() => _UnblockSlotsScreenState();
}

class _UnblockSlotsScreenState extends State<UnblockSlotsScreen> {
  final BookingComponents bookingService = BookingComponents();
  String? userEmail;
  bool isLoading = false;
  List<Map<String, dynamic>> blockedSlots = [];

  void showSnackbar(String message, bool isError) {
    final snackBar = SnackBar(
      content: Row(
        children: [
          Icon(
            isError ? Icons.error_outline : Icons.check_circle,
            color: Colors.white,
            size: 24,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
      ),
      margin: const EdgeInsets.all(10),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      backgroundColor: isError ? Colors.red.shade600 : Colors.green.shade600,
      elevation: 4,
      duration: const Duration(seconds: 3),
    );

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(snackBar);
  }

  Future<String> getUserEmail() async {
    String email = await bookingService.getUserEmail();
    if (email.isEmpty) {
      showSnackbar('Error User email not found', true);
    }
    return email;
  }

  @override
  void initState() {
    super.initState();
    isLoading = true;
    getUserEmail().then((email) {
      userEmail = email;
      _fetchBlockedSlots();
    });
  }

  Future<void> _fetchBlockedSlots() async {
    try {
      final firestore = FirebaseFirestore.instance;

      // Get all documents from BlockedSlots collection
      final blockedSlotsQuery = await firestore
          .collection('Turfs')
          .doc(widget.turfId.id)
          .collection('BlockedSlots')
          .get();

      List<Map<String, dynamic>> allBlockedSlots = [];

      for (var doc in blockedSlotsQuery.docs) {
        final data = doc.data();
        final date = doc.id;

        // Check all session keys
        for (var sessionKey in ['Twilight', 'Morning', 'Noon', 'Evening']) {
          if (data.containsKey(sessionKey) && data[sessionKey] is List) {
            final slots = data[sessionKey] as List<dynamic>;

            for (var slot in slots) {
              if (slot['isBlocked'] == true &&
                  slot['blocked_by'] == userEmail) {
                allBlockedSlots.add({
                  ...slot,
                  'date': date,
                  'sessionKey': sessionKey,
                  'documentId': doc.id,
                });
              }
            }
          }
        }
      }

      setState(() {
        blockedSlots = allBlockedSlots;
        isLoading = false;
      });
    } catch (e) {
      debugPrint('Error fetching blocked slots: $e');
      showSnackbar('Failed to load blocked slots', true);
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> _unblockSlot(Map<String, dynamic> slot) async {
    try {
      final firestore = FirebaseFirestore.instance;
      final date = slot['date'];
      final sessionKey = slot['sessionKey'];
      final startTime = slot['start_time'];
      final endTime = slot['end_time'];

      // Update BlockedSlots collection - set isBlocked to false
      final blockedSlotsRef = firestore
          .collection('Turfs')
          .doc(widget.turfId.id)
          .collection('BlockedSlots')
          .doc(date);

      final blockedDoc = await blockedSlotsRef.get();
      if (blockedDoc.exists) {
        final data = blockedDoc.data() ?? {};
        if (data.containsKey(sessionKey) && data[sessionKey] is List) {
          List<dynamic> slots = List.from(data[sessionKey]);

          for (int i = 0; i < slots.length; i++) {
            if (slots[i]['start_time'] == startTime &&
                slots[i]['end_time'] == endTime &&
                slots[i]['isBlocked'] == true) {
              slots[i]['isBlocked'] = false;
              slots[i]['ishold'] = false;
              break;
            }
          }

          await blockedSlotsRef.update({
            sessionKey: slots,
            'last_updated': FieldValue.serverTimestamp(),
          });
        }
      }

      // Update main Slots collection - set isdeactivated to false
      final slotsRef = firestore
          .collection('Turfs')
          .doc(widget.turfId.id)
          .collection('Slots')
          .doc(date);

      final slotsDoc = await slotsRef.get();
      if (slotsDoc.exists) {
        final data = slotsDoc.data() ?? {};
        if (data.containsKey(sessionKey) && data[sessionKey] is List) {
          List<dynamic> slots = List.from(data[sessionKey]);

          for (int i = 0; i < slots.length; i++) {
            if (slots[i]['start_time'] == startTime &&
                slots[i]['end_time'] == endTime) {
              slots[i]['isdeactivated'] = false;
              slots[i]['deactivated_by'] = '';
              slots[i]['deactivated_at'] = '';
              break;
            }
          }

          await slotsRef.update({
            sessionKey: slots,
          });
        }
      }

      showSnackbar('Slot unblocked successfully!', false);

      // Refresh the list
      _fetchBlockedSlots();
    } catch (e) {
      debugPrint('Error unblocking slot: $e');
      showSnackbar('Failed to unblock slot', true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<ConnectivityResult>(
      stream: NetworkHelper.connectivityStream.map(
          (list) => list.isNotEmpty ? list.first : ConnectivityResult.none),
      builder: (context, connectivitySnapshot) {
        final isOnline = connectivitySnapshot.data != ConnectivityResult.none;

        if (!isOnline) {
          return _buildOfflineUI();
        }

        return _buildPageScreenUI(context);
      },
    );
  }

  Widget _buildOfflineUI() {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            NoWifiIcon(
                size: 150,
                color: Theme.of(context).colorScheme.primary.withOpacity(0.5)),
            const SizedBox(height: 20),
            Text(
              'No Internet Connection',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: Theme.of(context).colorScheme.tertiary,
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 10),
            Text('Please check your network settings',
                style: Theme.of(context).textTheme.bodyLarge!.copyWith(
                      color: Theme.of(context).colorScheme.tertiary,
                    )),
            const SizedBox(height: 20),
            FilledButton.icon(
              icon: const Icon(Icons.refresh),
              label: const Text('Retry Connection'),
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.tertiary,
                foregroundColor: Theme.of(context).colorScheme.onTertiary,
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
              onPressed: () {
                setState(() {});
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPageScreenUI(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Unblock Slots',
          style: CustomTextStyle.titleMedium(context).copyWith(
            color: Theme.of(context).colorScheme.onSurface,
            fontWeight: FontWeight.bold,
          ),
        ),
        leading: BackButtonWidget(
          color: Theme.of(context).colorScheme.onSurface,
        ),
      ),
      body: isLoading
          ? const LoadingProgressIndicator()
          : blockedSlots.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.block,
                        size: 80,
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withOpacity(0.5),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No blocked slots found',
                        style: CustomTextStyle.bodyMedium(context).copyWith(
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _fetchBlockedSlots,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: blockedSlots.length,
                    itemBuilder: (context, index) {
                      final slot = blockedSlots[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        elevation: 2,
                        child: ListTile(
                          leading: Icon(
                            Icons.access_time,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          title: Text(
                            '${slot['start_time']} - ${slot['end_time']}',
                            style: CustomTextStyle.bodyMedium(context).copyWith(
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                          ),
                          subtitle: Text(
                            'Date: ${slot['date']} • Session: ${slot['sessionKey']}',
                            style: CustomTextStyle.bodySmall(context).copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withOpacity(0.7),
                            ),
                          ),
                          trailing: FilledButton(
                            onPressed: () => _unblockSlot(slot),
                            style: FilledButton.styleFrom(
                              backgroundColor:
                                  Theme.of(context).colorScheme.primary,
                              foregroundColor:
                                  Theme.of(context).colorScheme.onError,
                            ),
                            child: const Text('Unblock'),
                          ),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
