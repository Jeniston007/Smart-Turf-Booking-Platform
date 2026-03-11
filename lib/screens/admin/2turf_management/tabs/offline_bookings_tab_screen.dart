import 'package:turf/firebase/firebase_service.dart';
import 'package:turf/screens/user/booking/booking_service.dart';
import 'package:turf/screens/user/booking/user_payment_details_screen.dart';
import 'package:turf/theme/app_color.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:turf/theme/gradiant_elevated_button.dart';
import 'package:turf/widgets/back_button.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

class OfflineBookingScreen extends StatefulWidget {
  final DocumentSnapshot turfId;
  final String turfSize;
  const OfflineBookingScreen(
      {super.key, required this.turfId, required this.turfSize});

  @override
  State<OfflineBookingScreen> createState() => _OfflineBookingScreenState();
}

class _OfflineBookingScreenState extends State<OfflineBookingScreen> {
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
  bool isThat = false;
  List<dynamic> slots = [];
  List<Map<String, dynamic>> slotData = [];
  bool isSlotStreamLoading = false;
  String? userEmail;

  // List of labels and icons for the selectable containers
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

  List<Map<String, dynamic>> gameEssentials = [
    {'icon': FluentIcons.person_20_filled, 'game_name': 'Rugby'},
    {'icon': FluentIcons.person_6_20_filled, 'game_name': 'Kabaddi'},
    {'icon': FluentIcons.balloon_20_filled, 'game_name': 'Football'},
    {'icon': FluentIcons.battery_0_20_filled, 'game_name': 'Volley Ball'},
    {'icon': FluentIcons.battery_0_20_filled, 'game_name': 'Volley Ball'},
    {'icon': FluentIcons.battery_0_20_filled, 'game_name': 'Volley Ball'}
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

  Future<String> getUserEmail() async {
    String email = await bookingService.getUserEmail();
    if (email.isEmpty) {
      showSnackbar('Error User email not found', true);
    }
    return email;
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

    print('$startTime $endTime');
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

  @override
  void initState() {
    super.initState();
    bookingService = Get.put(BookingComponents());
    getUserEmail().then((email) {
      userEmail = email;
    });
    print('User Email: $userEmail');
    selectedDate = DateTime.now();
    documentId =
        '${selectedDate!.day.toString().padLeft(2, '0')}-${selectedDate!.month.toString().padLeft(2, '0')}-${selectedDate!.year}';
    updateDocumentIdInDatabase(documentId!);
    setTime();
  }

  @override
  void dispose() {
    _releaseHeldSlots();
    super.dispose();
  }

  Future<void> _handleSlotTap(Map<String, dynamic> slot) async {
    if (slot['ishold'] == true &&
        slot['ishold_by'] != userEmail &&
        slot['isbooked'] == false) {
      showSnackbar('Slot Slot is held by another user', true);
      return;
    } else if (slot['isbooked'] == true) {
      showSnackbar('Slot Slot is already booked', true);
      return;
    }

    final slotRef = await getSlotDocs();
    final index = slots.indexWhere((s) =>
        s['start_time'] == slot['start_time'] &&
        s['end_time'] == slot['end_time']);

    if (index != -1) {
      // Toggle ishold
      slots[index]['ishold'] = !(slot['ishold'] ?? false);
      slots[index]['ishold_by'] = slots[index]['ishold'] ? userEmail : '';

      await slotRef.update({
        sessionKeys[selectedIndex]: slots,
      });

      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: BackButtonWidget(
          color: Theme.of(context).colorScheme.onSurface,
        ),
        title: Text(
          'Booking Slots',
          style: CustomTextStyle.bodyLarge(context).copyWith(
            color: Theme.of(context).colorScheme.onSurface,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(left: 8, right: 8, bottom: 8),
        child: Row(
          children: [
            FutureBuilder<Stream>(
              future: selectedSlotStream(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const CircularProgressIndicator();
                }

                return StreamBuilder(
                  stream: snapshot.data,
                  builder: (context, streamSnapshot) {
                    if (streamSnapshot.hasError) {
                      return Center(
                          child: Text(
                        "Error: ${streamSnapshot.error}",
                        style: CustomTextStyle.bodyMedium(context).copyWith(
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ));
                    }

                    if (!streamSnapshot.hasData) {
                      return Center(
                          child: Text('No data available',
                              style:
                                  CustomTextStyle.bodyMedium(context).copyWith(
                                color: Theme.of(context).colorScheme.onSurface,
                              )));
                    }

                    return Expanded(
                      child: SizedBox(
                        width: MediaQuery.of(context).size.width * 0.2,
                        child: GradientButton(
                          onPressed: () async {
                            try {
                              List<int> selectedIndices =
                                  []; // Collect all selected slot indices
                              List<Map<String, dynamic>> selectedSlots = [];
                              for (int i = 0; i < slots.length; i++) {
                                if (slots[i]['ishold'] == true &&
                                    slots[i]['ishold_by'] == userEmail) {
                                  selectedIndices.add(i);
                                  selectedSlots.add(slots[i]);
                                }
                              }

                              print(
                                  '${selectedSlots.length} $selectedDate ${sessionKeys[selectedIndex]} $selectedIndices');

                              if (selectedSlots.length > 1 &&
                                  selectedDate != null) {
                                Get.to(
                                  () => PaymentPageScreenBooking(
                                    turfId: widget.turfId.id,
                                    turfSize: widget.turfSize,
                                    imageUrl:
                                        widget.turfId.get("images").isNotEmpty
                                            ? widget.turfId['images'].first
                                                .toString()
                                            : "null",
                                    sessionKeyIndex: sessionKeys[selectedIndex],
                                    selectedIndices: selectedIndices,
                                    tName: widget.turfId['name'],
                                    tLocation: widget.turfId['location'],
                                    selectedDate: documentId!,
                                    slotList: selectedSlots,
                                    pricePerHour: widget
                                        .turfId['price_per_hour']
                                        .toString()
                                        .split('.')[0],
                                  ),
                                  arguments: {
                                    "pricePerHour": widget
                                        .turfId['price_per_hour']
                                        .toString()
                                        .split('.')[0],
                                    "slotListLength": selectedSlots.length,
                                  },
                                );
                              } else {
                                showSnackbar(
                                    'Invalid Please select date and time slots',
                                    true);
                              }
                            } catch (e) {
                              print("Error----------------$e");
                            }
                          },
                          widget: Text(
                            'Book',
                            style: CustomTextStyle.bodyMedium(context).copyWith(
                                color: Theme.of(context).colorScheme.onSurface,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1.2),
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
      body: Container(
        height: double.maxFinite,
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(
                height: 8,
              ),
              Padding(
                padding: const EdgeInsets.only(left: 8, bottom: 16),
                child: Text(
                  'Pitch Size',
                  style: CustomTextStyle.bodyMedium(context).copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              SizedBox(
                height: 29,
                child: venueInfoBadge(widget.turfSize),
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
                          onPressed: () {
                            setState(() {
                              if (selectedDate != null &&
                                  selectedDate!.isAfter(DateTime.now()
                                      .subtract(const Duration(days: 0)))) {
                                isSlotStreamLoading = true;
                                selectedDate = selectedDate!
                                    .subtract(const Duration(days: 1));
                                documentId =
                                    '${selectedDate!.day.toString().padLeft(2, '0')}-${selectedDate!.month.toString().padLeft(2, '0')}-${selectedDate!.year}';
                                updateDocumentIdInDatabase(documentId!);
                                isSlotStreamLoading = false;
                              } else {
                                showSnackbar(
                                  'Invalid Date You cannot select a date earlier than today.',
                                  true,
                                );
                              }
                            });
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
                              lastDate:
                                  DateTime.now().add(const Duration(days: 6)),
                              helpText: 'Select a date',
                            );

                            if (date != null) {
                              setState(() {
                                isSlotStreamLoading = true;
                                selectedDate = date;
                                documentId =
                                    '${selectedDate!.day.toString().padLeft(2, '0')}-${selectedDate!.month.toString().padLeft(2, '0')}-${selectedDate!.year}';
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
                          onPressed: () {
                            setState(() {
                              if (selectedDate != null &&
                                  selectedDate!.isBefore(DateTime.now()
                                      .add(const Duration(days: 1)))) {
                                isSlotStreamLoading = true;
                                selectedDate =
                                    selectedDate!.add(const Duration(days: 1));
                                documentId =
                                    '${selectedDate!.day.toString().padLeft(2, '0')}-${selectedDate!.month.toString().padLeft(2, '0')}-${selectedDate!.year}';
                                updateDocumentIdInDatabase(documentId!);
                                isSlotStreamLoading = false;
                              } else {
                                showSnackbar(
                                  'Invalid Date You cannot select a date beyond three days from today.',
                                  true,
                                );
                              }
                            });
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
                    return Center(child: Text("Error: ${snapshot.error}"));
                  }

                  if (isSlotStreamLoading) {
                    return const Center(child: CircularProgressIndicator());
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
                            style: CustomTextStyle.bodySmall(context).copyWith(
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  final data = snapshot.data!.data() as Map<String, dynamic>;
                  sessionKeys = ['Twilight', 'Morning', 'Noon', 'Evening'];

                  List<String> keys = data.keys.toList()
                    ..sort((a, b) => sessionKeys
                        .indexOf(a)
                        .compareTo(sessionKeys.indexOf(b)));

                  keys =
                      keys.where((key) => sessionKeys.contains(key)).toList();

                  if (keys.isEmpty) {
                    return Column(
                      spacing: 8,
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Center(
                          child: Icon(FluentIcons.error_circle_20_filled,
                              size: 80,
                              color: Theme.of(context).colorScheme.error),
                        ),
                        Text(
                          'No sessions available',
                          style: CustomTextStyle.bodyMedium(context).copyWith(
                            color: Theme.of(context).colorScheme.onSurface,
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
                                          color: Colors.grey.withOpacity(0.3),
                                          borderRadius:
                                              BorderRadius.circular(2),
                                        ),
                                      ),
                                      // Active indicator
                                      AnimatedPositioned(
                                        duration:
                                            const Duration(milliseconds: 300),
                                        left: (constraints.maxWidth / 4) *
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
                                                BorderRadius.circular(2),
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
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: List.generate(keys.length, (index) {
                                final isSelected = selectedIndex == index;
                                final session = sessions.firstWhere(
                                  (s) => s['label'] == keys[index],
                                  orElse: () => {'icon': Icons.error},
                                );

                                return GestureDetector(
                                  onTap: () {
                                    setState(() {
                                      selectedIndex = index;
                                    });
                                  },
                                  child: Column(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(8),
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

                      // Session timeline
                      // _buildSessionTimeline(),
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
        ),
      ),
    );
  }

  Widget sessionTimelineTile() {
    final session = sessions[selectedIndex];
    List<dynamic> sessionSlots = slots;
    if (sessionSlots.isEmpty) {
      return Container(
        margin: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        child: Text(
          'No slots available for this session.',
          style: CustomTextStyle.bodyMedium(context),
        ),
      );
    }

    // Track selected slot
    int? selectedSlotIndex;

    // Helper function to build time labels
    Widget buildTimeLabels(List<dynamic> slots) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          children: slots.asMap().entries.map((entry) {
            final index = entry.key;
            final slot = entry.value;
            final timeParts = slot['start_time'].split(':');
            final hour = timeParts[0];

            // Alternate between hour and dot
            final showHour = index % 2 == 0;

            return Expanded(
              child: Center(
                child: Text(
                  showHour ? hour : '.',
                  style: CustomTextStyle.bodyMedium(context).copyWith(
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withOpacity(0.5),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      );
    }

    // Helper function to build a timeline container
    Widget buildTimelineContainer(List<dynamic> slots, int startIndex,
        {bool showNowIndicator = false}) {
      return Stack(
        children: [
          Column(
            children: [
              // Time labels above the container
              buildTimeLabels(slots),

              // Main timeline container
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

                    Color backgroundColor;
                    if (isSelected) {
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
                          setState(() {
                            selectedSlotIndex = index;
                            _handleSlotTap(slot);
                          });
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
                          child: isSelected
                              ? Center(
                                  child: Text(
                                    '${slot['start_time']} - ${slot['end_time']}',
                                    style: CustomTextStyle.labelSmall(context)
                                        .copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .primaryContainer,
                                    ),
                                  ),
                                )
                              : null,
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

    // Helper function to build the timeline
    Widget buildTimeline() {
      // Split slots into two halves
      int halfLength = (sessionSlots.length / 2).ceil();
      List<dynamic> firstHalf = sessionSlots.sublist(0, halfLength);
      List<dynamic> secondHalf = sessionSlots.sublist(halfLength);

      // Determine which container should show the "Now" indicator

      if (_isCurrentTimeInSession(session)) {
        final now = TimeOfDay.now();
        final nowInMinutes = now.hour * 60 + now.minute;

        // Check first half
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
          // Check second half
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
          // First container
          buildTimelineContainer(
            firstHalf,
            0,
          ),

          const SizedBox(height: 16),

          // Second container
          buildTimelineContainer(
            secondHalf,
            halfLength,
          ),

          // Display selected time range below the containers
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
        // Timeline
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
      // Get the first and last slot times for this container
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

      // Calculate total container duration in minutes
      final totalDuration = (lastSlotTime.hour * 60 + lastSlotTime.minute) -
          (firstSlotTime.hour * 60 + firstSlotTime.minute);

      // Calculate elapsed time in minutes within this container
      final elapsedTime = (currentTime.hour * 60 + currentTime.minute) -
          (firstSlotTime.hour * 60 + firstSlotTime.minute);

      // Calculate percentage of elapsed time within this container
      final percentage = elapsedTime / totalDuration;

      // Get the width of the timeline container (assuming full width minus padding)
      final screenWidth = MediaQuery.of(context).size.width;
      final containerWidth = screenWidth - 32; // 16 padding on each side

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
    String userEmail = FirebaseAuth.instance.currentUser!.email.toString();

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

  Future<void> updateDocumentIdInDatabase(String documentId) async {
    final slotRef = await getSlotDocs();

    await slotRef.set({'documentId': documentId}, SetOptions(merge: true));
  }

  Container pitchAndCourtChip(
      BuildContext context, String number, String text) {
    return Container(
      padding: const EdgeInsets.only(left: 8, right: 8, top: 4, bottom: 4),
      decoration: BoxDecoration(
          color: AppColors.grayDark, borderRadius: BorderRadius.circular(12)),
      child: Text(
        '$number $text',
        style: CustomTextStyle.bodyMedium(context).copyWith(
          color: Theme.of(context).colorScheme.secondary,
        ),
      ),
    );
  }

  Widget venueInfoBadge(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 8,
      ),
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
