import 'package:turf/components/loading_progress_indicator.dart';
import 'package:turf/components/network_check/network_status_helper.dart';
import 'package:turf/components/network_check/network_widget.dart';
import 'package:turf/screens/user/booking/booking_service.dart';
import 'package:turf/theme/app_color.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:turf/theme/theme_handler.dart';
import 'package:turf/widgets/back_button.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class UserRefundCancellationScreen extends StatefulWidget {
  final bool iscalledProfile;
  const UserRefundCancellationScreen(
      {super.key, required this.iscalledProfile});

  @override
  _UserRefundCancellationScreenState createState() =>
      _UserRefundCancellationScreenState();
}

class _UserRefundCancellationScreenState
    extends State<UserRefundCancellationScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  BookingComponents bookingService = BookingComponents();
  List<Map<String, dynamic>> bookings = [];
  List<Map<String, dynamic>> filteredBookings = [];
  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    setState(() {
      isLoading = true;
    });
    _initializeScreen();
  }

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

  Future<void> _initializeScreen() async {
    await fetchBookings();
    // Always filter to show only cancelled/refunded bookings
    _filterToCancelledRefunded();
  }

  Future<void> fetchBookings() async {
    try {
      setState(() {
        isLoading = true;
      });
      final currentUser = await getUserEmail();
      if (currentUser.isEmpty) {
        setState(() {
          isLoading = false;
        });
        return;
      }

      final querySnapshot = await _firestore
          .collection("Bookings-History")
          .where("user_id", isEqualTo: currentUser)
          .get();

      List<Map<String, dynamic>> tempBookings = [];

      for (var doc in querySnapshot.docs) {
        final data = doc.data();
        final turfDoc =
            await _firestore.collection("Turfs").doc(data["turf_id"]).get();
        final turfName = turfDoc.exists ? turfDoc["name"] : "Unknown Turf";

        final bookedSlots = data["booked_slots"] ?? [];
        final userBookedSlots = bookedSlots
            .where((slot) => slot["ishold_by"] == currentUser)
            .toList();

        // Safely parse all numeric values that might be Strings or numbers
        final double paidAmount =
            double.tryParse(data["paid_amount"].toString()) ?? 0.0;
        final double pricePerHour =
            double.tryParse(data["price_per_hour"].toString()) ?? 0.0;
        final double totalAmount =
            double.tryParse(data["total_amount"].toString()) ?? 0.0;
        final int noOfSlots = int.tryParse(data["no_of_slots"].toString()) ?? 0;

        tempBookings.add({
          "id": doc.id,
          "turf_name": turfName,
          "status":
              data["status"] ?? (data["is_advance"] ? "Pending" : "Confirmed"),
          "date": (data["date"]),
          "amount": paidAmount,
          "user_booked_slots": userBookedSlots,
          "booked_slots": bookedSlots,
          "payment_status": data["payment_status"] ?? "unpaid",
          "price_per_hour": pricePerHour,
          "total_price": totalAmount,
          "no_of_slots": noOfSlots,
          "user_id": data["user_id"] ?? "",
          "paid_amount": paidAmount,
          "is_advance": data["is_advance"] ?? false,
          "payment_id": data["payment_id"] ?? "",
          "is_refunded": data["is_refunded"] ?? false,
        });
      }

      tempBookings.sort((a, b) {
        final dateA = (a["date"] as Timestamp).toDate();
        final dateB = (b["date"] as Timestamp).toDate();
        return dateB.compareTo(dateA);
      });

      setState(() {
        bookings = tempBookings;
        isLoading = false;
      });
    } catch (e) {
      setState(() {
        isLoading = false;
      });
      print("Error fetching bookings: $e");
    }
  }

  void _filterToCancelledRefunded() {
    setState(() {
      filteredBookings = bookings
          .where((booking) =>
              booking["status"] == "Cancelled" ||
              booking["status"] == "Refunded")
          .toList();
    });
  }

  String _formatRefundStatusTime(Timestamp timestamp) {
    final date = timestamp.toDate();
    return DateFormat('dd/MM/yyyy h:mm a').format(date);
  }

  void _showRefundStatusDialog(Map<String, dynamic> booking) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: ThemeHandler.aprimaryColorWithAlpha(context),
          title: Align(
            alignment: Alignment.center,
            child: Text(
              'Refund Status',
              style: CustomTextStyle.titleMedium(context).copyWith(
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Initiation',
                      style: CustomTextStyle.bodyMedium(context).copyWith(
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    _formatRefundStatusTime(booking["date"] as Timestamp),
                    style: CustomTextStyle.bodyMedium(context).copyWith(
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Status',
                      style: CustomTextStyle.bodyMedium(context).copyWith(
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    booking["is_refunded"] ? 'Completed' : 'Processing',
                    style: CustomTextStyle.bodyMedium(context).copyWith(
                      color: booking["is_refunded"]
                          ? AppColors.green
                          : Colors.amber,
                    ),
                  ),
                ],
              ),
              if (booking["is_refunded"]) ...[
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Refund Amount',
                        style: CustomTextStyle.bodyMedium(context).copyWith(
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      '₹${booking["amount"]?.toStringAsFixed(2)}',
                      style: CustomTextStyle.bodyMedium(context).copyWith(
                        color: AppColors.green,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: Align(
                alignment: Alignment.center,
                child: Text(
                  'Close',
                  style: CustomTextStyle.titleMedium(context).copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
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
                    fontFamily: "Poppins",
                  ),
            ),
            const SizedBox(height: 10),
            Text('Please check your network settings',
                style: Theme.of(context).textTheme.bodyLarge!.copyWith(
                      color: Theme.of(context).colorScheme.tertiary,
                      fontFamily: "Poppins",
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
              onPressed: () async {
                final result = await Connectivity().checkConnectivity();
                if (result != ConnectivityResult.none) {
                  setState(() {
                    fetchBookings();
                  });
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPageScreenUI(BuildContext context) {
    return Scaffold(
      appBar: PreferredSize(
          preferredSize: const Size.fromHeight(kToolbarHeight),
          child: AppBar(
            automaticallyImplyLeading: false,
            backgroundColor: AppColors.tertiary3,
            title: Row(
              children: [
                if (widget.iscalledProfile)
                  const BackButtonWidget(
                    color: Colors.white,
                  ),
                const SizedBox(width: 30),
                Text(
                  'Refund and Cancellation',
                  style: CustomTextStyle.titleMedium(context).copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontFamily: "Poppins",
                  ),
                ),
                const Spacer(),
              ],
            ),
          )),
      // FIXED: Remove Expanded, use proper body structure
      body: isLoading
          ? const Center(
              child: LoadingProgressIndicator(),
            )
          : Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: filteredBookings.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.cancel_schedule_send,
                              size: 60,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withOpacity(0.5)),
                          const SizedBox(height: 16),
                          Text(
                            "No Cancelled or Refunded Bookings",
                            style: CustomTextStyle.bodyMedium(context).copyWith(
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withOpacity(0.7),
                              fontFamily: "Poppins",
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      physics: const BouncingScrollPhysics(),
                      itemCount: filteredBookings.length,
                      itemBuilder: (context, index) {
                        final booking = filteredBookings[index];
                        Color statusColor = Colors.grey;
                        IconData statusIcon = Icons.hourglass_empty;
                        String statusText = booking["status"];

                        if (booking["status"] == "Cancelled") {
                          statusColor = Colors.red;
                          statusIcon = Icons.cancel;
                          if (booking["is_refunded"] == true) {
                            statusText = "Refunded";
                            statusColor = Colors.blue;
                            statusIcon = Icons.currency_exchange;
                          }
                        }

                        return Container(
                          margin: const EdgeInsets.only(bottom: 16),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.surface,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.1),
                                blurRadius: 8,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(16),
                              child: Padding(
                                padding: const EdgeInsets.all(16.0),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            booking["turf_name"],
                                            style: CustomTextStyle.titleSmall(
                                                    context)
                                                .copyWith(
                                              fontWeight: FontWeight.bold,
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .onSurface,
                                              fontFamily: "Poppins",
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: statusColor.withOpacity(0.2),
                                            borderRadius:
                                                BorderRadius.circular(12),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(statusIcon,
                                                  size: 14, color: statusColor),
                                              const SizedBox(width: 4),
                                              Text(
                                                statusText,
                                                style:
                                                    CustomTextStyle.labelSmall(
                                                            context)
                                                        .copyWith(
                                                  fontWeight: FontWeight.bold,
                                                  color: statusColor,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Row(
                                      children: [
                                        Icon(Icons.calendar_today,
                                            size: 16,
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onSurface
                                                .withOpacity(0.6)),
                                        const SizedBox(width: 4),
                                        Text(
                                          DateFormat('EEEE, MMMM d, y').format(
                                              (booking["date"] as Timestamp)
                                                  .toDate()),
                                          style:
                                              CustomTextStyle.bodySmall(context)
                                                  .copyWith(
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onSurface
                                                .withOpacity(0.8),
                                            fontFamily: "Poppins",
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    if (booking["user_booked_slots"]
                                        .isNotEmpty) ...[
                                      Text(
                                        "Booked Slots:",
                                        style:
                                            CustomTextStyle.bodyMedium(context)
                                                .copyWith(
                                          fontWeight: FontWeight.bold,
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onSurface,
                                          fontFamily: "Poppins",
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 8,
                                        children: booking["user_booked_slots"]
                                            .map<Widget>((slot) {
                                          return Chip(
                                            label: Text(
                                              "${slot['start_time']} - ${slot['end_time']}",
                                              style: CustomTextStyle.labelSmall(
                                                      context)
                                                  .copyWith(
                                                color: Theme.of(context)
                                                    .colorScheme
                                                    .onSurface,
                                                fontFamily: "Poppins",
                                              ),
                                            ),
                                            backgroundColor: Theme.of(context)
                                                .colorScheme
                                                .secondaryContainer,
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            visualDensity:
                                                VisualDensity.compact,
                                          );
                                        }).toList(),
                                      ),
                                      const SizedBox(height: 12),
                                    ],
                                    const Divider(height: 1),
                                    const SizedBox(height: 12),
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          "Total Amount:",
                                          style: CustomTextStyle.bodyMedium(
                                                  context)
                                              .copyWith(
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onSurface
                                                .withOpacity(0.8),
                                            fontFamily: "Poppins",
                                          ),
                                        ),
                                        Text(
                                          "₹${(booking["amount"] as num).toStringAsFixed(2)}",
                                          style: CustomTextStyle.titleSmall(
                                                  context)
                                              .copyWith(
                                            fontWeight: FontWeight.bold,
                                            fontFamily: "Poppins",
                                            color: Colors.green.shade600,
                                          ),
                                        ),
                                      ],
                                    ),
                                    // Add Check Progress button for refunded bookings
                                    if (booking["status"] == "Cancelled" &&
                                        booking["is_refunded"] == true)
                                      Padding(
                                        padding: const EdgeInsets.only(top: 12),
                                        child: SizedBox(
                                          width: double.infinity,
                                          child: ElevatedButton(
                                            onPressed: () {
                                              _showRefundStatusDialog(booking);
                                            },
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor:
                                                  AppColors.darkBlue,
                                              foregroundColor: Colors.white,
                                            ),
                                            child: Text(
                                              "Check Refund Progress",
                                              style:
                                                  CustomTextStyle.labelMedium(
                                                          context)
                                                      .copyWith(
                                                color: Colors.white,
                                                fontWeight: FontWeight.bold,
                                                fontFamily: "Poppins",
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
    );
  }
}
