// ignore_for_file: must_be_immutable, library_private_types_in_public_api, non_constant_identifier_names

import 'package:turf/firebase/firebase_service.dart';
import 'package:turf/screens/admin/templates/booking_template.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';

class TurfBookingPage extends StatefulWidget {
  final String turfId;
  const TurfBookingPage({super.key, required this.turfId});

  @override
  _TurfBookingPageState createState() => _TurfBookingPageState();
}

class _TurfBookingPageState extends State<TurfBookingPage> {
  Stream<List<BookingHistory>> fetchTurfsBookingStream() {
    return FirebaseFirestore.instance
        .collection('Bookings-History')
        .where("turf_id", isEqualTo: widget.turfId)
        .orderBy('date', descending: true)
        .snapshots()
        .asyncMap((snapshot) async => await Future.wait(
              snapshot.docs.map((doc) => BookingHistory.fromFirestore(doc)),
            ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StreamBuilder<List<BookingHistory>>(
        stream: fetchTurfsBookingStream(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return _buildMessage(context, 'Error: ${snapshot.error}');
          }

          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return _buildMessage(context, 'No bookings found');
          }

          final bookings = snapshot.data!;
          final bookCount = bookings.length.toString();

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _buildSummaryCards(context, bookings),
                const SizedBox(height: 16),
                PaginatedDataTable(
                  showEmptyRows: false,
                  header: Text(
                    "Bookings History ($bookCount)",
                    style: CustomTextStyle.titleMedium(context).copyWith(
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  columns: _buildColumns(context),
                  source: BookingDataTableSource(context, bookings),
                  rowsPerPage: _calculateRowsPerPage(context),
                  columnSpacing: 20, // Reduced for better fit
                  dataRowHeight: 60,
                  headingRowHeight: 60,
                  headingRowColor: WidgetStateProperty.all(
                    Theme.of(context).colorScheme.surfaceContainerHighest,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildSummaryCards(
      BuildContext context, List<BookingHistory> bookings) {
    final totalRevenue = bookings.fold(0.0,
        (sum, booking) => sum + (double.tryParse(booking.totalAmount) ?? 0));
    final pendingPayments = bookings.where((b) => b.isAdvance).length;
    final completedPayments = bookings.length - pendingPayments;

    return Row(
      children: [
        _buildSummaryCard(
          context,
          'Total Revenue',
          '₹${totalRevenue.toStringAsFixed(2)}',
          FluentIcons.money_24_filled,
          Colors.green,
        ),
        const SizedBox(width: 12),
        _buildSummaryCard(
          context,
          'Completed',
          completedPayments.toString(),
          FluentIcons.checkmark_circle_24_filled,
          Colors.blue,
        ),
        const SizedBox(width: 12),
        _buildSummaryCard(
          context,
          'Pending',
          pendingPayments.toString(),
          FluentIcons.hourglass_24_filled,
          Colors.orange,
        ),
      ],
    );
  }

  Widget _buildSummaryCard(BuildContext context, String title, String value,
      IconData icon, Color color) {
    return Expanded(
      child: Card(
        child: Container(
          constraints: const BoxConstraints(
            minWidth: 120, // Minimum width to prevent excessive squeezing
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Icon and Title row
                Row(
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    Icon(icon, color: color, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        title,
                        style: CustomTextStyle.labelLarge(context).copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                // Value
                Text(
                  value,
                  style: CustomTextStyle.headlineSmall(context).copyWith(
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMessage(BuildContext context, String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Text(
          message,
          style: CustomTextStyle.bodyMedium(context).copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }

  List<DataColumn> _buildColumns(BuildContext context) {
    return [
      _buildDataColumn(context, 'Date'),
      _buildDataColumn(context, 'Time'),
      _buildDataColumn(context, 'Slots'),
      _buildDataColumn(context, 'Turf'),
      _buildDataColumn(context, 'User'),
      _buildDataColumn(context, 'Status'),
      _buildDataColumn(context, 'Amount'),
      _buildDataColumn(context, 'View'),
      _buildDataColumn(context, 'Delete'),
    ];
  }

  DataColumn _buildDataColumn(BuildContext context, String title) {
    return DataColumn(
      label: Expanded(
        child: Text(
          title,
          style: CustomTextStyle.labelLarge(context).copyWith(
            fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.onSurface,
          ),
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }

  int _calculateRowsPerPage(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final availableHeight =
        mediaQuery.size.height - mediaQuery.padding.top - 200;
    final rowsPerPage = (availableHeight / 60).floor();
    return rowsPerPage > 0 ? rowsPerPage : 5; // Minimum 5 rows
  }
}

class BookingDataTableSource extends DataTableSource {
  final BuildContext context;
  final List<BookingHistory> bookings;

  BookingDataTableSource(this.context, this.bookings);

  @override
  DataRow getRow(int index) {
    final booking = bookings[index];
    final date = booking.date!.toDate();
    final formattedDate =
        '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
    final formattedTime =
        '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';

    return DataRow(
      cells: [
        // Date
        DataCell(
          Text(
            formattedDate,
            style: CustomTextStyle.bodyMedium(context).copyWith(
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ),
        // Time
        DataCell(
          Text(
            formattedTime,
            style: CustomTextStyle.bodyMedium(context).copyWith(
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ),
        // Slots
        DataCell(
          Text(
            booking.noOfSlots,
            style: CustomTextStyle.bodyMedium(context).copyWith(
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ),
        // Turf Name
        DataCell(
          Tooltip(
            message: booking.turfId,
            child: Text(
              booking.turfId.length > 15
                  ? '${booking.turfId.substring(0, 15)}...'
                  : booking.turfId,
              style: CustomTextStyle.bodyMedium(context).copyWith(
                color: Theme.of(context).colorScheme.onSurface,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
        // Booked By
        DataCell(
          Tooltip(
            message: booking.userId,
            child: Text(
              booking.userId.length > 12
                  ? '${booking.userId.substring(0, 12)}...'
                  : booking.userId,
              style: CustomTextStyle.bodyMedium(context).copyWith(
                color: Theme.of(context).colorScheme.onSurface,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
        // Status
        DataCell(_buildStatusChip(booking.isAdvance)),
        // Amount
        DataCell(
          Text(
            '₹${booking.totalAmount}',
            style: CustomTextStyle.bodyMedium(context).copyWith(
              color: Theme.of(context).colorScheme.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        // View Action
        DataCell(
          _buildActionButton(
            icon: FluentIcons.eye_20_filled,
            color: Colors.blue,
            onPressed: () => _showSlotsDialog(booking.bookedSlotList),
            tooltip: 'View Slots',
          ),
        ),
        // Delete Action
        DataCell(
          _buildActionButton(
            icon: FluentIcons.delete_20_filled,
            color: Colors.red,
            onPressed: () => _confirmDelete(booking.id),
            tooltip: 'Delete Booking',
          ),
        ),
      ],
    );
  }

  Widget _buildStatusChip(bool isAdvance) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: isAdvance
            ? Colors.orange.withOpacity(0.2)
            : Colors.green.withOpacity(0.2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isAdvance ? Colors.orange : Colors.green,
          width: 1,
        ),
      ),
      child: Text(
        isAdvance ? "Pending" : "Paid",
        style: TextStyle(
          color: isAdvance ? Colors.orange.shade700 : Colors.green.shade700,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required Color color,
    required VoidCallback onPressed,
    required String tooltip,
  }) {
    return IconButton(
      iconSize: 20,
      padding: const EdgeInsets.all(8),
      constraints: const BoxConstraints(),
      onPressed: onPressed,
      icon: Icon(icon, color: color),
      tooltip: tooltip,
    );
  }

  void _showSlotsDialog(List<dynamic> items) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Theme.of(context).colorScheme.surface,
        title: Text(
          "Booked Slots",
          style: CustomTextStyle.titleMedium(context).copyWith(
            fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        content: SizedBox(
          width: 300,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Divider(),
              _buildSlotHeader(),
              const Divider(),
              SizedBox(
                height: 200,
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            items[index]['start_time'],
                            style: CustomTextStyle.bodyMedium(context).copyWith(
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                          ),
                          Icon(
                            Icons.arrow_forward,
                            size: 16,
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                          Text(
                            items[index]['end_time'],
                            style: CustomTextStyle.bodyMedium(context).copyWith(
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              "Close",
              style: TextStyle(
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSlotHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            "Start Time",
            style: CustomTextStyle.labelLarge(context).copyWith(
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(width: 16),
          Text(
            "End Time",
            style: CustomTextStyle.labelLarge(context).copyWith(
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(String bookingId) {
    showAdaptiveDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Theme.of(context).colorScheme.surface,
        title: Text(
          "Confirm Deletion",
          style: CustomTextStyle.titleMedium(context).copyWith(
            fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        content: Text(
          'Are you sure you want to delete this booking record? This action cannot be undone.',
          style: CustomTextStyle.bodyMedium(context).copyWith(
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              "Cancel",
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              BookingService().deleteBooking(bookingId);
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Booking deleted successfully'),
                  backgroundColor: Colors.green,
                ),
              );
            },
            child: const Text("Delete"),
          ),
        ],
      ),
    );
  }

  @override
  int get rowCount => bookings.length;

  @override
  bool get isRowCountApproximate => false;

  @override
  int get selectedRowCount => 0;
}
