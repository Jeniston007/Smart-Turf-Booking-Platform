import 'package:turf/firebase/firebase_service.dart';
import 'package:turf/screens/admin/2turf_management/add_turfs_screen.dart';
import 'package:turf/screens/admin/2turf_management/turf_screen.dart';
import 'package:turf/screens/admin/2turf_management/update_turfs_screen.dart';
import 'package:turf/screens/admin/templates/turf_template.dart';
import 'package:turf/screens/routes/admin_menu_list.dart';
import 'package:turf/theme/app_color.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';

class TurfListScreen extends StatefulWidget {
  const TurfListScreen({super.key});

  @override
  State<TurfListScreen> createState() => _TurfListScreenState();
}

class _TurfListScreenState extends State<TurfListScreen> {
  bool issubscribed = false;
  DateTime? selectedDate;

  Stream<List<TurfTemplate>> fetchTurfsStream() {
    return FirebaseFirestore.instance
        .collection('Turfs')
        .orderBy("name", descending: false)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => TurfTemplate.fromFirestore(doc))
            .toList());
  }

  // Updated method to filter by date
  Stream<List<TurfTemplate>> fetchTurfsByDateStream(DateTime date) {
    // Create start and end of the selected day
    DateTime startOfDay = DateTime(date.year, date.month, date.day);
    DateTime endOfDay = DateTime(date.year, date.month, date.day, 23, 59, 59);

    return FirebaseFirestore.instance
        .collection('Turfs')
        .where('created_at',
            isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
        .where('created_at', isLessThanOrEqualTo: Timestamp.fromDate(endOfDay))
        .orderBy('created_at', descending: false)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => TurfTemplate.fromFirestore(doc))
            .toList());
  }

  Stream<List<TurfTemplate>>
      fetchSubTurfsWithActiveSubscriptionStream() async* {
    final turfsCollection = FirebaseFirestore.instance.collection('Turfs');

    // Listen to changes in the Turfs collection
    await for (var snapshot in turfsCollection.snapshots()) {
      List<TurfTemplate> turfsWithActiveSubs = [];

      for (var doc in snapshot.docs) {
        final turfId = doc.id;

        // Check if any active subscription exists
        final subSnapshot = await turfsCollection
            .doc(turfId)
            .collection('Subscription')
            .where('is_subscription_active', isEqualTo: true)
            .limit(1)
            .get();

        if (subSnapshot.docs.isNotEmpty) {
          turfsWithActiveSubs.add(TurfTemplate.fromFirestore(doc));
        }
      }

      yield turfsWithActiveSubs;
    }
  }

  // Updated method to filter subscribed turfs by date
  Stream<List<TurfTemplate>> fetchSubTurfsByDateStream(DateTime date) async* {
    final turfsCollection = FirebaseFirestore.instance.collection('Turfs');
    DateTime startOfDay = DateTime(date.year, date.month, date.day);
    DateTime endOfDay = DateTime(date.year, date.month, date.day, 23, 59, 59);

    await for (var snapshot in turfsCollection
        .where('created_at',
            isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
        .where('created_at', isLessThanOrEqualTo: Timestamp.fromDate(endOfDay))
        .snapshots()) {
      List<TurfTemplate> turfsWithActiveSubs = [];

      for (var doc in snapshot.docs) {
        final turfId = doc.id;

        // Check if any active subscription exists
        final subSnapshot = await turfsCollection
            .doc(turfId)
            .collection('Subscription')
            .where('is_subscription_active', isEqualTo: true)
            .limit(1)
            .get();

        if (subSnapshot.docs.isNotEmpty) {
          turfsWithActiveSubs.add(TurfTemplate.fromFirestore(doc));
        }
      }

      yield turfsWithActiveSubs;
    }
  }

  void togglerTab(bool value) {
    issubscribed = value;
    setState(() {});
  }

  void clearDateFilter() {
    setState(() {
      selectedDate = null;
    });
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
        title: const Text('Turf List'),
        actions: const [],
      ),
      body: issubscribed
          ? StreamBuilder<List<TurfTemplate>>(
              stream: selectedDate != null
                  ? fetchSubTurfsByDateStream(selectedDate!)
                  : fetchSubTurfsWithActiveSubscriptionStream(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                }

                if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return _buildEmptyState(context, true);
                }

                String turfCount = snapshot.data!.length.toString();
                String headerText = selectedDate != null
                    ? "Subscribed Turfs (${selectedDate!.day}/${selectedDate!.month}/${selectedDate!.year}) - $turfCount"
                    : "Subscribed Turfs - $turfCount";

                return SingleChildScrollView(
                  child: PaginatedDataTable(
                    showEmptyRows: false,
                    header: Row(
                      children: [
                        Text(
                          headerText,
                          style: CustomTextStyle.titleMedium(context).copyWith(
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                        if (selectedDate != null) ...[
                          const SizedBox(width: 16),
                          IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: clearDateFilter,
                            tooltip: 'Clear date filter',
                          ),
                        ],
                      ],
                    ),
                    columns: _buildDataColumns(context),
                    source: TurfDataTableSource(context, snapshot.data!),
                    rowsPerPage: 10,
                  ),
                );
              },
            )
          : StreamBuilder<List<TurfTemplate>>(
              // Use date-filtered stream if date is selected
              stream: selectedDate != null
                  ? fetchTurfsByDateStream(selectedDate!)
                  : fetchTurfsStream(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                }

                if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return _buildEmptyState(context, false);
                }

                String turfCount = snapshot.data!.length.toString();
                String headerText = selectedDate != null
                    ? "All Turfs (${selectedDate!.day}/${selectedDate!.month}/${selectedDate!.year}) - $turfCount"
                    : "All Turfs - $turfCount";

                return SingleChildScrollView(
                  child: PaginatedDataTable(
                    headingRowColor: WidgetStateProperty.all(
                        Colors.deepPurple.withAlpha(480)),
                    headingRowHeight: 50,
                    showEmptyRows: false,
                    header: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Text(
                            headerText,
                            style:
                                CustomTextStyle.titleMedium(context).copyWith(
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                          ),
                        ),
                        _buildActionButtons(context),
                      ],
                    ),
                    columns: _buildDataColumns(context),
                    source: TurfDataTableSource(context, snapshot.data!),
                    rowsPerPage: 10,
                  ),
                );
              },
            ),
    );
  }

  // NEW: Build action buttons (filter + add turf) as a separate widget
  Widget _buildActionButtons(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Filter and Add Turf buttons container
        Container(
          decoration: BoxDecoration(
            color: AppColors.white.withAlpha(50),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: Colors.grey.withOpacity(0.3),
              width: 1,
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Filter Button
              IconButton(
                icon: Icon(
                  size: 22,
                  FluentIcons.filter_20_filled,
                  color: selectedDate != null
                      ? Theme.of(context).colorScheme.primary
                      : Theme.of(context).colorScheme.onSurface,
                ),
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: selectedDate ?? DateTime.now(),
                    firstDate: DateTime(2020),
                    lastDate: DateTime(2100),
                  );

                  if (picked != null) {
                    setState(() {
                      selectedDate = picked;
                    });
                  }
                },
              ),
              const SizedBox(width: 4),
              // Vertical divider
              Container(
                width: 1,
                height: 24,
                color: Colors.grey.withOpacity(0.3),
              ),
              const SizedBox(width: 4),
              // Add Turf Button
              IconButton(
                icon: Icon(
                  FluentIcons.add_20_filled,
                  size: 22,
                  color: Theme.of(context).colorScheme.primary,
                ),
                onPressed: () {
                  // Navigate to Add Turf Screen
                  Get.to(() => const AddTurfScreen());
                },
                tooltip: 'Add New Turf',
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        // Clear Date Filter Button (only when date is selected)
        if (selectedDate != null)
          IconButton(
            icon: Icon(
              Icons.clear,
              size: 24,
              color: Theme.of(context).colorScheme.error,
            ),
            onPressed: clearDateFilter,
            tooltip: 'Clear date filter',
          ),
        const SizedBox(width: 12),
        // Subscribed Button
        Container(
          height: 35,
          width: 100,
          decoration: BoxDecoration(
            color: AppColors.white.withAlpha(200),
            borderRadius: BorderRadius.circular(8),
          ),
          child: InkWell(
            onTap: () => togglerTab(true),
            child: Align(
              alignment: Alignment.center,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Icon(
                    FluentIcons.checkmark_circle_20_filled,
                    size: 18,
                    color: AppColors.tertiary3,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    "Subscribed",
                    style: CustomTextStyle.labelLarge(context).copyWith(
                      fontWeight: FontWeight.bold,
                      color: AppColors.gray,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  // NEW: Build empty state with action buttons
  Widget _buildEmptyState(BuildContext context, bool isSubscribed) {
    return Column(
      children: [
        // Action buttons at the top
        Container(
          padding: const EdgeInsets.all(16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              _buildActionButtons(context),
            ],
          ),
        ),
        // Empty state message
        Expanded(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.grass_outlined,
                  size: 80,
                  color:
                      Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
                ),
                const SizedBox(height: 20),
                Text(
                  isSubscribed
                      ? (selectedDate != null
                          ? 'No subscribed turfs found for ${selectedDate!.day}/${selectedDate!.month}/${selectedDate!.year}'
                          : 'No subscribed turfs found')
                      : (selectedDate != null
                          ? 'No turfs found for ${selectedDate!.day}/${selectedDate!.month}/${selectedDate!.year}'
                          : 'No turfs found'),
                  style: CustomTextStyle.bodyMedium(context).copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                if (selectedDate != null) ...[
                  ElevatedButton(
                    onPressed: clearDateFilter,
                    child: const Text('Clear Filter'),
                  ),
                  const SizedBox(height: 16),
                ],
                if (!isSubscribed) ...[
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: () {
                      Get.to(() => const AddTurfScreen());
                    },
                    icon: const Icon(FluentIcons.add_20_filled),
                    label: const Text('Add Your First Turf'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Theme.of(context).colorScheme.primary,
                      foregroundColor: Theme.of(context).colorScheme.onPrimary,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 12),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  List<DataColumn> _buildDataColumns(BuildContext context) {
    return [
      DataColumn(label: _styledLabel(context, 'Turf Code')),
      DataColumn(label: _styledLabel(context, 'Name')),
      DataColumn(label: _styledLabel(context, 'Owner Email')),
      DataColumn(label: _styledLabel(context, 'Price/Per.hour')),
      DataColumn(label: _styledLabel(context, 'Turf Type')),
      DataColumn(label: _styledLabel(context, 'Start-time')),
      DataColumn(label: _styledLabel(context, 'End-time')),
      DataColumn(label: _styledLabel(context, 'Edit')),
      DataColumn(label: _styledLabel(context, 'View')),
      DataColumn(label: _styledLabel(context, 'Delete')),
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

class TurfDataTableSource extends DataTableSource {
  final BuildContext context;
  final List<TurfTemplate> turfs;

  TurfDataTableSource(this.context, this.turfs);

  @override
  DataRow getRow(int index) {
    final turf = turfs[index];
    Future<void> deleteTurf() async {
      TurfDataReferance dataReferance = TurfDataReferance();
      return dataReferance.deleteTurf(turf.docId.id);
    }

    final firstDayAvailability = turf.availability.isNotEmpty
        ? turf.availability.values.first
        : {'start_time': '', 'end_time': ''};

    final lastDayAvailability = turf.availability.isNotEmpty
        ? turf.availability.values.last
        : {'start_time': '', 'end_time': ''};

    // Try to parse the price string to a double
    final double? price = double.tryParse(turf.pricePerHour);

    // Format the price to 2 decimal points if parsing is successful,
    // otherwise, use the original string (e.g., "N/A")
    final String formattedPrice =
        price != null ? price.toStringAsFixed(2) : turf.pricePerHour;

    return DataRow(cells: [
      DataCell(Text(turf.turfCode,
          style: CustomTextStyle.labelLarge(context)
              .copyWith(color: Theme.of(context).colorScheme.onSurface))),
      DataCell(Text(turf.name,
          style: CustomTextStyle.labelLarge(context)
              .copyWith(color: Theme.of(context).colorScheme.onSurface))),
      DataCell(Text(turf.owner_ids.isNotEmpty ? turf.owner_ids[0] : 'N/A',
          style: CustomTextStyle.labelLarge(context)
              .copyWith(color: Theme.of(context).colorScheme.onSurface))),

      // Use the formatted price
      DataCell(Text(formattedPrice,
          style: CustomTextStyle.labelLarge(context)
              .copyWith(color: Theme.of(context).colorScheme.onSurface))),

      DataCell(
        Chip(
          backgroundColor: turf.turfType.toLowerCase() == 'synthetic'
              ? AppColors.tertiary3.withAlpha(50)
              : turf.turfType.toLowerCase() == 'grass'
                  ? Colors.green.withAlpha(50)
                  : Colors.orange.withAlpha(50),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: const BorderSide(
              color: Colors.transparent,
            ),
          ),
          label: Text(
            turf.turfType,
            style: CustomTextStyle.labelLarge(context).copyWith(
              color: turf.turfType.toLowerCase() == 'synthetic'
                  ? AppColors.tertiary3
                  : turf.turfType.toLowerCase() == 'grass'
                      ? Colors.green
                      : Colors.orange,
            ),
          ),
        ),
      ),
      DataCell(Text("${firstDayAvailability['start_time']}",
          style: CustomTextStyle.labelLarge(context)
              .copyWith(color: Theme.of(context).colorScheme.onSurface))),
      DataCell(Text("${lastDayAvailability['end_time']}",
          style: CustomTextStyle.labelLarge(context)
              .copyWith(color: Theme.of(context).colorScheme.onSurface))),
      DataCell(IconButton(
        onPressed: () {
          Get.to(() => EditTurfScreen(turfId: turf.docId));
        },
        icon: const Icon(
          FluentIcons.edit_16_filled,
          size: 18,
        ),
      )),
      DataCell(IconButton(
        onPressed: () {
          Get.to(() => TurfViewScreen(turf: turf));
        },
        icon: const Icon(
          FluentIcons.eye_32_filled,
          size: 18,
        ),
      )),
      DataCell(IconButton(
        onPressed: () => showAdaptiveDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text("Warning"),
            content: const Text('Are You Sure to Delete Turf!'),
            actions: [
              OutlinedButton(
                  onPressed: () {
                    Get.back();
                  },
                  child: const Text("No")),
              TextButton(
                  style: const ButtonStyle(
                      backgroundColor: WidgetStatePropertyAll(Colors.redAccent),
                      foregroundColor: WidgetStatePropertyAll(Colors.white)),
                  onPressed: () {
                    deleteTurf().whenComplete(
                      () => Get.back(),
                    );
                  },
                  child: const Text("Delete"))
            ],
          ),
        ),
        icon: const Icon(
          FluentIcons.delete_12_filled,
          size: 20,
          color: Colors.deepOrange,
        ),
      )),
    ]);
  }

  @override
  int get rowCount => turfs.length;

  @override
  int get selectedRowCount => 0;

  @override
  bool get isRowCountApproximate => false;
}
