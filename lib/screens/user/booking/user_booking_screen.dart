// ignore_for_file: deprecated_member_use

import 'dart:async';
import 'package:turf/components/loading_progress_indicator.dart';
import 'package:turf/components/network_check/network_status_helper.dart';
import 'package:turf/components/network_check/network_widget.dart';
import 'package:turf/firebase/firebase_service.dart';
import 'package:turf/screens/user/booking/booking_service.dart';
import 'package:turf/screens/user/booking/user_payment_details_screen.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:turf/widgets/back_button.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

class UserBookingScreen extends StatefulWidget {
  final DocumentSnapshot turfId;
  final String turfSize;
  const UserBookingScreen(
      {super.key, required this.turfId, required this.turfSize});

  @override
  State<UserBookingScreen> createState() => _UserBookingScreenState();
}

class _UserBookingScreenState extends State<UserBookingScreen> {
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

  // Track loading state per slot to avoid full rebuild
  Map<String, bool> slotLoadingStates = {};

  // Store all session data locally
  Map<String, List<dynamic>> allSessionSlots = {};
  // Track selected slots
  Map<String, List<Map<String, dynamic>>> selectedSlotsMap = {};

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
                fontFamily: 'Poppins',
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
    _updateSelectedIndexBasedOnTime();
    isLoading = false;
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

    for (final date in datesToGenerate) {
      final Map<String, List<Map<String, dynamic>>> timeSlots = {
        'Twilight': [],
        'Morning': [],
        'Noon': [],
        'Evening': []
      };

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

  void resetTotalHours() {
    setState(() {
      totalSelectedHours = 0.0;
      selectedSlotsMap.clear();
      slotLoadingStates.clear();
    });
  }

  // FIXED: Recalculate total hours from all session data
  Future<void> recalculateTotalHours() async {
    if (allSessionSlots.isEmpty) return;

    double total = 0.0;
    selectedSlotsMap.clear();

    // Count all held slots across ALL sessions from local data
    for (var sessionKey in allSessionSlots.keys) {
      List<dynamic> sessionSlots = allSessionSlots[sessionKey] ?? [];
      List<Map<String, dynamic>> heldSlots = [];

      for (var slot in sessionSlots) {
        if (slot['ishold'] == true && slot['ishold_by'] == userEmail) {
          total += 0.5; // Each slot is 30 minutes = 0.5 hours
          heldSlots.add(Map<String, dynamic>.from(slot));
        }
      }

      if (heldSlots.isNotEmpty) {
        selectedSlotsMap[sessionKey] = heldSlots;
      }
    }

    setState(() {
      totalSelectedHours = total;
    });
  }

  Future<String> _buildSelectedTimeRangesText() async {
    if (selectedSlotsMap.isEmpty) {
      return '';
    }

    List<Map<String, dynamic>> allHeldSlots = [];
    selectedSlotsMap.forEach((session, slots) {
      allHeldSlots.addAll(slots.map((slot) => {...slot, 'session': session}));
    });

    if (allHeldSlots.isEmpty) {
      return '';
    }

    allHeldSlots.sort((a, b) {
      DateTime timeA = _parseTime(a['start_time']);
      DateTime timeB = _parseTime(b['start_time']);
      return timeA.compareTo(timeB);
    });

    List<String> timeRanges = allHeldSlots
        .map((slot) =>
            '${slot['start_time']} - ${slot['end_time']} (${slot['session']})')
        .toList();

    return 'Selected Time Slots:\n${timeRanges.join('\n')}';
  }

  DateTime _parseTime(String timeStr) {
    final parts = timeStr.split(' ');
    final timeParts = parts[0].split(':');
    int hour = int.parse(timeParts[0]);
    int minute = int.parse(timeParts[1]);
    final isPM = parts[1] == 'PM';

    if (isPM && hour != 12) {
      hour += 12;
    } else if (!isPM && hour == 12) {
      hour = 0;
    }

    return DateTime(2024, 1, 1, hour, minute);
  }

  // FIXED: Individual slot loading without full rebuild
  Future<void> _handleSlotTap(
      Map<String, dynamic> slot, String sessionKey, int slotIndex) async {
    String slotKey = '${sessionKey}_${slot['start_time']}_${slot['end_time']}';

    // Check if already processing
    if (slotLoadingStates[slotKey] == true) return;

    // Check slot availability
    if (slot['isdeactivated'] == true) {
      showSnackbar('Slot is blocked by owner', true);
      return;
    }
    if (slot['ishold'] == true &&
        slot['ishold_by'] != userEmail &&
        slot['isbooked'] == false) {
      showSnackbar('Slot is held by another user', true);
      return;
    } else if (slot['isbooked'] == true) {
      showSnackbar('Slot is already booked', true);
      return;
    }

    // Set loading state for this specific slot
    setState(() {
      slotLoadingStates[slotKey] = true;
    });

    try {
      bool wasHeld = slot['ishold'] ?? false;

      if (wasHeld && slot['ishold_by'] == userEmail) {
        // DESELECTING
        await _handleDeselection(slot, sessionKey, slotIndex);
      } else {
        // SELECTING
        await _handleSelection(slot, sessionKey, slotIndex);
      }
    } catch (e) {
      debugPrint("Error in slot selection: $e");
      showSnackbar('Error processing slot selection', true);
    } finally {
      // Clear loading state
      setState(() {
        slotLoadingStates.remove(slotKey);
      });
    }
  }

  Future<bool> _handleSelection(
      Map<String, dynamic> slot, String sessionKey, int slotIndex) async {
    if (!_isSlotAvailable(slot)) {
      showSnackbar('Slot is not available', true);
      return false;
    }

    // Update local data
    if (allSessionSlots.containsKey(sessionKey)) {
      allSessionSlots[sessionKey]![slotIndex]['ishold'] = true;
      allSessionSlots[sessionKey]![slotIndex]['ishold_by'] = userEmail;
    }

    // Update Firebase for ALL sessions (not just current)
    await _updateAllSessionsInFirebase();

    // Recalculate total
    await recalculateTotalHours();

    // Provide feedback
    if (totalSelectedHours < 1.0) {
      double remaining = 1.0 - totalSelectedHours;
      showSnackbar(
          'Selected ${totalSelectedHours.toStringAsFixed(1)} hours. Need ${remaining.toStringAsFixed(1)} more hours to meet minimum.',
          false);
    } else {
      showSnackbar(
          'Slot added! Total: ${totalSelectedHours.toStringAsFixed(1)} hours',
          false);
    }

    return true;
  }

  Future<void> _handleDeselection(
      Map<String, dynamic> slot, String sessionKey, int slotIndex) async {
    // Update local data
    if (allSessionSlots.containsKey(sessionKey)) {
      allSessionSlots[sessionKey]![slotIndex]['ishold'] = false;
      allSessionSlots[sessionKey]![slotIndex]['ishold_by'] = '';
    }

    // Update Firebase for ALL sessions
    await _updateAllSessionsInFirebase();

    // Recalculate total
    await recalculateTotalHours();

    // Provide feedback
    if (totalSelectedHours < 1.0) {
      showSnackbar(
          'Slot deselected. Total: ${totalSelectedHours.toStringAsFixed(1)} hours (minimum 1 hour required)',
          false);
    } else {
      showSnackbar(
          'Slot deselected. Total: ${totalSelectedHours.toStringAsFixed(1)} hours',
          false);
    }
  }

  // FIXED: Update ALL sessions in Firebase, not just current
  Future<void> _updateAllSessionsInFirebase() async {
    final slotRef = await getSlotDocs();

    // Build update object with all sessions
    Map<String, dynamic> updateData = {};

    for (var sessionKey in allSessionSlots.keys) {
      if (allSessionSlots[sessionKey] != null) {
        updateData[sessionKey] = allSessionSlots[sessionKey];
      }
    }

    // Only update if we have data
    if (updateData.isNotEmpty) {
      await slotRef.update(updateData);
    }
  }

  bool _isSlotAvailable(Map<String, dynamic> slot) {
    return slot['isdeactivated'] != true &&
        slot['isbooked'] != true &&
        !(slot['ishold'] == true && slot['ishold_by'] != userEmail);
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
                    fontFamily: 'Poppins',
                  ),
            ),
            const SizedBox(height: 10),
            Text('Please check your network settings',
                style: Theme.of(context).textTheme.bodyLarge!.copyWith(
                      color: Theme.of(context).colorScheme.tertiary,
                      fontFamily: 'Poppins',
                    )),
            const SizedBox(height: 20),
            FilledButton.icon(
              icon: const Icon(Icons.refresh),
              label: const Text('Retry Connection'),
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.tertiary,
                foregroundColor: Theme.of(context).colorScheme.onTertiary,
                textStyle: const TextStyle(fontFamily: 'Poppins'),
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
            StreamBuilder(
              stream: selectedSlotStream(),
              builder: (context, streamSnapshot) {
                if (streamSnapshot.hasError) {
                  return Center(child: Text("Error: ${streamSnapshot.error}"));
                }

                return SizedBox(
                  width: MediaQuery.of(context).size.width * 0.95,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0XFF8400D8),
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () async {
                      try {
                        // Collect all selected slots from ALL sessions
                        List<Map<String, dynamic>> allSelectedSlots = [];
                        List<int> allSelectedIndices = [];

                        // Use locally stored data instead of fetching
                        for (var sessionKey in allSessionSlots.keys) {
                          List<dynamic> sessionSlots =
                              allSessionSlots[sessionKey] ?? [];

                          for (int i = 0; i < sessionSlots.length; i++) {
                            if (sessionSlots[i]['ishold'] == true &&
                                sessionSlots[i]['ishold_by'] == userEmail) {
                              Map<String, dynamic> slotWithSession =
                                  Map<String, dynamic>.from(sessionSlots[i]);
                              slotWithSession['session'] = sessionKey;

                              allSelectedSlots.add(slotWithSession);
                              allSelectedIndices.add(i);
                            }
                          }
                        }

                        if (allSelectedSlots.isEmpty) {
                          showSnackbar(
                              'Please select at least 1 hour of time slots',
                              true);
                          return;
                        }

                        if (allSelectedSlots.length < 2) {
                          showSnackbar(
                              'Minimum booking is 1 hour. Please select at least 2 time slots.',
                              true);
                          return;
                        }

                        if (allSelectedSlots.length >= 2 &&
                            selectedDate != null) {
                          Get.to(
                            () => PaymentPageScreenBooking(
                              turfId: widget.turfId.id,
                              turfSize: widget.turfSize,
                              imageUrl: widget.turfId.get("images").isNotEmpty
                                  ? widget.turfId['images'].first.toString()
                                  : "null",
                              sessionKeyIndex: 'Multiple',
                              selectedIndices: allSelectedIndices,
                              tName: widget.turfId['name'],
                              tLocation: widget.turfId['location'],
                              selectedDate: documentId!,
                              slotList: allSelectedSlots,
                              pricePerHour: widget.turfId['price_per_hour']
                                  .toString()
                                  .split('.')[0],
                            ),
                            arguments: {
                              "pricePerHour": widget.turfId['price_per_hour']
                                  .toString()
                                  .split('.')[0],
                              "slotListLength": allSelectedSlots.length,
                            },
                          );
                        } else if (selectedDate == null) {
                          showSnackbar('Please select a date', true);
                        }
                      } catch (e) {
                        debugPrint("Error----------------$e");
                      }
                    },
                    child: const Text(
                      'Book',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                        fontFamily: 'Poppins',
                      ),
                    ),
                  ),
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
                          spacing: 8,
                          children: [
                            BackButtonWidget(
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                            Text(
                              'Slot Booking',
                              style:
                                  CustomTextStyle.titleMedium(context).copyWith(
                                fontFamily: 'Poppins',
                                color: Theme.of(context).colorScheme.onSurface,
                                fontWeight: FontWeight.bold,
                                fontSize: 24,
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
                            fontFamily: 'Poppins',
                            color: Theme.of(context).colorScheme.onSurface,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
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
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0XFF8400D8),
                                    foregroundColor: Colors.white,
                                  ),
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
                                        allSessionSlots.clear();
                                        isSlotStreamLoading = false;
                                      });
                                    } else {
                                      showSnackbar(
                                        'Invalid Date. You cannot select a date earlier than today.',
                                        true,
                                      );
                                    }
                                  },
                                  child: const Center(
                                      child: Icon(Icons.arrow_back_rounded)),
                                ),
                              ),
                              Expanded(
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0XFF8400D8),
                                    foregroundColor: Colors.white,
                                  ),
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
                                        allSessionSlots.clear();
                                      });
                                      updateDocumentIdInDatabase(documentId!);
                                      isSlotStreamLoading = false;
                                    }
                                  },
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        selectedDate != null
                                            ? DateFormat('EEEE')
                                                .format(selectedDate!)
                                            : 'Select Day',
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        selectedDate != null
                                            ? '${selectedDate!.day.toString().padLeft(2, '0')}-'
                                                '${selectedDate!.month.toString().padLeft(2, '0')}-'
                                                '${selectedDate!.year}'
                                            : 'Select Date',
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: MediaQuery.sizeOf(context).width * .14,
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0XFF8400D8),
                                    foregroundColor: Colors.white,
                                  ),
                                  onPressed: () async {
                                    if (userEmail != null) {
                                      await _releaseHeldSlots();
                                    }

                                    if (selectedDate != null &&
                                        selectedDate!.isBefore(DateTime.now()
                                            .add(const Duration(days: 7)))) {
                                      setState(() {
                                        isSlotStreamLoading = true;
                                        selectedDate = selectedDate!
                                            .add(const Duration(days: 1));
                                        documentId =
                                            '${selectedDate!.day.toString().padLeft(2, '0')}-${selectedDate!.month.toString().padLeft(2, '0')}-${selectedDate!.year}';
                                        updateDocumentIdInDatabase(documentId!);
                                        resetTotalHours();
                                        allSessionSlots.clear();
                                        isSlotStreamLoading = false;
                                      });
                                    } else {
                                      showSnackbar(
                                        'Invalid Date. You cannot select a date beyond 6 days from today.',
                                        true,
                                      );
                                    }
                                  },
                                  child: const Center(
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
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  LoadingProgressIndicator(),
                                  SizedBox(height: 16),
                                  Text(
                                    'Loading slots...',
                                    style: TextStyle(
                                      fontFamily: 'Poppins',
                                      fontSize: 14,
                                    ),
                                  ),
                                ],
                              ),
                            );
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

                          // Store ALL session data locally
                          for (var key in sessionKeys) {
                            if (data.containsKey(key) && data[key] is List) {
                              allSessionSlots[key] = List.from(data[key]);
                            }
                          }

                          // Get current session slots
                          if (allSessionSlots
                              .containsKey(sessionKeys[selectedIndex])) {
                            slots =
                                allSessionSlots[sessionKeys[selectedIndex]] ??
                                    [];
                          } else {
                            slots = [];
                          }

                          return Column(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 8),
                                child: Column(
                                  children: [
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
                                                    gradient:
                                                        const LinearGradient(
                                                      colors: [
                                                        Color(0XFF8400D8),
                                                        Color(0XFF8400D8),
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
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: List.generate(
                                          sessionKeys.length, (index) {
                                        final isSelected =
                                            selectedIndex == index;
                                        final session = sessions.firstWhere(
                                          (s) =>
                                              s['label'] == sessionKeys[index],
                                          orElse: () => {'icon': Icons.error},
                                        );

                                        return GestureDetector(
                                          onTap: () {
                                            setState(() {
                                              selectedIndex = index;
                                              slots = allSessionSlots[
                                                      sessionKeys[index]] ??
                                                  [];
                                            });
                                          },
                                          child: Column(
                                            children: [
                                              Container(
                                                padding:
                                                    const EdgeInsets.all(8),
                                                decoration: BoxDecoration(
                                                  color: isSelected
                                                      ? const Color(0XFF8400D8)
                                                          .withOpacity(0.2)
                                                      : Colors.transparent,
                                                  shape: BoxShape.circle,
                                                ),
                                                child: Icon(
                                                  session['icon'],
                                                  color: isSelected
                                                      ? const Color(0XFF8400D8)
                                                      : Colors.grey.shade600,
                                                  size: 20,
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                sessionKeys[index],
                                                style: TextStyle(
                                                  color: isSelected
                                                      ? const Color(0XFF8400D8)
                                                      : Colors.grey.shade600,
                                                  fontFamily: 'Poppins',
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
                                                      ? const Color(0XFF8400D8)
                                                      : Colors.grey.shade600,
                                                  fontFamily: 'Poppins',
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
                                child: Column(
                                  children: [
                                    // Timeline section
                                    sessionTimelineTile(),

                                    // Selected slots section - This will appear above the book button
                                    const SizedBox(height: 8),
                                    FutureBuilder<String>(
                                      future: _buildSelectedTimeRangesText(),
                                      builder: (context, snapshot) {
                                        if (snapshot.hasData &&
                                            snapshot.data!.isNotEmpty) {
                                          return Container(
                                            width: double.infinity,
                                            margin: const EdgeInsets.only(
                                                bottom:
                                                    80), // Add bottom margin to avoid FAB overlap
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 16,
                                              vertical: 12,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .primary
                                                  .withOpacity(0.05),
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                              border: Border.all(
                                                color: Theme.of(context)
                                                    .colorScheme
                                                    .primary
                                                    .withOpacity(0.2),
                                              ),
                                            ),
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Row(
                                                  children: [
                                                    Icon(
                                                      Icons.schedule,
                                                      size: 18,
                                                      color: Theme.of(context)
                                                          .colorScheme
                                                          .primary,
                                                    ),
                                                    const SizedBox(width: 8),
                                                    Text(
                                                      'Selected Time Slots:',
                                                      style: CustomTextStyle
                                                              .bodyMedium(
                                                                  context)
                                                          .copyWith(
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        color: Theme.of(context)
                                                            .colorScheme
                                                            .primary,
                                                        fontSize: 14,
                                                        fontFamily: 'Poppins',
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                                const SizedBox(height: 8),
                                                Text(
                                                  snapshot.data!,
                                                  style:
                                                      CustomTextStyle.bodySmall(
                                                              context)
                                                          .copyWith(
                                                    color: Theme.of(context)
                                                        .colorScheme
                                                        .onSurface
                                                        .withOpacity(0.8),
                                                    fontSize: 13,
                                                    fontFamily: 'Poppins',
                                                  ),
                                                ),
                                              ],
                                            ),
                                          );
                                        } else {
                                          return const SizedBox(
                                              height:
                                                  60); // Empty space when no slots selected
                                        }
                                      },
                                    ),
                                  ],
                                ),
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
    final sessionKey = sessionKeys[selectedIndex];
    List<dynamic> sessionSlots = slots;

    if (sessionSlots.isEmpty) {
      return Container(
        margin: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        child: Text(
          'No slots available for this session.',
          style: CustomTextStyle.bodyMedium(context).copyWith(
            fontFamily: 'Poppins',
          ),
        ),
      );
    }

    // Helper function to build time labels
    Widget buildTimeLabels(List<dynamic> slots) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          children: slots.asMap().entries.map((entry) {
            final index = entry.key;
            final slot = entry.value;

            final startTime = slot['start_time'];
            final timeParts = startTime.split(':');
            final hour = int.parse(timeParts[0]);
            final minute = int.parse(timeParts[1].split(' ')[0]);

            String displayTime;
            if (minute == 0) {
              displayTime = '$hour';
            } else {
              displayTime = '$hour:${minute.toString().padLeft(2, '0')}';
            }

            return Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: EdgeInsets.only(
                    left: index == 0 ? 8.0 : 4.0,
                  ),
                  child: Text(
                    displayTime,
                    style: CustomTextStyle.bodySmall(context).copyWith(
                      fontFamily: 'Poppins',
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

    // Helper function to build a timeline container with individual slot loading
    Widget buildTimelineContainer(List<dynamic> slots, int startIndex) {
      bool _isSlotPast(Map<String, dynamic> slot) {
        if (selectedDate == null) return false;

        final now = DateTime.now();
        final today = DateTime(now.year, now.month, now.day);
        final selected = DateTime(
            selectedDate!.year, selectedDate!.month, selectedDate!.day);

        if (selected.isBefore(today)) {
          return true;
        }

        if (selected.isAtSameMomentAs(today)) {
          DateTime _parseTime(String timeStr) {
            final parts = timeStr.split(' ');
            final timeParts = parts[0].split(':');
            int hour = int.parse(timeParts[0]);
            int minute = int.parse(timeParts[1]);
            final isPM = parts[1] == 'PM';

            if (isPM && hour != 12) hour += 12;
            if (!isPM && hour == 12) hour = 0;

            return DateTime(now.year, now.month, now.day, hour, minute);
          }

          final slotStart = _parseTime(slot['start_time']);
          return now.isAfter(slotStart);
        }

        return false;
      }

      return Column(
        children: [
          buildTimeLabels(slots),
          Container(
            height: 30,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Theme.of(context).colorScheme.outline.withOpacity(0.2),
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
                bool isPast = _isSlotPast(slot);
                String slotKey =
                    '${sessionKey}_${slot['start_time']}_${slot['end_time']}';
                bool isLoading = slotLoadingStates[slotKey] == true;

                Color backgroundColor;
                if (isPast) {
                  backgroundColor = Colors.grey.withOpacity(0.3);
                } else if (slot['isdeactivated'] == true) {
                  backgroundColor = Colors.red.shade600;
                } else if (isCurrentUserSlot && isHeld && !isBooked) {
                  backgroundColor = const Color(0XFF8400D8);
                } else if (isHeld && !isCurrentUserSlot && !isBooked) {
                  backgroundColor = Colors.amber.shade600;
                } else if (isBooked) {
                  backgroundColor = Colors.grey.shade500;
                } else {
                  backgroundColor = Theme.of(context)
                      .colorScheme
                      .surfaceContainerHighest
                      .withOpacity(0.8);
                }

                return Expanded(
                  child: Stack(
                    children: [
                      GestureDetector(
                        onTap: isLoading
                            ? null
                            : () {
                                if (isPast) {
                                  showSnackbar(
                                      'Cannot select past time slots', true);
                                  return;
                                }

                                if (slot['isdeactivated'] == true) {
                                  showSnackbar(
                                      'Slot is blocked by owner', true);
                                  return;
                                }

                                if (slot['ishold'] == true &&
                                    slot['ishold_by'] != userEmail) {
                                  showSnackbar(
                                      'Slot is held by another user', true);
                                  return;
                                }

                                if (slot['isbooked'] == true) {
                                  showSnackbar('Slot is already booked', true);
                                  return;
                                }

                                _handleSlotTap(slot, sessionKey, index);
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
                        ),
                      ),
                      if (isLoading)
                        Container(
                          color: Colors.black.withOpacity(0.3),
                          child: const Center(
                            child: SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor:
                                    AlwaysStoppedAnimation<Color>(Colors.white),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      );
    }

    // Helper function to build the timeline
    Widget buildTimeline() {
      int halfLength = (sessionSlots.length / 2).ceil();
      List<dynamic> firstHalf = sessionSlots.sublist(0, halfLength);
      List<dynamic> secondHalf = sessionSlots.sublist(halfLength);

      return Column(
        children: [
          buildTimelineContainer(firstHalf, 0),
          const SizedBox(height: 16),
          buildTimelineContainer(secondHalf, halfLength),
          const SizedBox(height: 24),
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
                    fontSize: 16,
                    fontFamily: 'Poppins',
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
                          fontSize: 16,
                          fontFamily: 'Poppins',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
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

  Stream<List<Map<String, dynamic>>> selectedSlotStream() {
    return FirebaseFirestore.instance
        .collection('Turfs')
        .doc(widget.turfId.id)
        .collection('Slots')
        .doc(documentId)
        .snapshots()
        .map((docSnapshot) {
      if (!docSnapshot.exists) return <Map<String, dynamic>>[];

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
  Future<void> _releaseHeldSlots({bool showFeedback = true}) async {
    if (userEmail == null || documentId == null) return;

    try {
      final slotRef = await getSlotDocs();
      final snapshot = await slotRef.get();

      if (!snapshot.exists) return;

      final data = snapshot.data() as Map<String, dynamic>;
      Map<String, dynamic> updateData = {};

      for (var key in data.keys) {
        if (data[key] is List) {
          List<dynamic> slots = List.from(data[key]);
          bool hasChanges = false;

          for (var slot in slots) {
            if (slot['ishold'] == true &&
                slot['ishold_by'] == userEmail &&
                slot['isbooked'] == false) {
              slot['ishold'] = false;
              slot['ishold_by'] = '';
              slot['selected_date'] = '';
              hasChanges = true;
            }
          }

          if (hasChanges) {
            updateData[key] = slots;
          }
        }
      }

      if (updateData.isNotEmpty) {
        await slotRef.update(updateData);
        // Also clear local data
        allSessionSlots.clear();
        selectedSlotsMap.clear();
        setState(() {
          totalSelectedHours = 0.0;
        });
      }
    } catch (e) {
      debugPrint('Error releasing slots: $e');
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _releaseHeldSlots(showFeedback: false);
    super.dispose();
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
