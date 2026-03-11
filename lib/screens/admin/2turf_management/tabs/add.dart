// ignore_for_file: avoid_print, unused_element

import 'package:flutter/material.dart';

class AddBookingScreen extends StatefulWidget {
  const AddBookingScreen({super.key});
  @override
  State<AddBookingScreen> createState() => _AddBookingScreenState();
}

class _AddBookingScreenState extends State<AddBookingScreen> {
  DateTime selectedDate = DateTime.now();
  final String turfStartTime = "12:00 AM";
  final String turfEndTime = "12:00 AM";
  List<String> selectedSlots = []; // To store selected slot times

  // Generate slots based on start and end time
  List<Map<String, dynamic>> generateSlots() {
    List<Map<String, dynamic>> slots = [];
    TimeOfDay startTime = _parseTime(turfStartTime);
    TimeOfDay endTime = _parseTime(turfEndTime);

    TimeOfDay currentTime = startTime;
    do {
      String slotTime =
          "${_formatTime(currentTime)} - ${_formatTime(_addHalfHour(currentTime))}";
      slots.add({
        'time': slotTime,
        'status': 'available', // Default to available
        'category': _getTimeCategory(currentTime) // Add time category
      });
      currentTime = _addHalfHour(currentTime); // Increment by 30 minutes
    } while (!(currentTime.hour == endTime.hour &&
        currentTime.minute == endTime.minute));
    // Example: Mark some slots as pre-booked/booked for testing
    if (slots.length > 2) slots[2]['status'] = 'booked';
    if (slots.length > 4) slots[4]['status'] = 'pre-booked';
    return slots;
  }

  TimeOfDay _addHalfHour(TimeOfDay time) {
    int newHour = time.hour;
    int newMinute = time.minute + 30;

    if (newMinute >= 60) {
      newMinute -= 60;
      newHour += 1;
    }

    if (newHour >= 24) {
      newHour = 0; // Reset to 0 if exceeding 24 hours
    }

    return TimeOfDay(hour: newHour, minute: newMinute);
  }

  void _showWarningMessage() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Invalid Selection'),
          content: const Text(
              'Please select a slot that is next to your current selection.'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  }

  void _deselectAllSlots() {
    setState(() {
      selectedSlots.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    List<Map<String, dynamic>> slots = generateSlots();

    // Group slots by category
    Map<String, List<Map<String, dynamic>>> categorizedSlots = {
      'Early Morning': [],
      'Morning': [],
      'Afternoon': [],
      'Evening': [],
      'Night': [],
    };

    for (var slot in slots) {
      categorizedSlots[slot['category']]?.add(slot);
    }

    return Scaffold(
      appBar: AppBar(),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Calendar Section
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text(
                  'Select a Date: ${selectedDate.day}-${selectedDate.month}-${selectedDate.year}',
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
              CalendarDatePicker(
                initialDate: selectedDate,
                firstDate: DateTime.now(),
                lastDate: DateTime.now().add(const Duration(days: 90)),
                onDateChanged: (newDate) {
                  setState(() {
                    selectedDate = newDate;
                  });
                },
              ),

              // Available Slots Section

              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(0.0),
                    child: Text(
                      'Available Slots for ${selectedDate.toLocal().toString().split(' ')[0]}:',
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              ...categorizedSlots.entries.map((entry) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8.0),
                      child: Text(
                        entry.key, // Category name (Morning, Afternoon, etc.)
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.blueGrey,
                        ),
                      ),
                    ),
                    Wrap(
                      spacing: 8.0,
                      runSpacing: 8.0,
                      children: entry.value.map((slot) {
                        return GestureDetector(
                          onTap: () {
                            if (slot['status'] == 'available') {
                              setState(() {
                                if (selectedSlots.contains(slot['time'])) {
                                  selectedSlots.remove(slot['time']);
                                } else {
                                  selectedSlots.add(slot['time']);
                                }
                              });
                            }
                          },
                          child: Tooltip(
                            message: '',
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color:
                                    getSlotColor(slot['status'], slot['time']),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: Colors.grey.shade400,
                                ),
                              ),
                              child: Text(
                                slot['time'],
                                style: TextStyle(
                                  color: slot['status'] == 'available' &&
                                          selectedSlots.contains(slot['time'])
                                      ? Colors.white
                                      : (slot['status'] == 'available'
                                          ? Colors.black
                                          : Colors
                                              .grey), // Faded text for unselectable slots
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    )
                  ],
                );
              }),

              // Selected Slots Section
              if (selectedSlots.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Selected Slots:',
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: selectedSlots.map((slot) {
                                return Container(
                                  margin: const EdgeInsets.symmetric(
                                      horizontal: 4.0),
                                  padding: const EdgeInsets.all(8.0),
                                  decoration: BoxDecoration(
                                    color: Colors
                                        .blue, // Highlight color for selected slots
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    slot,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                ElevatedButton(
                                  onPressed: selectedSlots.isNotEmpty
                                      ? _deselectAllSlots
                                      : null,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: selectedSlots.isNotEmpty
                                        ? Colors.red
                                        : Colors.grey,
                                  ),
                                  child: const Text(
                                    'Deselect All',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  TimeOfDay _parseSlotTime(String slotTime) {
    final timeParts = slotTime.split(' - ')[0].split(':');
    final hour = int.parse(timeParts[0]);
    final minute = int.parse(timeParts[1].split(' ')[0]);
    final period = timeParts[1].split(' ')[1];

    int parsedHour = period == 'PM' && hour != 12
        ? hour + 12
        : (period == 'AM' && hour == 12 ? 0 : hour);

    return TimeOfDay(hour: parsedHour, minute: minute);
  }

  bool _isAdjacent(TimeOfDay time1, TimeOfDay time2) {
    int diffInMinutes =
        (time2.hour * 60 + time2.minute) - (time1.hour * 60 + time1.minute);
    return diffInMinutes == 30; // Only allow slots exactly 30 minutes ahead
  }

  // Helper Functions
  TimeOfDay _parseTime(String time) {
    try {
      final format = RegExp(r'(\d+):(\d+)\s?(AM|PM)');
      final match = format.firstMatch(time);
      if (match != null) {
        int hour = int.parse(match.group(1)!);
        int minute = int.parse(match.group(2)!);
        String period = match.group(3)!;

        if (period == 'PM' && hour != 12) hour += 12;
        if (period == 'AM' && hour == 12) hour = 0;

        return TimeOfDay(hour: hour, minute: minute);
      }
      throw Exception('Invalid time format');
    } catch (e) {
      print('Error parsing time: $e');
      return const TimeOfDay(hour: 0, minute: 0);
    }
  }

  String _formatTime(TimeOfDay time) {
    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hour:$minute $period';
  }

  String _getTimeCategory(TimeOfDay time) {
    int hour = time.hour;

    if (hour >= 0 && hour < 6) {
      return 'Early Morning';
    } else if (hour >= 6 && hour < 12) {
      return 'Morning';
    } else if (hour >= 12 && hour < 15) {
      return 'Afternoon';
    } else if (hour >= 15 && hour < 19) {
      return 'Evening';
    } else {
      return 'Night';
    }
  }

  Color getSlotColor(String status, String time) {
    if (status == 'available' && selectedSlots.contains(time)) {
      return Colors.blue; // Highlight selected slot
    }

    switch (status) {
      case 'available':
        return Colors.green.shade200;
      case 'booked':
        return Colors.red.shade300;
      case 'pre-booked':
        return Colors.orange.shade300;
      default:
        return Colors.grey.shade300;
    }
  }
}
