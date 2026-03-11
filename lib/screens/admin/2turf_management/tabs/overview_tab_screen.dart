// ignore_for_file: must_be_immutable

import 'package:turf/components/image_view_component.dart';
import 'package:turf/screens/admin/templates/turf_template.dart';
import 'package:turf/screens/owner/marketing_subscription/marketing_subscription_screen.dart';
import 'package:turf/theme/gradiant_elevated_button.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class OverviewScreen extends StatefulWidget {
  TurfTemplate turfData;
  OverviewScreen({super.key, required this.turfData});

  @override
  State<OverviewScreen> createState() => _OverviewScreenState();
}

class _OverviewScreenState extends State<OverviewScreen> {
  late TurfTemplate currentTurf;

  @override
  void initState() {
    super.initState();
    currentTurf = widget.turfData;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverAppBar(
            automaticallyImplyLeading: false,
            expandedHeight: 420,
            flexibleSpace: LayoutBuilder(
              builder: (context, constraints) {
                final appBarHeight = constraints.biggest.height;
                const expandedHeight = 390.0;
                final toolbarHeight =
                    kToolbarHeight + MediaQuery.of(context).padding.top;

                // Calculate opacity based on scroll position (0 when fully expanded, 1 when collapsed)
                final opacity = (1 -
                        (appBarHeight - toolbarHeight) /
                            (expandedHeight - toolbarHeight))
                    .clamp(0.0, 1.0);

                return Stack(
                  children: [
                    FlexibleSpaceBar(
                      background: currentTurf.selectedImages.isNotEmpty
                          ? SizedBox.expand(
                              child: ImageListingComponent(
                                imageList:
                                    currentTurf.selectedImages as List<String>,
                                fit: BoxFit.cover,
                                isSelected: false,
                              ),
                            )
                          : Container(color: colorScheme.primaryContainer),
                      stretchModes: const [
                        StretchMode.zoomBackground,
                        StretchMode.blurBackground,
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.all(16.0),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // Turf Details Section
                _buildTurfDetailsSection(context),
                const SizedBox(height: 24),

                // Facilities Section
                _buildFacilitiesSection(context),
                const SizedBox(height: 24),

                // Availability Section
                _buildAvailabilitySection(context),
                const SizedBox(height: 24),

                // Description Section
                _buildDescriptionSection(context),
                const SizedBox(height: 24),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTurfDetailsSection(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      color: colorScheme.surface,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Turf Details',
                  style: textTheme.titleMedium?.copyWith(
                    color: colorScheme.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                GradientButton(
                  onPressed: () {
                    Get.to(MarketingSubscriptionScreen(
                        turfId: currentTurf.docId.id));
                  },
                  widget: const Text('Marketing Subscription'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildDetailItem(context, 'Code', currentTurf.turfCode),
            _buildDetailItem(context, 'Name', currentTurf.name),
            _buildDetailItem(context, 'Contact', currentTurf.contactNumber),
            _buildDetailItem(
                context, 'Price', "₹${currentTurf.pricePerHour}/hour"),
            _buildDetailItem(context, 'Location', currentTurf.location),
            _buildDetailItem(context, 'Type', currentTurf.turfType),
            _buildDetailItem(context, 'Size', currentTurf.turfSize),
          ],
        ),
      ),
    );
  }

  Widget _buildFacilitiesSection(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(context, 'Facilities'),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12.0,
          runSpacing: 12.0,
          children: currentTurf.facilities
              .map((facility) => Card(
                    elevation: 1,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    color: colorScheme.surfaceContainerHighest,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12.0, vertical: 8.0),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Image.asset(
                            "assets/views/${facility.toString()}.png",
                            width: 24,
                            height: 24,
                            color: colorScheme.primary,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            facility.toString(),
                            style: textTheme.bodyMedium
                                ?.copyWith(color: colorScheme.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                  ))
              .toList(),
        ),
      ],
    );
  }

  Widget _buildAvailabilitySection(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    // Define the correct day order
    final daysOrder = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday'
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _buildSectionHeader(context, 'Availability'),
            const Spacer(),
            IconButton(
              icon: Icon(Icons.edit, color: colorScheme.primary),
              onPressed: () async {
                final result =
                    await showDialog<Map<String, Map<String, String>>>(
                  context: context,
                  builder: (context) => EditAvailabilityDialog(
                    initialAvailability: currentTurf.availability,
                  ),
                );

                if (result != null) {
                  // Update in Firestore
                  await FirebaseFirestore.instance
                      .collection('Turfs')
                      .doc(currentTurf.docId.id)
                      .update({'turf_availability': result});

                  // Update local state
                  setState(() {
                    currentTurf = TurfTemplate(
                      docId: currentTurf.docId,
                      name: currentTurf.name,
                      city: currentTurf.city,
                      manager_ids: currentTurf.manager_ids,
                      owner_ids: currentTurf.owner_ids,
                      turfCode: currentTurf.turfCode,
                      location: currentTurf.location,
                      getDirection: currentTurf.getDirection,
                      contactNumber: currentTurf.contactNumber,
                      pricePerHour: currentTurf.pricePerHour,
                      facilities: currentTurf.facilities,
                      equipmentDetails: currentTurf.equipmentDetails,
                      turfType: currentTurf.turfType,
                      turfSize: currentTurf.turfSize,
                      turCategory: currentTurf.turCategory,
                      description: currentTurf.description,
                      availability: result,
                      availableSports: currentTurf.availableSports,
                      selectedImages: currentTurf.selectedImages,
                      selectedDays: currentTurf.selectedDays,
                      selectedHolidays: currentTurf.selectedHolidays,
                      favTurfList: currentTurf.favTurfList,
                      createdAt: currentTurf.createdAt,
                    );
                  });
                }
              },
            ),
          ],
        ),
        const SizedBox(height: 12),
        Card(
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          color: colorScheme.surface,
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: daysOrder
                  .where((day) => currentTurf.availability.containsKey(day))
                  .map((day) {
                final times = currentTurf.availability[day]!;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(day,
                          style: textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurface,
                          )),
                      Text(
                        '${times['start_time']} - ${times['end_time']}',
                        style: textTheme.bodyMedium?.copyWith(
                          color: colorScheme.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDescriptionSection(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(context, 'Description'),
        const SizedBox(height: 12),
        Card(
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          color: colorScheme.surface,
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text(
              currentTurf.description,
              style: textTheme.bodyLarge?.copyWith(
                color: colorScheme.onSurface.withOpacity(0.9),
                height: 1.5,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    final theme = Theme.of(context);
    return Text(
      title,
      style: theme.textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.bold,
        color: theme.colorScheme.primary,
      ),
    );
  }

  Widget _buildDetailItem(BuildContext context, String title, String value) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              title,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface.withOpacity(0.7),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurface,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class EditAvailabilityDialog extends StatefulWidget {
  final Map<String, Map<String, String>> initialAvailability;

  const EditAvailabilityDialog({super.key, required this.initialAvailability});

  @override
  State<EditAvailabilityDialog> createState() => _EditAvailabilityDialogState();
}

class _EditAvailabilityDialogState extends State<EditAvailabilityDialog> {
  late Map<String, Map<String, String>> availability;
  final days = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday'
  ];

  @override
  void initState() {
    super.initState();
    availability = Map.from(widget.initialAvailability);
    // Initialize any missing days with default values
    for (var day in days) {
      availability.putIfAbsent(
          day, () => {'start_time': '9:00 AM', 'end_time': '6:00 PM'});
    }
  }

  Future<void> _selectTime(
      BuildContext context, String day, bool isStartTime) async {
    final initialTime = _parseTime(isStartTime
        ? availability[day]!['start_time']!
        : availability[day]!['end_time']!);
    final picked = await showTimePicker(
      context: context,
      initialTime: initialTime,
    );

    if (picked != null) {
      setState(() {
        final period = picked.hour >= 12 ? 'PM' : 'AM';
        var hour = picked.hour;
        if (hour > 12) hour -= 12;
        if (hour == 0) hour = 12;

        final timeStr =
            '$hour:${picked.minute.toString().padLeft(2, '0')} $period';

        if (isStartTime) {
          availability[day]!['start_time'] = timeStr;
        } else {
          availability[day]!['end_time'] = timeStr;
        }
      });
    }
  }

  TimeOfDay _parseTime(String timeStr) {
    try {
      // Handle 12-hour format (e.g., "9:00 AM" or "12:30 PM")
      final timeFormat =
          RegExp(r'(\d{1,2}):(\d{2})\s*(AM|PM|am|pm|Am|Pm|aM|pM)');
      final match = timeFormat.firstMatch(timeStr);

      if (match != null) {
        var hour = int.parse(match.group(1)!);
        final minute = int.parse(match.group(2)!);
        final period = match.group(3)!.toUpperCase();

        // Convert to 24-hour format
        if (period == 'PM' && hour < 12) {
          hour += 12;
        } else if (period == 'AM' && hour == 12) {
          hour = 0;
        }
        return TimeOfDay(hour: hour, minute: minute);
      }

      // Handle 24-hour format (e.g., "13:30" or "09:15")
      final time24Format = RegExp(r'^(\d{1,2}):(\d{2})');
      final match24 = time24Format.firstMatch(timeStr);

      if (match24 != null) {
        return TimeOfDay(
          hour: int.parse(match24.group(1)!),
          minute: int.parse(match24.group(2)!),
        );
      }

      // Default to 9:00 AM if parsing fails
      return const TimeOfDay(hour: 9, minute: 0);
    } catch (e) {
      // Return a default time if any error occurs
      return const TimeOfDay(hour: 9, minute: 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;

    return AlertDialog(
      title: Text('Edit Availability',
          style: textTheme.titleLarge?.copyWith(
            color: theme.colorScheme.onSurface,
          )),
      content: SizedBox(
        width: double.maxFinite,
        child: ListView.builder(
          shrinkWrap: true,
          itemCount: days.length,
          itemBuilder: (context, index) {
            final day = days[index];
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 8.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(day,
                      style: textTheme.bodyLarge?.copyWith(
                        color: theme.colorScheme.onSurface,
                      )),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => _selectTime(context, day, true),
                          child: Text(
                            availability[day]!['start_time']!,
                            style:
                                TextStyle(color: theme.colorScheme.onSurface),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text('to',
                          style: TextStyle(color: theme.colorScheme.onSurface)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => _selectTime(context, day, false),
                          child: Text(
                            availability[day]!['end_time']!,
                            style:
                                TextStyle(color: theme.colorScheme.onSurface),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('Cancel',
              style: TextStyle(color: theme.colorScheme.onSurface)),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, availability),
          child:
              Text('Save', style: TextStyle(color: theme.colorScheme.primary)),
        ),
      ],
    );
  }
}
