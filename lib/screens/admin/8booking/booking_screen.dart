import 'package:turf/firebase/firebase_service.dart';
import 'package:turf/screens/admin/templates/booking_template.dart';
import 'package:turf/screens/routes/admin_menu_list.dart';
import 'package:turf/theme/app_color.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

class BookingScreen extends StatefulWidget {
  const BookingScreen({super.key});

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  final TextEditingController _searchController = TextEditingController();
  final currentUser = FirebaseAuth.instance.currentUser;
  String _searchQuery = '';
  DateTime? _selectedDate;

  TextStyle _headerStyle(BuildContext context) {
    return CustomTextStyle.labelLarge(context).copyWith(
      fontWeight: FontWeight.bold,
      color: AppColors.white,
    );
  }

  void _clearDateFilter() {
    setState(() {
      _selectedDate = null;
    });
  }

  late Stream<List<BookingHistory>> _bookingHistoryStream;

  @override
  void initState() {
    super.initState();
    _bookingHistoryStream = FirebaseFirestore.instance
        .collection('Bookings-History')
        .orderBy("date", descending: true)
        .snapshots()
        .asyncMap((snapshot) async {
      final futures =
          snapshot.docs.map((doc) => BookingHistory.fromFirestore(doc));
      return await Future.wait(futures);
    });
  }

  @override
  Widget build(BuildContext context) {
    double totalWidth = MediaQuery.of(context).size.width;
    bool isLargeScreen = totalWidth >= 800;

    return SafeArea(
      child: Scaffold(
        drawer: isLargeScreen ? null : const Drawer(child: AdminMenuList()),
        appBar: AppBar(
          title: Text(
            "Booking Management",
            style: CustomTextStyle.titleMedium(context).copyWith(
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ),
        body: Container(
          color: Theme.of(context).scaffoldBackgroundColor,
          child: SingleChildScrollView(
            child: Column(
              children: [
                const SizedBox(
                  height: 10,
                ),
                StreamBuilder<List<BookingHistory>>(
                  stream: _bookingHistoryStream,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: Padding(
                          padding: EdgeInsets.all(20.0),
                          child: CircularProgressIndicator(),
                        ),
                      );
                    }

                    if (snapshot.hasError) {
                      // Log the error for debugging
                      debugPrint('Booking stream error: ${snapshot.error}');
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(20.0),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.error_outline,
                                  size: 48, color: Colors.red.shade300),
                              const SizedBox(height: 16),
                              Text(
                                'Failed to load bookings',
                                style: CustomTextStyle.titleMedium(context),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Please try again later',
                                style: CustomTextStyle.labelMedium(context),
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    if (!snapshot.hasData || snapshot.data!.isEmpty) {
                      return const Center(
                        child: Padding(
                          padding: EdgeInsets.all(20.0),
                          child: Text('No bookings found'),
                        ),
                      );
                    }

                    final allBookings = snapshot.data!;

                    final filteredBookings = allBookings.where((booking) {
                      final query = _searchQuery.toLowerCase();

                      final userId = booking.userId.toLowerCase();
                      final turfId = booking.turfId.toLowerCase();

                      final matchesSearch =
                          userId.contains(query) || turfId.contains(query);

                      final matchesDate = _selectedDate == null
                          ? true
                          : booking.date != null &&
                              booking.date!.toDate().toLocal().year ==
                                  _selectedDate!.year &&
                              booking.date!.toDate().toLocal().month ==
                                  _selectedDate!.month &&
                              booking.date!.toDate().toLocal().day ==
                                  _selectedDate!.day;

                      return matchesSearch && matchesDate;
                    }).toList();

                    return PaginatedDataTable(
                      showEmptyRows: false,
                      headingRowColor: WidgetStateProperty.all(
                          Colors.deepPurple.withAlpha(480)),
                      headingRowHeight: 50,
                      header: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          SizedBox(
                              width: 280,
                              height: 40,
                              child: TextField(
                                style: CustomTextStyle.labelLarge(context)
                                    .copyWith(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface),
                                controller: _searchController,
                                decoration: InputDecoration(
                                  fillColor: Colors.white.withAlpha(50),
                                  filled: true,
                                  border: OutlineInputBorder(
                                    borderRadius: const BorderRadius.all(
                                        Radius.circular(10)),
                                    borderSide: BorderSide(
                                      color: Colors.deepPurple.withAlpha(50),
                                    ),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: const BorderRadius.all(
                                        Radius.circular(10)),
                                    borderSide: BorderSide(
                                      color: Colors.deepPurple.withAlpha(50),
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: const BorderRadius.all(
                                        Radius.circular(10)),
                                    borderSide: BorderSide(
                                      color: Colors.deepPurple.withAlpha(50),
                                    ),
                                  ),
                                  hintText: 'search',
                                  prefixIcon: Icon(
                                    FluentIcons.search_16_filled,
                                    color:
                                        Theme.of(context).colorScheme.onSurface,
                                  ),
                                  suffixIcon: _searchQuery.isNotEmpty
                                      ? Tooltip(
                                          message: 'Clear search',
                                          child: IconButton(
                                            icon: const Icon(Icons.clear),
                                            onPressed: () {
                                              setState(() {
                                                _searchQuery = '';
                                                _searchController.clear();
                                              });
                                            },
                                          ),
                                        )
                                      : null,
                                ),
                                onChanged: (value) {
                                  setState(() {
                                    _searchQuery = value.trim().toLowerCase();
                                  });
                                },
                              )),
                          const Spacer(),
                          Tooltip(
                            message: _selectedDate != null
                                ? 'Filter by date: ${DateFormat('dd-MM-yyyy').format(_selectedDate!)}'
                                : 'Filter by booking date',
                            child: IconButton(
                              icon: Icon(
                                size: 30,
                                FluentIcons.filter_20_filled,
                                color: _selectedDate != null
                                    ? Theme.of(context).colorScheme.primary
                                    : Theme.of(context).colorScheme.onSurface,
                              ),
                              onPressed: () async {
                                final picked = await showDatePicker(
                                  context: context,
                                  initialDate: _selectedDate ?? DateTime.now(),
                                  firstDate: DateTime(2020),
                                  lastDate: DateTime(2100),
                                );

                                if (picked != null) {
                                  setState(() {
                                    _selectedDate = picked;
                                  });
                                }
                              },
                            ),
                          ),
                          if (_selectedDate != null)
                            Tooltip(
                              message: 'Clear date filter',
                              child: IconButton(
                                icon: Icon(
                                  Icons.clear,
                                  size: 24,
                                  color: Theme.of(context).colorScheme.error,
                                ),
                                onPressed: _clearDateFilter,
                              ),
                            ),
                          const SizedBox(
                            width: 5,
                          ),
                        ],
                      ),
                      columns: [
                        DataColumn(
                          label: Text('BOOKING DATE',
                              style: _headerStyle(context)),
                        ),
                        DataColumn(
                            label: Text('BOOKING TIME',
                                style: _headerStyle(context))),
                        DataColumn(
                            label: Text('NO OF SLOTS',
                                style: _headerStyle(context))),
                        DataColumn(
                            label:
                                Text('TURF ID', style: _headerStyle(context))),
                        DataColumn(
                          label: Text(
                            'BOOKED BY',
                            style: _headerStyle(context),
                          ),
                        ),
                        DataColumn(
                            label:
                                Text('STATUS', style: _headerStyle(context))),
                        DataColumn(
                            label: Text('TOTAL AMOUNT',
                                style: _headerStyle(context))),
                        DataColumn(
                            label: Text('PENDING AMOUNT',
                                style: _headerStyle(context))),
                        DataColumn(
                            label:
                                Text('DELETE', style: _headerStyle(context))),
                        DataColumn(
                            label: Text('VIEW SLOTS',
                                style: _headerStyle(context))),
                      ],

                      // 🔁 Use filteredBookings here
                      source: BookingDataTableSource(context, filteredBookings),
                      rowsPerPage: 10,
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class BookingDataTableSource extends DataTableSource {
  final BuildContext context;
  final List<BookingHistory> book;

  BookingDataTableSource(this.context, this.book);

  String _formatDate(Timestamp? date) {
    if (date == null) return 'N/A';
    try {
      return date.toDate().toString().split(' ')[0];
    } catch (e) {
      return 'Invalid Date';
    }
  }

  String _formatTime(Timestamp? date) {
    if (date == null) return 'N/A';
    try {
      final timeString = date.toDate().toString().split(' ')[1];
      return timeString.length >= 5 ? timeString.substring(0, 5) : 'N/A';
    } catch (e) {
      return 'N/A';
    }
  }

  String _formatAmount(String amountStr) {
    if (amountStr.isEmpty) return '0.00';
    try {
      final double? amount = double.tryParse(amountStr);
      return amount?.toStringAsFixed(2) ?? '0.00';
    } catch (e) {
      return amountStr;
    }
  }

  String _formatTurfId(String? turfId) {
    if (turfId == null || turfId.isEmpty) return 'N/A';
    return turfId.length >= 10 ? turfId.substring(0, 10) : turfId;
  }

  @override
  DataRow getRow(int index) {
    // Add bounds checking
    if (index < 0 || index >= book.length) {
      return DataRow(
          cells: List.generate(10, (_) => const DataCell(Text('Error'))));
    }

    final BookingHistory currrentBook = book[index];
    final BookingService dataReference = BookingService();

    Future<void> deleteBooking() async {
      return dataReference.deleteBooking(currrentBook.id);
    }

    void showListDialog(BuildContext context, List<dynamic>? items) {
      if (items == null || items.isEmpty) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text("No Slots"),
            content: const Text("No booked slots available."),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Close"),
              ),
            ],
          ),
        );
        return;
      }

      showDialog(
        context: context,
        builder: (BuildContext context) {
          return AlertDialog(
            title: Text(
              "Selected Slots",
              style: CustomTextStyle.bodyLarge(context).copyWith(
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            content: SizedBox(
              width: 300,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 15),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "Start Time",
                          style: CustomTextStyle.labelLarge(context).copyWith(
                            fontSize: 16, // Reduced from 25
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                        Text(
                          "End Time",
                          style: CustomTextStyle.labelLarge(context).copyWith(
                            fontSize: 16, // Reduced from 25
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 200, // Fixed height to prevent overflow
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: items.length,
                      itemBuilder: (context, index) {
                        final slot = items[index];
                        return ListTile(
                          title: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                slot['start_time']?.toString() ?? 'N/A',
                                style: CustomTextStyle.labelLarge(context)
                                    .copyWith(
                                  color:
                                      Theme.of(context).colorScheme.onSurface,
                                ),
                              ),
                              Text(
                                slot['end_time']?.toString() ?? 'N/A',
                                style: CustomTextStyle.labelLarge(context)
                                    .copyWith(
                                  color:
                                      Theme.of(context).colorScheme.onSurface,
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
                child: const Text("Close"),
              ),
            ],
          );
        },
      );
    }

    return DataRow(cells: [
      // Use the safe helper methods
      DataCell(Text(
        _formatDate(currrentBook.date),
        style: CustomTextStyle.labelLarge(context).copyWith(
          color: Theme.of(context).colorScheme.onSurface,
        ),
      )),
      DataCell(Text(
        _formatTime(currrentBook.date),
        style: CustomTextStyle.labelLarge(context).copyWith(
          color: Theme.of(context).colorScheme.onSurface,
        ),
      )),
      DataCell(Text(
        currrentBook.noOfSlots ?? '0',
        style: CustomTextStyle.labelLarge(context).copyWith(
          color: Theme.of(context).colorScheme.onSurface,
        ),
      )),
      DataCell(Text(
        _formatTurfId(currrentBook.turfId),
        style: CustomTextStyle.labelLarge(context).copyWith(
          color: Theme.of(context).colorScheme.onSurface,
        ),
      )),
      DataCell(Text(
        currrentBook.userId ?? 'N/A',
        style: CustomTextStyle.labelLarge(context).copyWith(
          color: Theme.of(context).colorScheme.onSurface,
        ),
      )),
      DataCell(
        Chip(
          backgroundColor: (currrentBook.isAdvance ?? false)
              ? Colors.orange.withAlpha(50)
              : Colors.green.withAlpha(50),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: const BorderSide(color: Colors.transparent),
          ),
          label: Text(
            (currrentBook.isAdvance ?? false) ? "Pending" : "Fully paid",
            style: TextStyle(
              color: (currrentBook.isAdvance ?? false)
                  ? Colors.orange
                  : Colors.green,
            ),
          ),
        ),
      ),
      DataCell(Text(
        _formatAmount(currrentBook.totalAmount ?? '0'),
        style: CustomTextStyle.labelLarge(context).copyWith(
          color: Theme.of(context).colorScheme.onSurface,
        ),
      )),
      DataCell(Text(
        _formatAmount(currrentBook.pendingAmount ?? '0'),
        style: CustomTextStyle.labelLarge(context).copyWith(
          color: Theme.of(context).colorScheme.onSurface,
        ),
      )),
      DataCell(IconButton(
        onPressed: () => showAdaptiveDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(
              "Warning",
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            content: Text(
              'Are You Sure to Delete History!',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            actions: [
              OutlinedButton(
                onPressed: () => Get.back(),
                child: const Text("No"),
              ),
              TextButton(
                style: const ButtonStyle(
                  backgroundColor: WidgetStatePropertyAll(Colors.redAccent),
                  foregroundColor: WidgetStatePropertyAll(Colors.white),
                ),
                onPressed: () {
                  deleteBooking().whenComplete(() => Get.back());
                },
                child: const Text("Delete"),
              ),
            ],
          ),
        ),
        icon: const Icon(
          FluentIcons.delete_12_filled,
          size: 20,
          color: Colors.deepOrange,
        ),
      )),
      DataCell(IconButton(
        onPressed: () {
          showListDialog(context, currrentBook.bookedSlotList);
        },
        icon: const Icon(
          FluentIcons.eye_32_filled,
          size: 18,
        ),
      )),
    ]);
  }

  @override
  int get rowCount => book.length;

  @override
  int get selectedRowCount => 0;

  @override
  bool get isRowCountApproximate => false;
}
