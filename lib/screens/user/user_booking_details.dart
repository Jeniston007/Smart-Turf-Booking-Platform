import 'package:turf/components/loading_progress_indicator.dart';
import 'package:turf/components/network_check/network_status_helper.dart';
import 'package:turf/components/network_check/network_widget.dart';
import 'package:turf/screens/user/booking/booking_service.dart';
import 'package:turf/screens/user/booking_details_screen.dart';
import 'package:turf/theme/app_color.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:turf/theme/gradiant_elevated_button.dart';
import 'package:turf/widgets/back_button.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

class UserBookingDetailsScreen extends StatefulWidget {
  final bool iscalledProfile;
  const UserBookingDetailsScreen({super.key, required this.iscalledProfile});

  @override
  _UserBookingDetailsScreenState createState() =>
      _UserBookingDetailsScreenState();
}

class _UserBookingDetailsScreenState extends State<UserBookingDetailsScreen> {
  // final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  BookingComponents bookingService = BookingComponents();
  List<Map<String, dynamic>> bookings = [];
  List<Map<String, dynamic>> filteredBookings = [];
  String _filterStatus = 'All';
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
    await fetchBookings(); // Wait for bookings to load

    if (widget.iscalledProfile) {
      setState(() {
        _filterStatus = 'Cancelled/Refunded';
      });
      _filterBookings('Cancelled/Refunded');
    } else {
      _filterBookings('All'); // Apply default filter
    }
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

        // Calculate if booking time has passed
        final bookingDate = (data["date"] as Timestamp).toDate();
        final now = DateTime.now();
        bool isBookingTimePassed = bookingDate.isBefore(now);

        // ============ FIXED DATA PARSING ============
        // Safely parse all numeric values that might be Strings or numbers
        final double paidAmount =
            double.tryParse(data["paid_amount"].toString()) ?? 0.0;
        final double pricePerHour =
            double.tryParse(data["price_per_hour"].toString()) ?? 0.0;
        final double totalAmount =
            double.tryParse(data["total_amount"].toString()) ?? 0.0;
        final int noOfSlots = int.tryParse(data["no_of_slots"].toString()) ?? 0;
        // ============================================

        tempBookings.add({
          "id": doc.id,
          "turf_name": turfName,
          "status":
              data["status"] ?? (data["is_advance"] ? "Pending" : "Confirmed"),
          "date": (data["date"]),
          "amount": paidAmount, // Use the safe double value
          "user_booked_slots": userBookedSlots,
          "booked_slots": bookedSlots,
          "payment_status": data["payment_status"] ?? "unpaid",
          "price_per_hour": pricePerHour, // Use the safe double value
          "total_price": totalAmount, // Use the safe double value
          "no_of_slots": noOfSlots, // Use the safe int value
          "user_id": data["user_id"] ?? "",
          "paid_amount": paidAmount, // Use the safe double value
          "is_advance": data["is_advance"] ?? false,
          "payment_id": data["payment_id"] ?? "",
          "is_booking_time_passed": isBookingTimePassed,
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
        filteredBookings = tempBookings;
        isLoading = false;
      });
    } catch (e) {
      setState(() {
        isLoading = false;
      });
      print("Error fetching bookings: $e");
    }
  }

  void _filterBookings(String status) {
    setState(() {
      _filterStatus = status;
      if (status == 'All') {
        filteredBookings = bookings;
      } else if (status == 'Cancelled/Refunded') {
        filteredBookings = bookings
            .where((booking) =>
                booking["status"] == "Cancelled" ||
                booking["status"] == "Refunded")
            .toList();
      } else {
        filteredBookings =
            bookings.where((booking) => booking["status"] == status).toList();
      }
    });
    // Remove loading state from filter function since it's not async
  }

  Future<void> _handlePayment(String bookingId) async {
    try {
      await _firestore.collection("Bookings-History").doc(bookingId).update({
        "payment_status": "paid",
        "status": "Confirmed",
      });

      await fetchBookings();

      Get.snackbar(
        "Success",
        "Payment processed successfully",
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.green,
        colorText: Colors.white,
      );
    } catch (e) {
      Get.snackbar(
        "Error",
        "Failed to process payment: $e",
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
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
                  'Booking Details',
                  style: CustomTextStyle.titleMedium(context).copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontFamily: "Poppins",
                  ),
                ),
                const Spacer(),
                PopupMenuButton<String>(
                  icon: const Icon(Icons.filter_list, color: Colors.white),
                  onSelected: _filterBookings,
                  itemBuilder: (BuildContext context) {
                    return ['All', 'Pending', 'Confirmed', 'Cancelled/Refunded']
                        .map((String choice) {
                      return PopupMenuItem<String>(
                        value: choice,
                        child: Text(choice),
                      );
                    }).toList();
                  },
                ),
              ],
            ),
          )),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.start,
                children: [
                  _buildFilterChip('All'),
                  _buildFilterChip('Pending'),
                  _buildFilterChip('Confirmed'),
                  _buildFilterChip('Cancelled/Refunded'),
                ],
              ),
            ),
          ),
          Expanded(
            child: isLoading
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
                                Icon(Icons.event_note,
                                    size: 60,
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurface
                                        .withOpacity(0.5)),
                                const SizedBox(height: 16),
                                Text(
                                  "No Bookings Found",
                                  style: CustomTextStyle.bodyMedium(context)
                                      .copyWith(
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

                              if (booking["status"] == "Confirmed") {
                                statusColor = Colors.green;
                                statusIcon = Icons.check_circle;
                              } else if (booking["status"] == "Cancelled") {
                                statusColor = Colors.red;
                                statusIcon = Icons.cancel;
                                if (booking["is_refunded"] == true) {
                                  statusText = "Refunded";
                                  statusColor = Colors.blue;
                                  statusIcon = Icons.currency_exchange;
                                }
                              } else if (booking["status"] == "Pending") {
                                statusColor = Colors.amber;
                                statusIcon = Icons.access_time;
                              }

                              final isBookingTimePassed =
                                  booking["is_booking_time_passed"] ?? false;
                              final showPayButton =
                                  booking["status"] == "Pending" &&
                                      booking["payment_status"] == "unpaid" &&
                                      !isBookingTimePassed;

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
                                    onTap: () async {
                                      // Make onTap async
                                      // Wait for the detail screen to close
                                      final result = await Get.to(() =>
                                          BookingDetailScreen(
                                              booking: booking));

                                      // If it returns true (from our pop), refresh the list.
                                      if (result == true) {
                                        fetchBookings();
                                      }
                                    },
                                    child: Padding(
                                      padding: const EdgeInsets.all(16.0),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  booking["turf_name"],
                                                  style: CustomTextStyle
                                                          .titleSmall(context)
                                                      .copyWith(
                                                    fontWeight: FontWeight.bold,
                                                    color: Theme.of(context)
                                                        .colorScheme
                                                        .onSurface,
                                                    fontFamily: "Poppins",
                                                  ),
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              ),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 8,
                                                        vertical: 4),
                                                decoration: BoxDecoration(
                                                  color: statusColor
                                                      .withOpacity(0.2),
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                ),
                                                child: Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    Icon(statusIcon,
                                                        size: 14,
                                                        color: statusColor),
                                                    const SizedBox(width: 4),
                                                    Text(
                                                      statusText,
                                                      style: CustomTextStyle
                                                              .labelSmall(
                                                                  context)
                                                          .copyWith(
                                                        fontWeight:
                                                            FontWeight.bold,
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
                                                DateFormat('EEEE, MMMM d, y')
                                                    .format((booking["date"]
                                                            as Timestamp)
                                                        .toDate()),
                                                style:
                                                    CustomTextStyle.bodySmall(
                                                            context)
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
                                              style: CustomTextStyle.bodyMedium(
                                                      context)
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
                                              children:
                                                  booking["user_booked_slots"]
                                                      .map<Widget>((slot) {
                                                return Chip(
                                                  label: Text(
                                                    "${slot['start_time']} - ${slot['end_time']}",
                                                    style: CustomTextStyle
                                                            .labelSmall(context)
                                                        .copyWith(
                                                      color: Theme.of(context)
                                                          .colorScheme
                                                          .onSurface,
                                                      fontFamily: "Poppins",
                                                    ),
                                                  ),
                                                  backgroundColor:
                                                      Theme.of(context)
                                                          .colorScheme
                                                          .secondaryContainer,
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            8),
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
                                                style:
                                                    CustomTextStyle.bodyMedium(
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
                                                // =========== FIXED LINE ============
                                                // Now that "amount" is guaranteed
                                                // to be a double from fetchBookings,
                                                // this is safe to do.
                                                "₹${(booking["amount"] as num).toStringAsFixed(2)}",
                                                // ======================================
                                                style:
                                                    CustomTextStyle.titleSmall(
                                                            context)
                                                        .copyWith(
                                                  fontWeight: FontWeight.bold,
                                                  fontFamily: "Poppins",
                                                  color: booking["status"] ==
                                                              "Cancelled" &&
                                                          booking["is_refunded"] ==
                                                              true
                                                      ? Colors.blue
                                                      : Colors.green,
                                                ),
                                              ),
                                            ],
                                          ),
                                          if (showPayButton)
                                            Padding(
                                              padding: const EdgeInsets.only(
                                                  top: 12),
                                              child: SizedBox(
                                                width: double.infinity,
                                                child: GradientButton(
                                                  onPressed: () {
                                                    Get.to(() =>
                                                        BookingDetailScreen(
                                                            booking: booking));
                                                  },
                                                  widget: Text(
                                                    "Pay Now",
                                                    style: CustomTextStyle
                                                            .labelLarge(context)
                                                        .copyWith(
                                                      color: Colors.white,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      fontFamily: "Poppins",
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          if (booking["status"] == "Pending" &&
                                              booking["payment_status"] ==
                                                  "unpaid" &&
                                              isBookingTimePassed)
                                            Padding(
                                              padding: const EdgeInsets.only(
                                                  top: 12),
                                              child: Container(
                                                width: double.infinity,
                                                padding:
                                                    const EdgeInsets.all(16),
                                                decoration: BoxDecoration(
                                                  color: Colors.grey
                                                      .withOpacity(0.2),
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                ),
                                                child: Text(
                                                  "Booking time has passed",
                                                  textAlign: TextAlign.center,
                                                  style: CustomTextStyle
                                                          .labelMedium(context)
                                                      .copyWith(
                                                    color: Theme.of(context)
                                                        .colorScheme
                                                        .onSurface,
                                                    fontFamily: "Poppins",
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
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label) {
    final isSelected = _filterStatus == label;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        checkmarkColor: Colors.white,
        label: Text(label),
        selected: isSelected,
        onSelected: (selected) => _filterBookings(label),
        selectedColor: AppColors.tertiary3,
        labelStyle: CustomTextStyle.labelMedium(context).copyWith(
          fontWeight: FontWeight.bold,
          fontFamily: "Poppins",
          color: isSelected
              ? Colors.white
              : Theme.of(context).colorScheme.onSurface,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    );
  }
}
