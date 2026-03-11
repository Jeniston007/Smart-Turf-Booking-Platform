import 'dart:async';
import 'package:turf/components/loading_progress_indicator.dart';
import 'package:turf/components/network_check/network_status_helper.dart';
import 'package:turf/components/network_check/network_widget.dart';
import 'package:turf/firebase/firebase_service.dart';
import 'package:turf/screens/owner/owner_screens.dart/unblock_slots.dart';
import 'package:turf/screens/user/booking/booking_service.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:turf/theme/gradiant_elevated_button.dart';
import 'package:turf/widgets/back_button.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class BlockSlotsScreen extends StatefulWidget {
  final DocumentSnapshot turfId;
  final String turfSize;
  const BlockSlotsScreen(
      {super.key, required this.turfId, required this.turfSize});

  @override
  State<BlockSlotsScreen> createState() => _BlockSlotsScreenState();
}

class _BlockSlotsScreenState extends State<BlockSlotsScreen> {
  int selectedIndex = 0;
  DateTime? selectedDate;
  String startTime = "";
  String endTime = "";

  var keyselectedDate = '';
  int selectedDateIndex = 0;
  late Map<String, int> start;
  late Map<String, int> end;
  bool ishold = false;
  String isholdBy = '';
  bool isbooked = false;
  List<String> sessionKeys = [];
  final historyReference =
      FirebaseFirestore.instance.collection('Bookings-History');
  UserDataReferance userDataReferance = UserDataReferance();
  BookingComponents bookingService = BookingComponents();
  String? documentId;
  List<String> pitchSize = [];
  bool isThat = false;
  List<dynamic> slots = [];
  List<Map<String, dynamic>> slotData = [];
  bool isSlotStreamLoading = false;
  Timer? _timer;
  String? userEmail;
  bool isLoading = false;
  double totalSelectedHours = 0.0;
  int? selectedSlotIndex;
  String? selectedSlotKey;

  // List of labels, icons and time ranges for the selectable containers
  final List<Map<String, dynamic>> sessions = [
    {
      'label': 'Twilight',
      'icon': Icons.brightness_3,
      'timeRange': '12AM - 6AM',
      'startHour': 0,
      'endHour': 6
    },
    {
      'label': 'Morning',
      'icon': Icons.wb_sunny,
      'timeRange': '6AM - 12PM',
      'startHour': 6,
      'endHour': 12
    },
    {
      'label': 'Noon',
      'icon': Icons.wb_cloudy,
      'timeRange': '12PM - 5PM',
      'startHour': 12,
      'endHour': 17
    },
    {
      'label': 'Evening',
      'icon': Icons.nightlight,
      'timeRange': '5PM - 12AM',
      'startHour': 17,
      'endHour': 24
    },
  ];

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
    });
    selectedDate = DateTime.now();
    documentId =
        '${selectedDate!.day.toString().padLeft(2, '0')}-${selectedDate!.month.toString().padLeft(2, '0')}-${selectedDate!.year}';
    updateDocumentIdInDatabase(documentId!);
    setTime();
    _timer = Timer.periodic(const Duration(minutes: 1), (timer) {
      _updateSelectedIndexBasedOnTime();
    });
    _updateSelectedIndexBasedOnTime();
    isLoading = false;
  }

  @override
  void dispose() {
    _timer?.cancel();
    _releaseHeldSlots();
    super.dispose();
  }

  void _updateSelectedIndexBasedOnTime() {
    final now = DateTime.now();
    final currentHour = now.hour;

    int newIndex = 0;
    if (currentHour >= 0 && currentHour < 6) {
      newIndex = 0;
    } else if (currentHour >= 6 && currentHour < 12) {
      newIndex = 1;
    } else if (currentHour >= 12 && currentHour < 17) {
      newIndex = 2;
    } else {
      newIndex = 3;
    }

    if (mounted && newIndex != selectedIndex) {
      setState(() {
        selectedIndex = newIndex;
      });
    }
  }

  void generateWeeklyTimeSlots(
      int startHour, int startMinute, int endHour, int endMinute) async {
    final firestore = FirebaseFirestore.instance;
    final List<String> datesToGenerate = [];

    // Check which documents already exist
    for (int i = 0; i < 7; i++) {
      final targetDate = DateTime.now().add(Duration(days: i));
      final formattedDate = DateFormat('dd-MM-yyyy').format(targetDate);

      final booking = firestore
          .collection('Turfs')
          .doc(widget.turfId.id)
          .collection('Slots')
          .doc(formattedDate);

      final doc = await booking.get();
      bool needsGeneration = false;
      if (!doc.exists) {
        needsGeneration = true;
      } else {
        final data = doc.data() ?? {};
        for (var session in ['Twilight', 'Morning', 'Noon', 'Evening']) {
          if (!data.containsKey(session) ||
              data[session] == null ||
              (data[session] is List && (data[session] as List).isEmpty)) {
            needsGeneration = true;
            break;
          }
        }
      }

      if (needsGeneration) {
        datesToGenerate.add(formattedDate);
      }
    }

    if (datesToGenerate.isEmpty) {
      debugPrint("All slot documents for the current week already exist.");
      return;
    }

    // Generate slots only for missing dates
    for (final date in datesToGenerate) {
      final Map<String, List<Map<String, dynamic>>> timeSlots = {
        'Twilight': [],
        'Morning': [],
        'Noon': [],
        'Evening': []
      };

      // Generate time slots
      for (int hour = startHour; hour <= endHour; hour++) {
        for (int minute = (hour == startHour ? startMinute : 0);
            minute < 60;
            minute += 30) {
          if (hour == endHour && minute >= endMinute) {
            break;
          }

          final start = TimeOfDay(hour: hour, minute: minute);
          int slotEndHour = hour;
          int slotEndMinute = minute + 30;

          if (slotEndMinute >= 60) {
            slotEndMinute -= 60;
            slotEndHour += 1;
          }

          if (slotEndHour > endHour ||
              (slotEndHour == endHour && slotEndMinute > endMinute)) {
            break;
          }

          final end = TimeOfDay(hour: slotEndHour, minute: slotEndMinute);
          final formattedStart = bookingService.formatTime(start);
          final formattedEnd = bookingService.formatTime(end);

          final slotData = {
            'selected_date': null,
            'isbooked': false,
            'isdeactivated': false,
            'ishold': false,
            'ishold_by': '',
            'start_time': formattedStart,
            'end_time': formattedEnd,
            'booked_by': '',
            'booking_mode': 'online',
            'is_pay': false,
          };

          // Categorize slots
          if (hour >= 0 && hour < 6) {
            timeSlots['Twilight']!.add(slotData);
          } else if (hour >= 6 && hour < 12) {
            timeSlots['Morning']!.add(slotData);
          } else if (hour >= 12 && hour < 17) {
            timeSlots['Noon']!.add(slotData);
          } else {
            timeSlots['Evening']!.add(slotData);
          }
        }
      }

      // Save categorized data to Firebase
      final booking = firestore
          .collection('Turfs')
          .doc(widget.turfId.id)
          .collection('Slots')
          .doc(date);

      await booking.set({
        'Twilight': timeSlots['Twilight'],
        'Morning': timeSlots['Morning'],
        'Noon': timeSlots['Noon'],
        'Evening': timeSlots['Evening'],
      });
    }
  }

  void setTime() {
    var start = widget.turfId['turf_availability']['start_time'];
    var end = widget.turfId['turf_availability']['end_time'];

    setState(() {
      startTime = start ?? '12:00 AM';
      endTime = end ?? '11:59 PM';
    });

    // Parse time and generate time slots
    start = bookingService.parseTime(startTime);
    end = bookingService.parseTime(endTime);

    if (start != null && end != null) {
      generateWeeklyTimeSlots(
        start['hour']!,
        start['minute']!,
        end['hour']!,
        end['minute']!,
      );
    }

    debugPrint('$startTime $endTime');
  }

  Future<void> fetchSlots() async {
    final slotRef = await getSlotDocs();
    final snapshot = await slotRef.get();
    if (snapshot.exists) {
      final data = snapshot.data() as Map<String, dynamic>;
      setState(() {
        slotData = data['slots'].cast<Map<String, dynamic>>();
      });
    }
  }

  void resetTotalHours() {
    setState(() {
      totalSelectedHours = 0.0;
      selectedSlotIndex = null;
      selectedSlotKey = null;
    });
  }

  Future<void> _handleSlotTap(Map<String, dynamic> slot) async {
    if (slot['isbooked'] == true) {
      showSnackbar('Slot is already booked', true);
      return;
    }

    if (slot['isdeactivated'] == true) {
      showSnackbar('Slot is already blocked/deactivated', true);
      return;
    }

    final slotRef = await getSlotDocs();
    final index = slots.indexWhere((s) =>
        s['start_time'] == slot['start_time'] &&
        s['end_time'] == slot['end_time']);

    if (index != -1) {
      // Calculate slot duration in hours (30 minutes = 0.5 hours)
      double slotDuration = 0.5; // Each slot is 30 minutes

      // Toggle ishold and update total hours
      bool wasHeld = slot['ishold'] ?? false;
      slots[index]['ishold'] = !wasHeld;
      slots[index]['ishold_by'] = slots[index]['ishold'] ? userEmail : '';

      // Update total hours
      setState(() {
        if (slots[index]['ishold']) {
          totalSelectedHours += slotDuration;
        } else {
          totalSelectedHours -= slotDuration;
        }
        // Ensure total hours doesn't go below 0
        totalSelectedHours = totalSelectedHours < 0 ? 0 : totalSelectedHours;
      });

      try {
        await slotRef.update({
          sessionKeys[selectedIndex]: slots,
        });
        debugPrint('Slot ${wasHeld ? 'released' : 'held'} successfully');
      } catch (e) {
        debugPrint('Error updating slot: $e');
        // Revert the UI change if Firebase update fails
        setState(() {
          slots[index]['ishold'] = wasHeld;
          slots[index]['ishold_by'] = wasHeld ? userEmail : '';
          if (wasHeld) {
            totalSelectedHours += slotDuration;
          } else {
            totalSelectedHours -= slotDuration;
          }
        });
        showSnackbar('Failed to update slot', true);
      }

      setState(() {});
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
              onPressed: () async {
                final result = await Connectivity().checkConnectivity();
                if (result != ConnectivityResult.none) {
                  setState(() {
                    isLoading = true;
                    getUserEmail().then((email) {
                      userEmail = email;
                    });
                    selectedDate = DateTime.now();
                    documentId =
                        '${selectedDate!.day.toString().padLeft(2, '0')}-${selectedDate!.month.toString().padLeft(2, '0')}-${selectedDate!.year}';
                    updateDocumentIdInDatabase(documentId!);
                    setTime();
                    _timer =
                        Timer.periodic(const Duration(minutes: 1), (timer) {
                      _updateSelectedIndexBasedOnTime();
                    });
                    _updateSelectedIndexBasedOnTime();
                    isLoading = false;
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
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(left: 8, right: 8, bottom: 8),
        child: Row(
          children: [
            FutureBuilder<Stream>(
              future: selectedSlotStream(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const LoadingProgressIndicator();
                }

                return StreamBuilder(
                  stream: snapshot.data,
                  builder: (context, streamSnapshot) {
                    if (streamSnapshot.hasError) {
                      return Center(
                          child: Text("Error: ${streamSnapshot.error}"));
                    }

                    if (!streamSnapshot.hasData) {
                      return Center(
                        child: Text(
                          'No data available',
                          style: CustomTextStyle.labelLarge(context).copyWith(
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                      );
                    }

                    return SizedBox(
                      width: MediaQuery.of(context).size.width * 0.95,
                      child: GradientButton(
                        // In the GradientButton onPressed in _buildPageScreenUI:
                        onPressed: () async {
                          try {
                            List<int> selectedIndices = [];
                            List<Map<String, dynamic>> selectedSlots = [];

                            // Debug: Print all slots to see their current state
                            debugPrint('Total slots: ${slots.length}');
                            for (int i = 0; i < slots.length; i++) {
                              debugPrint(
                                  'Slot $i: ${slots[i]['start_time']} - ${slots[i]['end_time']} '
                                  'ishold: ${slots[i]['ishold']} '
                                  'ishold_by: ${slots[i]['ishold_by']} '
                                  'isbooked: ${slots[i]['isbooked']}');

                              if (slots[i]['ishold'] == true &&
                                  slots[i]['ishold_by'] == userEmail) {
                                selectedIndices.add(i);
                                selectedSlots.add(slots[i]);
                              }
                            }

                            debugPrint(
                                'Found ${selectedSlots.length} selected slots');

                            if (selectedSlots.isNotEmpty &&
                                selectedDate != null) {
                              await _blockSelectedSlots(selectedSlots);
                            } else if (selectedDate == null) {
                              showSnackbar('Please select a date first', true);
                            } else if (selectedSlots.isEmpty) {
                              showSnackbar(
                                  'Please select at least one time slot to block',
                                  true);
                            }
                          } catch (e) {
                            debugPrint("Error in block button: $e");
                            showSnackbar(
                                'Error blocking slots: ${e.toString()}', true);
                          }
                        },
                        widget: const Text('Block Slots'),
                      ),
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
      body: isLoading
          ? const LoadingProgressIndicator()
          : StreamBuilder(
              stream: Stream.periodic(const Duration(minutes: 1)),
              builder: (context, snapshot) {
                return SingleChildScrollView(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.start,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 40),
                      Padding(
                        padding: const EdgeInsets.only(left: 10),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            // Left side: Back button + Text
                            Row(
                              spacing: 8,
                              children: [
                                BackButtonWidget(
                                  color:
                                      Theme.of(context).colorScheme.onSurface,
                                ),
                                Text(
                                  'Block Slots',
                                  style: CustomTextStyle.titleMedium(context)
                                      .copyWith(
                                    color:
                                        Theme.of(context).colorScheme.onSurface,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            // Right side: Unblock button with container
                            Container(
                              margin: const EdgeInsets.only(
                                  right: 8), // ADD THIS MARGIN
                              decoration: BoxDecoration(
                                color: Theme.of(context).colorScheme.primary,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            UnblockSlotsScreen(
                                          turfId: widget.turfId,
                                          turfSize: widget.turfSize,
                                        ),
                                      ),
                                    );
                                  },
                                  borderRadius: BorderRadius.circular(8),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 6),
                                    child: Row(
                                      children: [
                                        Text(
                                          'Unblock',
                                          style: CustomTextStyle.bodyMedium(
                                                  context)
                                              .copyWith(
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onPrimary,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        Icon(
                                          Icons.lock_open_sharp,
                                          size: 18,
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onPrimary,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      Padding(
                        padding: const EdgeInsets.only(
                            left: 18, top: 16, bottom: 16),
                        child: Text(
                          'Pitch Size',
                          style: CustomTextStyle.bodyMedium(context).copyWith(
                            color: Theme.of(context).colorScheme.onSurface,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(left: 10),
                        child: SizedBox(
                          height: 29,
                          child: venueInfoBadge(widget.turfSize),
                        ),
                      ),
                      const SizedBox(height: 32),
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Row(
                            spacing: 12,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SizedBox(
                                width: MediaQuery.sizeOf(context).width * .14,
                                child: GradientButton(
                                  onPressed: () async {
                                    if (userEmail != null) {
                                      await _releaseHeldSlots();
                                    }

                                    if (selectedDate != null &&
                                        selectedDate!.isAfter(DateTime.now()
                                            .subtract(
                                                const Duration(days: 0)))) {
                                      setState(() {
                                        isSlotStreamLoading = true;
                                        selectedDate = selectedDate!
                                            .subtract(const Duration(days: 1));
                                        documentId =
                                            '${selectedDate!.day.toString().padLeft(2, '0')}-${selectedDate!.month.toString().padLeft(2, '0')}-${selectedDate!.year}';
                                        updateDocumentIdInDatabase(documentId!);
                                        resetTotalHours();
                                        isSlotStreamLoading = false;
                                      });
                                    } else {
                                      showSnackbar(
                                        'Invalid DateYou cannot select a date earlier than today.',
                                        true,
                                      );
                                    }
                                  },
                                  widget: const Center(
                                      child: Icon(Icons.arrow_back_rounded)),
                                ),
                              ),
                              Expanded(
                                child: GradientButton(
                                  onPressed: () async {
                                    DateTime? date = await showDatePicker(
                                      context: context,
                                      initialDate: selectedDate!,
                                      firstDate: DateTime.now(),
                                      lastDate: DateTime.now()
                                          .add(const Duration(days: 6)),
                                      helpText: 'Select a date',
                                    );

                                    if (date != null) {
                                      if (userEmail != null) {
                                        await _releaseHeldSlots();
                                      }

                                      setState(() {
                                        isSlotStreamLoading = true;
                                        selectedDate = date;
                                        documentId =
                                            '${selectedDate!.day.toString().padLeft(2, '0')}-${selectedDate!.month.toString().padLeft(2, '0')}-${selectedDate!.year}';
                                        resetTotalHours();
                                      });
                                      updateDocumentIdInDatabase(documentId!);
                                      isSlotStreamLoading = false;
                                    }
                                  },
                                  widget: Text(
                                    selectedDate != null
                                        ? '${selectedDate!.day.toString().padLeft(2, '0')}-${selectedDate!.month.toString().padLeft(2, '0')}-${selectedDate!.year}'
                                        : 'Select a date',
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: MediaQuery.sizeOf(context).width * .14,
                                child: GradientButton(
                                  onPressed: () async {
                                    if (userEmail != null) {
                                      await _releaseHeldSlots();
                                    }

                                    if (selectedDate != null &&
                                        selectedDate!.isBefore(DateTime.now()
                                            .add(const Duration(days: 1)))) {
                                      setState(() {
                                        isSlotStreamLoading = true;
                                        selectedDate = selectedDate!
                                            .add(const Duration(days: 1));
                                        documentId =
                                            '${selectedDate!.day.toString().padLeft(2, '0')}-${selectedDate!.month.toString().padLeft(2, '0')}-${selectedDate!.year}';
                                        updateDocumentIdInDatabase(documentId!);
                                        resetTotalHours();
                                        isSlotStreamLoading = false;
                                      });
                                    } else {
                                      showSnackbar(
                                        'Invalid Date You cannot select a date beyond three days from today.',
                                        true,
                                      );
                                    }
                                  },
                                  widget: const Center(
                                      child: Icon(Icons.arrow_forward_rounded)),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 30),
                      StreamBuilder<DocumentSnapshot>(
                        stream: getSlotStream(),
                        builder: (context, snapshot) {
                          if (snapshot.hasError) {
                            return Center(
                                child: Text("Error: ${snapshot.error}"));
                          }

                          if (isSlotStreamLoading) {
                            return const Center(
                                child: LoadingProgressIndicator());
                          }

                          if (!snapshot.hasData || !snapshot.data!.exists) {
                            return Center(
                              child: Column(
                                spacing: 10,
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(20),
                                    child: Image.network(
                                      'https://i.pinimg.com/736x/d7/4b/e7/d74be78e5a0f5ef52074810a1ed45a2f.jpg',
                                      height: 120,
                                      width: 200,
                                      fit: BoxFit.cover,
                                      cacheHeight: 170,
                                    ),
                                  ),
                                  Text(
                                    'Select a date!',
                                    style: CustomTextStyle.bodySmall(context)
                                        .copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }

                          final data =
                              snapshot.data!.data() as Map<String, dynamic>;
                          sessionKeys = [
                            'Twilight',
                            'Morning',
                            'Noon',
                            'Evening'
                          ];

                          List<String> keys = data.keys.toList()
                            ..sort((a, b) => sessionKeys
                                .indexOf(a)
                                .compareTo(sessionKeys.indexOf(b)));

                          keys = keys
                              .where((key) => sessionKeys.contains(key))
                              .toList();

                          if (keys.isEmpty) {
                            return Column(
                              spacing: 8,
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Center(
                                  child: Icon(
                                      FluentIcons.error_circle_20_filled,
                                      size: 80,
                                      color:
                                          Theme.of(context).colorScheme.error),
                                ),
                                Text(
                                  'No sessions available',
                                  style: CustomTextStyle.bodyMedium(context)
                                      .copyWith(
                                    color:
                                        Theme.of(context).colorScheme.onSurface,
                                  ),
                                ),
                              ],
                            );
                          }

                          if (data.containsKey(keys[selectedIndex]) &&
                              data[keys[selectedIndex]] is List) {
                            slots = data[keys[selectedIndex]] as List<dynamic>;
                          }

                          return Column(
                            children: [
                              // Session selector tabs
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 8),
                                child: Column(
                                  children: [
                                    // Timeline bar
                                    Container(
                                      height: 4,
                                      decoration: BoxDecoration(
                                        color: Colors.grey.withOpacity(0.3),
                                        borderRadius: BorderRadius.circular(2),
                                      ),
                                      child: LayoutBuilder(
                                        builder: (context, constraints) {
                                          return Stack(
                                            children: [
                                              // Background timeline
                                              Container(
                                                width: constraints.maxWidth,
                                                height: 4,
                                                decoration: BoxDecoration(
                                                  color: Colors.grey
                                                      .withOpacity(0.3),
                                                  borderRadius:
                                                      BorderRadius.circular(2),
                                                ),
                                              ),
                                              // Active indicator
                                              AnimatedPositioned(
                                                duration: const Duration(
                                                    milliseconds: 300),
                                                left:
                                                    (constraints.maxWidth / 4) *
                                                        selectedIndex,
                                                width: constraints.maxWidth / 4,
                                                child: Container(
                                                  height: 4,
                                                  decoration: BoxDecoration(
                                                    gradient: LinearGradient(
                                                      colors: [
                                                        Theme.of(context)
                                                            .colorScheme
                                                            .primary,
                                                        Theme.of(context)
                                                            .colorScheme
                                                            .secondary,
                                                      ],
                                                    ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            2),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          );
                                        },
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    // Session tabs
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children:
                                          List.generate(keys.length, (index) {
                                        final isSelected =
                                            selectedIndex == index;
                                        final session = sessions.firstWhere(
                                          (s) => s['label'] == keys[index],
                                          orElse: () => {'icon': Icons.error},
                                        );

                                        return GestureDetector(
                                          onTap: () async {
                                            if (userEmail != null) {
                                              await _releaseHeldSlots();
                                            }
                                            setState(() {
                                              selectedIndex = index;
                                            });
                                          },
                                          child: Column(
                                            children: [
                                              Container(
                                                padding:
                                                    const EdgeInsets.all(8),
                                                decoration: BoxDecoration(
                                                  color: isSelected
                                                      ? Theme.of(context)
                                                          .colorScheme
                                                          .primary
                                                          .withOpacity(0.2)
                                                      : Colors.transparent,
                                                  shape: BoxShape.circle,
                                                ),
                                                child: Icon(
                                                  session['icon'],
                                                  color: isSelected
                                                      ? Theme.of(context)
                                                          .colorScheme
                                                          .primary
                                                      : Colors.grey.shade600,
                                                  size: 20,
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                keys[index],
                                                style: TextStyle(
                                                  color: isSelected
                                                      ? Theme.of(context)
                                                          .colorScheme
                                                          .primary
                                                      : Colors.grey.shade600,
                                                  fontWeight: isSelected
                                                      ? FontWeight.bold
                                                      : FontWeight.normal,
                                                  fontSize: 12,
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                session['timeRange'],
                                                style: TextStyle(
                                                  color: isSelected
                                                      ? Theme.of(context)
                                                          .colorScheme
                                                          .primary
                                                      : Colors.grey.shade600,
                                                  fontSize: 10,
                                                ),
                                              ),
                                            ],
                                          ),
                                        );
                                      }),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),

                              Padding(
                                padding: const EdgeInsets.all(16.0),
                                child: sessionTimelineTile(),
                              ),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                );
              },
            ),
    );
  }

  Widget sessionTimelineTile() {
    final session = sessions[selectedIndex];
    List<dynamic> sessionSlots = slots;

    if (selectedSlotKey != null && sessionSlots.isNotEmpty) {
      final idx = sessionSlots.indexWhere(
          (s) => '${s['start_time']}-${s['end_time']}' == selectedSlotKey);
      if (idx != -1) {
        selectedSlotIndex = idx;
      } else {
        selectedSlotIndex = null;
        selectedSlotKey = null;
      }
    }

    if (sessionSlots.isEmpty) {
      return Container(
        margin: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        child: Text(
          'No slots available for this session.',
          style: CustomTextStyle.bodyMedium(context),
        ),
      );
    }

    Widget buildTimeLabels(List<dynamic> slots) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          children: slots.asMap().entries.map((entry) {
            final index = entry.key;
            final slot = entry.value;

            // Extract time components
            final startTime = slot['start_time'];
            final timeParts = startTime.split(':');
            final hour = int.parse(timeParts[0]);
            final minute = int.parse(timeParts[1].split(' ')[0]);

            // Format the time display
            String displayTime;
            if (minute == 0) {
              // Show full hour (e.g., "8", "9")
              displayTime = '$hour';
            } else {
              // Show hour with minutes (e.g., "8:30", "9:30")
              displayTime = '$hour:${minute.toString().padLeft(2, '0')}';
            }

            return Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: EdgeInsets.only(
                    left: index == 0
                        ? 8.0
                        : 0.0, // Add some padding for the first label
                  ),
                  child: Text(
                    displayTime,
                    style: CustomTextStyle.bodySmall(context).copyWith(
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withOpacity(0.7),
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      );
    }

    Widget buildTimelineContainer(List<dynamic> slots, int startIndex,
        {bool showNowIndicator = false}) {
      DateTime _parseTime(String timeStr) {
        final now = DateTime.now();
        final parts = timeStr.split(':');
        final hour = int.parse(parts[0]);
        final minute = int.parse(parts[1].split(' ')[0]);
        final isPM = timeStr.contains('PM');
        var h = hour;
        if (isPM && hour != 12) h += 12;
        if (!isPM && hour == 12) h = 0;
        return DateTime(now.year, now.month, now.day, h, minute);
      }

      bool _isSlotPast(Map<String, dynamic> slot) {
        if (selectedDate != null &&
            selectedDate!.year == DateTime.now().year &&
            selectedDate!.month == DateTime.now().month &&
            selectedDate!.day == DateTime.now().day) {
          final now = DateTime.now();
          final slotEnd = _parseTime(slot['end_time']);
          return now.isAfter(slotEnd);
        }
        return false;
      }

      int? currentSlotIndex;
      int? nextSlotIndex;
      if (selectedDate != null &&
          selectedDate!.year == DateTime.now().year &&
          selectedDate!.month == DateTime.now().month &&
          selectedDate!.day == DateTime.now().day) {
        final now = DateTime.now();
        for (int i = 0; i < slots.length; i++) {
          final slotStart = _parseTime(slots[i]['start_time']);
          final slotEnd = _parseTime(slots[i]['end_time']);

          if (!now.isBefore(slotStart) && now.isBefore(slotEnd)) {
            currentSlotIndex = i + startIndex;
            break;
          } else if (slotStart.isAfter(now) && nextSlotIndex == null) {
            nextSlotIndex = i + startIndex;
          }
        }
      }

      return Stack(
        children: [
          Column(
            children: [
              buildTimeLabels(slots),
              Container(
                height: 30,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color:
                        Theme.of(context).colorScheme.outline.withOpacity(0.2),
                  ),
                ),
                child: Row(
                  children: slots.asMap().entries.map((entry) {
                    final index = entry.key + startIndex;
                    final slot = entry.value;
                    bool isHeld = slot['ishold'] ?? false;
                    bool isBooked = slot['isbooked'] ?? false;
                    String slotHolder = slot['ishold_by'] ?? '';
                    bool isCurrentUserSlot = slotHolder == userEmail;
                    bool isSelected = selectedSlotIndex == index;
                    bool isPast = _isSlotPast(slot);

                    Color backgroundColor;
                    if (isPast) {
                      backgroundColor = Colors.grey.withOpacity(0.3);
                    } else if (slot['isdeactivated'] == true) {
                      // ADD THIS CONDITION FOR BLOCKED SLOTS
                      backgroundColor = Colors.red
                          .withOpacity(0.6); // Red color for blocked slots
                    } else if (isSelected) {
                      backgroundColor = Theme.of(context).colorScheme.primary;
                    } else if (isCurrentUserSlot && isHeld && !isBooked) {
                      backgroundColor = Theme.of(context)
                          .colorScheme
                          .primary
                          .withOpacity(0.5);
                    } else if (isHeld && !isCurrentUserSlot && !isBooked) {
                      backgroundColor =
                          Theme.of(context).colorScheme.secondaryContainer;
                    } else if (isBooked) {
                      backgroundColor = Colors.grey.withOpacity(0.3);
                    } else {
                      backgroundColor =
                          Theme.of(context).colorScheme.surfaceContainerHighest;
                    }

                    return Expanded(
                      child: GestureDetector(
                        onTap: () {
                          if (isPast && isBooked == false) {
                            showSnackbar('It\'s a past slot', true);
                          }
                          // ADD THIS CHECK FOR BLOCKED SLOTS
                          if (slot['isdeactivated'] == true) {
                            showSnackbar('Slot is already blocked', true);
                            return;
                          }
                          if (!isPast) {
                            setState(() {
                              selectedSlotIndex = index;
                              selectedSlotKey =
                                  '${slot['start_time']}-${slot['end_time']}';
                              _handleSlotTap(slot);
                            });
                          }
                        },
                        child: Container(
                          decoration: BoxDecoration(
                            color: backgroundColor,
                            borderRadius: BorderRadius.only(
                              topLeft: index == startIndex
                                  ? const Radius.circular(12)
                                  : Radius.zero,
                              bottomLeft: index == startIndex
                                  ? const Radius.circular(12)
                                  : Radius.zero,
                              topRight: index == slots.length - 1 + startIndex
                                  ? const Radius.circular(12)
                                  : Radius.zero,
                              bottomRight:
                                  index == slots.length - 1 + startIndex
                                      ? const Radius.circular(12)
                                      : Radius.zero,
                            ),
                            border: Border(
                              right: BorderSide(
                                color: Theme.of(context)
                                    .colorScheme
                                    .outline
                                    .withOpacity(0.8),
                              ),
                            ),
                          ),
                          child: Center(
                            child: (index == currentSlotIndex)
                                ? Text(
                                    'Now',
                                    style: CustomTextStyle.labelSmall(context)
                                        .copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onPrimaryContainer,
                                    ),
                                  )
                                : null,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
          if (_isCurrentTimeInSession(session))
            Positioned(
              left: _calculateCurrentTimePosition(session, slots),
              child: Column(
                children: [
                  Container(
                    width: 2,
                    height: 24,
                    color: Theme.of(context).colorScheme.error,
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.error,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      'Now',
                      style: CustomTextStyle.labelSmall(context).copyWith(
                        color: Theme.of(context).colorScheme.onError,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      );
    }

    Widget buildTimeline() {
      int halfLength = (sessionSlots.length / 2).ceil();
      List<dynamic> firstHalf = sessionSlots.sublist(0, halfLength);
      List<dynamic> secondHalf = sessionSlots.sublist(halfLength);

      if (_isCurrentTimeInSession(session)) {
        final now = TimeOfDay.now();
        final nowInMinutes = now.hour * 60 + now.minute;

        final firstSlotFirstHalf = firstHalf.first;
        final firstSlotTimeFirstHalf = TimeOfDay(
          hour: int.parse(firstSlotFirstHalf['start_time'].split(':')[0]),
          minute: int.parse(firstSlotFirstHalf['start_time'].split(':')[1]),
        );
        final lastSlotFirstHalf = firstHalf.last;
        final lastSlotTimeFirstHalf = TimeOfDay(
          hour: int.parse(lastSlotFirstHalf['end_time'].split(':')[0]),
          minute: int.parse(lastSlotFirstHalf['end_time'].split(':')[1]),
        );

        final firstHalfStart =
            firstSlotTimeFirstHalf.hour * 60 + firstSlotTimeFirstHalf.minute;
        final firstHalfEnd =
            lastSlotTimeFirstHalf.hour * 60 + lastSlotTimeFirstHalf.minute;

        if (nowInMinutes >= firstHalfStart && nowInMinutes <= firstHalfEnd) {
        } else {
          final firstSlotSecondHalf = secondHalf.first;
          final firstSlotTimeSecondHalf = TimeOfDay(
            hour: int.parse(firstSlotSecondHalf['start_time'].split(':')[0]),
            minute: int.parse(firstSlotSecondHalf['start_time'].split(':')[1]),
          );
          final lastSlotSecondHalf = secondHalf.last;
          final lastSlotTimeSecondHalf = TimeOfDay(
            hour: int.parse(lastSlotSecondHalf['end_time'].split(':')[0]),
            minute: int.parse(lastSlotSecondHalf['end_time'].split(':')[1]),
          );

          final secondHalfStart = firstSlotTimeSecondHalf.hour * 60 +
              firstSlotTimeSecondHalf.minute;
          final secondHalfEnd =
              lastSlotTimeSecondHalf.hour * 60 + lastSlotTimeSecondHalf.minute;

          if (nowInMinutes >= secondHalfStart &&
              nowInMinutes <= secondHalfEnd) {}
        }
      }

      return Column(
        children: [
          buildTimelineContainer(firstHalf, 0),
          const SizedBox(height: 16),
          buildTimelineContainer(secondHalf, halfLength),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Theme.of(context).colorScheme.outline.withOpacity(0.3),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Total Selected Time:',
                  style: CustomTextStyle.bodyMedium(context).copyWith(
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color:
                        Theme.of(context).colorScheme.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: Theme.of(context)
                          .colorScheme
                          .primary
                          .withOpacity(0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.access_time,
                        size: 16,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${totalSelectedHours.toStringAsFixed(1)} hours',
                        style: CustomTextStyle.bodyMedium(context).copyWith(
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (selectedSlotIndex != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'Selected: ${sessionSlots[selectedSlotIndex!]['start_time']} - '
                '${sessionSlots[selectedSlotIndex!]['end_time']}',
                style: CustomTextStyle.bodySmall(context).copyWith(
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
            ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        buildTimeline(),
      ],
    );
  }

  bool _isCurrentTimeInSession(dynamic session) {
    final now = DateTime.now();
    final currentTime = TimeOfDay.fromDateTime(now);

    try {
      final startParts = session['start_time'].split(':');
      final endParts = session['end_time'].split(':');

      final startTime = TimeOfDay(
        hour: int.parse(startParts[0]),
        minute: int.parse(startParts[1]),
      );
      final endTime = TimeOfDay(
        hour: int.parse(endParts[0]),
        minute: int.parse(endParts[1]),
      );

      final nowInMinutes = currentTime.hour * 60 + currentTime.minute;
      final startInMinutes = startTime.hour * 60 + startTime.minute;
      final endInMinutes = endTime.hour * 60 + endTime.minute;

      return nowInMinutes >= startInMinutes && nowInMinutes <= endInMinutes;
    } catch (e) {
      debugPrint('Error checking current time in session: $e');
      return false;
    }
  }

  double _calculateCurrentTimePosition(dynamic session, List<dynamic> slots) {
    if (!_isCurrentTimeInSession(session)) return 0.0;

    final now = DateTime.now();
    final currentTime = TimeOfDay.fromDateTime(now);

    try {
      final firstSlot = slots.first;
      final lastSlot = slots.last;

      final firstSlotTime = TimeOfDay(
        hour: int.parse(firstSlot['start_time'].split(':')[0]),
        minute: int.parse(firstSlot['start_time'].split(':')[1]),
      );
      final lastSlotTime = TimeOfDay(
        hour: int.parse(lastSlot['end_time'].split(':')[0]),
        minute: int.parse(lastSlot['end_time'].split(':')[1]),
      );

      final totalDuration = (lastSlotTime.hour * 60 + lastSlotTime.minute) -
          (firstSlotTime.hour * 60 + firstSlotTime.minute);

      final elapsedTime = (currentTime.hour * 60 + currentTime.minute) -
          (firstSlotTime.hour * 60 + firstSlotTime.minute);

      final percentage = elapsedTime / totalDuration;

      final screenWidth = MediaQuery.of(context).size.width;
      final containerWidth = screenWidth - 32;

      return percentage * containerWidth;
    } catch (e) {
      debugPrint('Error calculating current time position: $e');
      return 0.0;
    }
  }

  Stream<DocumentSnapshot> getSlotStream() {
    return FirebaseFirestore.instance
        .collection('Turfs')
        .doc(widget.turfId.id)
        .collection('Slots')
        .doc(documentId)
        .snapshots();
  }

  Future<dynamic> getSlotDocs() async {
    return FirebaseFirestore.instance
        .collection('Turfs')
        .doc(widget.turfId.id)
        .collection('Slots')
        .doc(documentId);
  }

  Future<Stream<List<Map<String, dynamic>>>> selectedSlotStream() async {
    return FirebaseFirestore.instance
        .collection('Turfs')
        .doc(widget.turfId.id)
        .collection('Slots')
        .doc(documentId)
        .snapshots()
        .map((docSnapshot) {
      if (!docSnapshot.exists) return [];

      final data = docSnapshot.data() as Map<String, dynamic>;
      List<Map<String, dynamic>> selectedSlots = [];

      for (var key in data.keys) {
        if (data[key] is List) {
          final List<dynamic> slots = data[key];
          selectedSlots.addAll(slots.where((slot) {
            return slot['ishold'] == true && slot['ishold_by'] == userEmail;
          }).cast<Map<String, dynamic>>());
        }
      }
      return selectedSlots;
    });
  }

  // Clear selected slots when leaving the screen
  Future<void> _releaseHeldSlots() async {
    final slotRef = await getSlotDocs();

    final snapshot = await slotRef.get();
    if (!snapshot.exists) return;

    final data = snapshot.data() as Map<String, dynamic>;

    for (var key in data.keys) {
      if (data[key] is List) {
        List<dynamic> slots = List.from(data[key]);
        for (var slot in slots) {
          if (slot['ishold'] == true &&
              slot['ishold_by'] == userEmail &&
              slot['isbooked'] == false) {
            slot['ishold'] = false;
            slot['ishold_by'] = '';
            slot['selected_date'] = '';
          }
        }
        await slotRef.update({key: slots});
      }
    }
  }

  // Block selected slots in BlockedSlots collection
  // Block selected slots in BlockedSlots collection
  // Block selected slots in BlockedSlots collection
  // Block selected slots in BlockedSlots collection
  Future<void> _blockSelectedSlots(
      List<Map<String, dynamic>> selectedSlots) async {
    final firestore = FirebaseFirestore.instance;

    try {
      debugPrint('Starting to block ${selectedSlots.length} slots');
      debugPrint('Document ID: $documentId');
      debugPrint('Turf ID: ${widget.turfId.id}');
      debugPrint('User Email: $userEmail');
      debugPrint('Session Key: ${sessionKeys[selectedIndex]}');

      // Validate inputs
      if (userEmail == null || userEmail!.isEmpty) {
        showSnackbar('User email not found', true);
        return;
      }

      if (selectedSlots.isEmpty) {
        showSnackbar('No slots selected to block', true);
        return;
      }

      // Create or update the BlockedSlots document
      final blockedSlotsRef = firestore
          .collection('Turfs')
          .doc(widget.turfId.id)
          .collection('BlockedSlots')
          .doc(documentId);

      // Get existing blocked slots data
      final existingDoc = await blockedSlotsRef.get();
      Map<String, dynamic> existingData = {};
      List<Map<String, dynamic>> existingBlockedSlots = [];

      if (existingDoc.exists) {
        existingData = existingDoc.data() ?? {};
        debugPrint('Existing blocked slots document found');

        // Get existing blocked slots for this session
        if (existingData.containsKey(sessionKeys[selectedIndex]) &&
            existingData[sessionKeys[selectedIndex]] is List) {
          existingBlockedSlots = List<Map<String, dynamic>>.from(
              existingData[sessionKeys[selectedIndex]]);
          debugPrint(
              'Found ${existingBlockedSlots.length} existing blocked slots for ${sessionKeys[selectedIndex]}');
        }
      } else {
        debugPrint('No existing blocked slots document, creating new one');
      }

      // Prepare the blocked slots data for the current session
      List<Map<String, dynamic>> blockedSlotsForSession = [
        ...existingBlockedSlots
      ]; // Start with existing slots

      for (var slot in selectedSlots) {
        debugPrint(
            'Processing slot: ${slot['start_time']} - ${slot['end_time']}');

        // Check if this slot is already blocked to avoid duplicates
        bool alreadyExists = existingBlockedSlots.any((existingSlot) =>
            existingSlot['start_time'] == slot['start_time'] &&
            existingSlot['end_time'] == slot['end_time'] &&
            existingSlot['isBlocked'] == true);

        if (!alreadyExists) {
          blockedSlotsForSession.add({
            'start_time': slot['start_time'],
            'end_time': slot['end_time'],
            'blocked_by': userEmail,
            'isBlocked': true,
            'ishold': slot['ishold'] ?? false,
            'ishold_by': slot['ishold_by'] ?? '',
            'blocked_date': DateTime.now().toIso8601String(),
            'blocked_session': sessionKeys[selectedIndex],
          });
          debugPrint(
              'Added new blocked slot: ${slot['start_time']} - ${slot['end_time']}');
        } else {
          debugPrint(
              'Slot already blocked, skipping: ${slot['start_time']} - ${slot['end_time']}');
        }
      }

      debugPrint(
          'Prepared ${blockedSlotsForSession.length} slots for blocking (${existingBlockedSlots.length} existing + ${blockedSlotsForSession.length - existingBlockedSlots.length} new)');

      // Update the document with the blocked slots for the current session
      Map<String, dynamic> updateData = {
        sessionKeys[selectedIndex]: blockedSlotsForSession,
        'turf_id': widget.turfId.id,
        'date': documentId,
      };

      // Add server timestamp only at the document level, not inside arrays
      await blockedSlotsRef.set({
        ...updateData,
        'last_updated': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      debugPrint('Successfully updated BlockedSlots collection');

      // Also update the original slots to mark them as deactivated (not booked)
      final slotRef = await getSlotDocs();
      final currentDoc = await slotRef.get();
      List<dynamic> currentSlots = [];

      if (currentDoc.exists) {
        final currentData = currentDoc.data() as Map<String, dynamic>;
        if (currentData.containsKey(sessionKeys[selectedIndex]) &&
            currentData[sessionKeys[selectedIndex]] is List) {
          currentSlots = List.from(currentData[sessionKeys[selectedIndex]]);
          debugPrint(
              'Loaded ${currentSlots.length} slots from main slots collection');
        }
      }

      int updatedCount = 0;
      for (int i = 0; i < currentSlots.length; i++) {
        if (selectedSlots.any((selectedSlot) =>
            selectedSlot['start_time'] == currentSlots[i]['start_time'] &&
            selectedSlot['end_time'] == currentSlots[i]['end_time'])) {
          // Only update if not already deactivated
          if (currentSlots[i]['isdeactivated'] != true) {
            currentSlots[i]['isdeactivated'] = true;
            currentSlots[i]['deactivated_by'] = userEmail;
            currentSlots[i]['deactivated_at'] =
                DateTime.now().toIso8601String();
            currentSlots[i]['ishold'] = false;
            currentSlots[i]['ishold_by'] = '';
            updatedCount++;
            debugPrint(
                'Marked slot as deactivated: ${currentSlots[i]['start_time']} - ${currentSlots[i]['end_time']}');
          } else {
            debugPrint(
                'Slot already deactivated, skipping: ${currentSlots[i]['start_time']} - ${currentSlots[i]['end_time']}');
          }
        }
      }

      debugPrint('Updated $updatedCount slots in main slots collection');

      // Update the main slots collection only if we have slots to update
      if (updatedCount > 0) {
        await slotRef.update({
          sessionKeys[selectedIndex]: currentSlots,
        });
        debugPrint('Successfully updated main slots collection');
      } else {
        debugPrint('No slots needed updating in main slots collection');
      }

      showSnackbar(
          '${selectedSlots.length} slots blocked successfully!', false);
      resetTotalHours();

      // Navigate back after successful blocking
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted) {
          Navigator.of(context).pop();
        }
      });
    } catch (e, stackTrace) {
      debugPrint('Error blocking slots: $e');
      debugPrint('Stack trace: $stackTrace');
      showSnackbar('Failed to block slots: ${e.toString()}', true);
    }
  }

  Future<void> updateDocumentIdInDatabase(String documentId) async {
    final slotRef = await getSlotDocs();
    await slotRef.set({'documentId': documentId}, SetOptions(merge: true));
  }

  Widget venueInfoBadge(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Container(
        padding: const EdgeInsets.only(left: 8, right: 8, top: 4, bottom: 4),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.secondaryContainer,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: CustomTextStyle.bodyMedium(context).copyWith(
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
      ),
    );
  }
}
