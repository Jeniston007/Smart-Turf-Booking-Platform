import 'package:turf/screens/routes/admin_menu_list.dart';
import 'package:turf/theme/app_color.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../booking_details_screen.dart';

class CancelRefundScreen extends StatefulWidget {
  const CancelRefundScreen({super.key});

  @override
  State<CancelRefundScreen> createState() => _CancelRefundScreenState();
}

class _CancelRefundScreenState extends State<CancelRefundScreen> {
  // Stream that fetches only 'Cancelled' or 'Refunded' bookings
  Stream<QuerySnapshot> fetchCancelledAndRefundedBookings() {
    return FirebaseFirestore.instance
        .collection('Bookings-History')
        .where('status', whereIn: ['Cancelled', 'Refunded'])
        .orderBy('updated_at', descending: true)
        .snapshots();
  }

  @override
  Widget build(BuildContext context) {
    double totalWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      drawer: totalWidth < 800
          ? const Drawer(
              width: 250,
              child: AdminMenuList(),
            )
          : null,
      appBar: AppBar(
        title: const Text('Cancellations & Refunds'),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: fetchCancelledAndRefundedBookings(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return Center(
              child: Text(
                'No cancelled or refunded bookings found.',
                style: CustomTextStyle.bodyMedium(context).copyWith(
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
            );
          }

          final bookings = snapshot.data!.docs;
          final String headerText = "Total Records - ${bookings.length}";

          return SingleChildScrollView(
            scrollDirection: Axis.vertical,
            child: SizedBox(
              width: MediaQuery.of(context).size.width,
              child: PaginatedDataTable(
                headingRowColor:
                    WidgetStateProperty.all(Colors.deepPurple.withAlpha(480)),
                headingRowHeight: 50,
                showEmptyRows: false,
                header: Text(
                  headerText,
                  style: CustomTextStyle.titleMedium(context).copyWith(
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                columns: _buildDataColumns(context),
                source: BookingDataTableSource(context, bookings),
                rowsPerPage: 10,
              ),
            ),
          );
        },
      ),
    );
  }

  List<DataColumn> _buildDataColumns(BuildContext context) {
    return [
      DataColumn(label: _styledLabel(context, 'Turf Name')),
      DataColumn(label: _styledLabel(context, 'Turf ID')),
      DataColumn(
          label: _styledLabel(context, 'Customer (User ID)')), // <-- MODIFIED
      DataColumn(label: _styledLabel(context, 'Booking Date')),
      DataColumn(label: _styledLabel(context, 'Slots')),
      DataColumn(label: _styledLabel(context, 'Total Price')),
      DataColumn(label: _styledLabel(context, 'Amount Paid')),
      DataColumn(label: _styledLabel(context, 'Status')),
      DataColumn(label: _styledLabel(context, 'View')),
    ];
  }

  Widget _styledLabel(BuildContext context, String label) {
    return Text(
      label,
      style: CustomTextStyle.labelLarge(context).copyWith(
        fontWeight: FontWeight.bold,
        color: AppColors.white,
      ),
    );
  }
}

class BookingDataTableSource extends DataTableSource {
  final BuildContext context;
  final List<DocumentSnapshot> bookings;

  BookingDataTableSource(this.context, this.bookings);

  @override
  DataRow getRow(int index) {
    final booking = bookings[index];
    final data = booking.data() as Map<String, dynamic>;

    // Format Date
    final String formattedDate;
    if (data['date'] != null) {
      final date = (data['date'] as Timestamp).toDate();
      formattedDate = DateFormat('dd/MM/yyyy').format(date);
    } else {
      formattedDate = 'N/A';
    }

    // --- UPDATED CUSTOMER LOGIC ---
    // Show user_id in the Customer column, fallback to N/A
    final String customer = data['user_id']?.toString() ?? 'N/A';

    // Get Turf ID
    final String turfId = data['turf_id']?.toString() ?? 'N/A';

    // Format Slots
    final String slots = data['no_of_slots']?.toString() ?? 'N/A';

    // Format Prices
    final double total =
        double.tryParse(data['total_price']?.toString() ?? '0.0') ?? 0.0;
    final double paid =
        double.tryParse(data['paid_amount']?.toString() ?? '0.0') ?? 0.0;
    final String formattedTotal = total.toStringAsFixed(2);
    final String formattedPaid = paid.toStringAsFixed(2);

    // Format Status
    final String status = data['status']?.toString() ?? 'N/A';
    final Color statusColor = status == 'Refunded' ? Colors.blue : Colors.red;

    return DataRow(cells: [
      DataCell(
        FutureBuilder<DocumentSnapshot>(
          future: (turfId != 'N/A')
              ? FirebaseFirestore.instance.collection('Turfs').doc(turfId).get()
              : null,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return Text("...",
                  style: CustomTextStyle.labelLarge(context).copyWith(
                      color: Theme.of(context).colorScheme.onSurface));
            }
            if (!snapshot.hasData || !snapshot.data!.exists) {
              return Text("N/A",
                  style: CustomTextStyle.labelLarge(context).copyWith(
                      color: Theme.of(context).colorScheme.onSurface));
            }

            final turfData = snapshot.data!.data() as Map<String, dynamic>;
            final String name = turfData['name'] ?? 'N/A';

            return Text(name,
                style: CustomTextStyle.labelLarge(context)
                    .copyWith(color: Theme.of(context).colorScheme.onSurface));
          },
        ),
      ),
      DataCell(Text(turfId,
          style: CustomTextStyle.labelLarge(context)
              .copyWith(color: Theme.of(context).colorScheme.onSurface))),

      // --- MODIFIED CELL ---
      // This cell now shows the user_id
      DataCell(Text(customer,
          style: CustomTextStyle.labelLarge(context)
              .copyWith(color: Theme.of(context).colorScheme.onSurface))),

      // User ID cell removed

      DataCell(Text(formattedDate,
          style: CustomTextStyle.labelLarge(context)
              .copyWith(color: Theme.of(context).colorScheme.onSurface))),
      DataCell(Text(slots,
          style: CustomTextStyle.labelLarge(context)
              .copyWith(color: Theme.of(context).colorScheme.onSurface))),
      DataCell(Text(formattedTotal,
          style: CustomTextStyle.labelLarge(context)
              .copyWith(color: Theme.of(context).colorScheme.onSurface))),
      DataCell(Text(formattedPaid,
          style: CustomTextStyle.labelLarge(context)
              .copyWith(color: Theme.of(context).colorScheme.onSurface))),
      DataCell(
        Chip(
          label: Text(
            status,
            style: CustomTextStyle.labelSmall(context).copyWith(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
          backgroundColor: statusColor,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        ),
      ),
      DataCell(IconButton(
        onPressed: () {
          // Add the document ID to the map before passing it
          final bookingDataWithId = data..['id'] = booking.id;
          Get.to(() => BookingDetailScreen(booking: bookingDataWithId));
        },
        icon: const Icon(
          FluentIcons.eye_32_filled,
          size: 18,
        ),
      )),
    ]);
  }

  @override
  int get rowCount => bookings.length;

  @override
  int get selectedRowCount => 0;

  @override
  bool get isRowCountApproximate => false;
}
