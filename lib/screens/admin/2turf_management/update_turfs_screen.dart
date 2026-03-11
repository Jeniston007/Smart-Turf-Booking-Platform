// ignore_for_file: avoid_print, use_build_context_synchronously

import 'dart:io';
import 'package:turf/components/image_component.dart';
import 'package:turf/firebase/firebase_service.dart';
import 'package:turf/screens/services/email_service.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:turf/theme/gradiant_elevated_button.dart';
import 'package:turf/widgets/back_button.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:path/path.dart' as path;
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class EditTurfScreen extends StatefulWidget {
  final DocumentSnapshot? turfId;

  const EditTurfScreen({super.key, required this.turfId});

  @override
  State<EditTurfScreen> createState() => _EditTurfScreenState();
}

class _EditTurfScreenState extends State<EditTurfScreen> {
  final _formKey = GlobalKey<FormState>();
  final _scaffoldKey = GlobalKey<ScaffoldMessengerState>();

  final TurfDataReferance _turfService = TurfDataReferance();
  TextEditingController turfNameController = TextEditingController();
  TextEditingController locationController = TextEditingController();
  TextEditingController getDirectionController = TextEditingController();
  TextEditingController contactNumberController = TextEditingController();
  TextEditingController descriptionController = TextEditingController();
  String? ownerIdd;
  final TextEditingController _ownerEmailController = TextEditingController();
  final TextEditingController _managerEmailController = TextEditingController();
  String? turfName, turfType, turfSize;
  TextEditingController pricePerHourController = TextEditingController();
  TimeOfDay? startTime, endTime;
  List<String> selectedFacilities = [];
  List<String> selectedDays = [];
  List<String> selectedHoliDays = [];
  List<String> imageUrls = [];
  List<String> ownerEmails = [];
  List<String> managerEmails = [];
  TextEditingController turfCode = TextEditingController();
  final List<String> selectedEmails = [];
  String currentEmail = "";
  String? selectedCity;
  List<String> cities = [];
  List<String> sports = [];
  List<String> selectedSports = [];
  List<String> _originalOwnerEmails = [];
  List<String> _originalManagerEmails = [];
  String? selectedSport;
  final TextEditingController _sportController = TextEditingController();
  final TextEditingController _cityController = TextEditingController();
  bool _isLoading = false;
  bool _isUploading = false;

  // --- New Equipment State Variables ---
  // Stores {equipmentName: {isSelected: bool, imageUrl: 'remoteUrl'}}
  final Map<String, Map<String, dynamic>> equipmentData = {};
  // Stores {equipmentName: 'local/path/to/image.jpg'}
  final Map<String, String> equipmentImagePaths = {};
  // --- End New Equipment State ---

  final List<String> availableFacilities = [
    'WiFi',
    'Parking',
    'Cafeteria',
    'Locker Room',
    'Shower',
    'AC'
  ];

  final List<String> allDays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday'
  ];
  List<String> holiday = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday'
  ];
  final Map<String, List<String>> sportEquipmentMap = {
    //
    'Cricket': [
      'Bat',
      'Stumps',
      'Cricket Ball',
      'Pads',
      'Helmet',
      'Tennis Ball'
    ],
    'Football': ['Football', 'Goal Posts', 'Cones'],
    'Basketball': ['Basketball', 'Hoops'],
    'Volleyball': ['Volleyball', 'Net'],
    'Tennis': ['Tennis Racket', 'Tennis Ball'],
    'Badminton': ['Badminton Racket', 'Shuttlecock'],
  }; //

  // --- New Equipment Getter ---
  List<String> get selectedEquipment => equipmentData.entries
      .where((entry) => entry.value['isSelected'] == true)
      .map((entry) => entry.key)
      .toList();
  // --- End New Equipment Getter ---

  @override
  void initState() {
    super.initState();
    fetchCities();
    fetchSports();
    _initializeData();
  }

  // --- START Sentence Case Helper ---
  String _toSentenceCase(String text) {
    if (text.isEmpty) return text;
    final lower = text.toLowerCase().trim();
    if (lower.isEmpty) return lower;
    return lower[0].toUpperCase() + lower.substring(1);
  }
  // --- END Sentence Case Helper ---

  void _initializeData() {
    final data = widget.turfId!.data() as Map<String, dynamic>;

    setState(() {
      turfNameController.text = data['name'] ?? '';
      locationController.text = data['location'] ?? '';
      getDirectionController.text = data['get_direction'] ?? '';
      contactNumberController.text = data['contact_number'] ?? '';
      turfType = data['turf_type'] ?? '';
      turfSize = data['turf_size'] ?? '';
      descriptionController.text = data['turf_description'] ?? '';
      pricePerHourController.text = data['price_per_hour']?.toString() ?? '';
      selectedCity = data['city'] ?? '';
      // Ensure city is correctly formatted on load (if it wasn't saved correctly initially)
      selectedCity = _toSentenceCase(selectedCity!);

      selectedFacilities = List<String>.from(data['facilities'] ?? []);
      selectedDays = List<String>.from(data['turf_working_days'] ?? []);
      selectedSports = List<String>.from(data['turf_available_sports'] ?? []);
      ownerEmails = List<String>.from(data['owner_ids'] ?? []);
      managerEmails = List<String>.from(data['manager_ids'] ?? []);

      // Store original emails for comparison
      _originalOwnerEmails = List<String>.from(ownerEmails);
      _originalManagerEmails = List<String>.from(managerEmails);

      turfCode.text = data['turf_code'] ?? '';
      selectedHoliDays = List<String>.from(data['turf_holidays'] ?? []);

      // --- New Equipment Initialization Logic ---
      // 1. Get equipment details from Firebase
      final Map<String, dynamic> equipmentDetailsFromFb =
          Map<String, dynamic>.from(data['equipment_details'] ?? {});

      // 2. Populate 'equipmentData' with all possible equipment from *selected* sports
      for (final sport in selectedSports) {
        final mapKey = sportEquipmentMap.keys.firstWhere(
          (k) => k.toLowerCase() == sport.toLowerCase(),
          orElse: () => '',
        );
        if (mapKey.isNotEmpty) {
          for (var equipment in sportEquipmentMap[mapKey] ?? []) {
            if (!equipmentData.containsKey(equipment)) {
              equipmentData[equipment] = {
                'isSelected': false, // Default to not selected
                'imageUrl': null, // Default to no image
              };
            }
          }
        }
      }

      // 3. Overlay the data from Firebase
      for (var equipmentName in equipmentDetailsFromFb.keys) {
        final imageUrl = equipmentDetailsFromFb[equipmentName];

        // Mark as selected and store the remote image URL
        if (equipmentData.containsKey(equipmentName)) {
          // Equipment is part of a currently selected sport
          equipmentData[equipmentName]!['isSelected'] = true;
          equipmentData[equipmentName]!['imageUrl'] = imageUrl;
        } else {
          // Equipment might be "orphaned" (sport was removed) or custom.
          // Add it to the map so it's displayed.
          equipmentData[equipmentName] = {
            'isSelected': true,
            'imageUrl': imageUrl,
          };
        }
      }
      // --- End New Equipment Initialization Logic ---

      final availability =
          data['turf_availability'] as Map<String, dynamic>? ?? {};

      if (availability.isNotEmpty &&
          !['start_time', 'end_time'].contains(availability.keys.first)) {
        final firstDay = availability.keys.firstWhere(
          (key) =>
              availability[key] is Map &&
              availability[key]['start_time'] != null,
          orElse: () => '',
        );
        if (firstDay.isNotEmpty) {
          final dayData = availability[firstDay] as Map<String, dynamic>;
          startTime = parseTimeOfDay(dayData['start_time']?.toString() ?? '');
          endTime = parseTimeOfDay(dayData['end_time']?.toString() ?? '');
        }
      } else {
        startTime =
            parseTimeOfDay(availability['start_time']?.toString() ?? '');
        endTime = parseTimeOfDay(availability['end_time']?.toString() ?? '');
      }
      holiday = List.from(allDays);
      for (var day in selectedDays) {
        holiday.remove(day);
      }
    });
  }

  TimeOfDay? parseTimeOfDay(String timeString) {
    try {
      final timeParts = timeString.split(RegExp(r'[:APMapm]+'));
      int hour = int.parse(timeParts[0]);
      int minute = int.parse(timeParts[1]);

      bool isPM = timeString.toLowerCase().contains("pm");

      if (isPM && hour != 12) {
        hour += 12;
      } else if (!isPM && hour == 12) {
        hour = 0;
      }

      return TimeOfDay(hour: hour, minute: minute);
    } catch (e) {
      print("Error parsing time: $e");
      return null;
    }
  }

  Future<void> submitForm() async {
    if (!mounted) return;

    if (_formKey.currentState!.validate()) {
      _formKey.currentState!.save();

      if (startTime == null || endTime == null) {
        _scaffoldKey.currentState?.showSnackBar(
          const SnackBar(
              content: Text('Please select both start and end time')),
        );
        return;
      }

      // Prepare availability map for EACH selected day (new structure)
      Map<String, dynamic> availability = {};
      for (var day in selectedDays) {
        availability[day] = {
          'start_time': startTime!.format(context),
          'end_time': endTime!.format(context),
        };
      }

      // For holidays, set them as closed
      for (var holidayDay in selectedHoliDays) {
        availability[holidayDay] = {
          'start_time': 'Closed',
          'end_time': 'Closed',
        };
      }

      setState(() {
        _isLoading = true;
        _isUploading = true; // Start uploading
      });

      // --- New Equipment Submission Logic ---

      // Get the original equipment details from the widget
      final originalEquipmentDetails = Map<String, dynamic>.from((widget.turfId!
              .data() as Map<String, dynamic>)['equipment_details'] ??
          {});

      // This map will hold the final state of equipment to be saved
      Map<String, String?> finalEquipmentDetailsMap = {};

      // Get the list of equipment *currently* marked as 'isSelected'
      List<String> currentlySelectedEquipment =
          selectedEquipment; // Uses the getter

      for (String equipmentName in currentlySelectedEquipment) {
        String? finalImageUrl; // This will be the URL we save

        // Check if a *new* local image was picked for this item
        if (equipmentImagePaths.containsKey(equipmentName)) {
          // Yes, a new image was picked. Upload it.
          finalImageUrl = await _uploadEquipmentImage(equipmentName);

          if (finalImageUrl == null && mounted) {
            // Upload failed. Show a warning.
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                  content: Text(
                      'Failed to upload new image for $equipmentName. Reverting to old image if available.')),
            );
            // Revert to the original image URL
            finalImageUrl = originalEquipmentDetails[equipmentName] as String?;
          }
        } else {
          // No new image was picked. Keep the old URL.
          finalImageUrl = originalEquipmentDetails[equipmentName] as String?;
        }

        // Add to our final map
        finalEquipmentDetailsMap[equipmentName] = finalImageUrl;
      }

      if (!mounted) return;

      setState(() {
        _isUploading = false; // Done uploading
      });
      // --- End New Equipment Submission Logic ---

      // Apply Sentence Case to the selected city before saving
      final formattedCity = _toSentenceCase(selectedCity!);

      try {
        // FIRST: Process owners and managers (create accounts and send emails)
        await _processOwnersAndManagers();

        // THEN: Update the turf in database
        await _turfService.updateTurf(
          selectedHoliDays: selectedHoliDays,
          selectedDays: selectedDays,
          ownerIdd: ownerIdd.toString(),
          name: turfNameController.text,
          city: formattedCity, // Use formatted city name
          location: locationController.text,
          getDirection: getDirectionController.text,
          contactNumber: contactNumberController.text,
          pricePerHour: pricePerHourController.text,
          facilities: selectedFacilities,
          equipmentDetails: finalEquipmentDetailsMap,
          turfType: turfType.toString(),
          turfSize: turfSize.toString(),
          description: descriptionController.text,
          availability: availability, // Updated structure
          availableSports: selectedSports,
          turfCode: turfCode.text,
          ownerId: ownerEmails,
          managerid: managerEmails,
          turfId: widget.turfId!.id.toString(),
        );

        if (!mounted) return;

        _scaffoldKey.currentState?.showSnackBar(
          const SnackBar(
              content: Text(
                  '🎉 Turf updated successfully! Emails sent to newly added owners and managers.')),
        );

        await Future.delayed(const Duration(milliseconds: 500));
        if (mounted) Get.back();
      } catch (e) {
        if (!mounted) return;
        _scaffoldKey.currentState?.showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      } finally {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
        }
      }
    }
  }

  void _addOwnerEmail() {
    if (!mounted) return;

    var email = _ownerEmailController.text.trim();
    if (email.isEmpty) {
      _scaffoldKey.currentState?.showSnackBar(
        const SnackBar(content: Text('Please enter an email')),
      );
      return;
    }

    if (!RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$')
        .hasMatch(email)) {
      _scaffoldKey.currentState?.showSnackBar(
        const SnackBar(content: Text('Please enter a valid email address')),
      );
      return;
    }

    if (ownerEmails.contains(email)) {
      _scaffoldKey.currentState?.showSnackBar(
        const SnackBar(content: Text('Email already added')),
      );
      return;
    }

    // Simply add to the list without validation or email sending
    setState(() {
      ownerEmails.add(email);
      _ownerEmailController.clear();
    });

    _scaffoldKey.currentState?.showSnackBar(
      SnackBar(content: Text('✅ $email added to owner list')),
    );
  }

  void _addManagerEmail() {
    if (!mounted) return;

    var email = _managerEmailController.text.trim();
    if (email.isEmpty) {
      _scaffoldKey.currentState?.showSnackBar(
        const SnackBar(content: Text('Please enter an email')),
      );
      return;
    }

    if (!RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$')
        .hasMatch(email)) {
      _scaffoldKey.currentState?.showSnackBar(
        const SnackBar(content: Text('Please enter a valid email address')),
      );
      return;
    }

    if (managerEmails.contains(email)) {
      _scaffoldKey.currentState?.showSnackBar(
        const SnackBar(content: Text('Email already added')),
      );
      return;
    }

    // Simply add to the list without validation or email sending
    setState(() {
      managerEmails.add(email);
      _managerEmailController.clear();
    });

    _scaffoldKey.currentState?.showSnackBar(
      SnackBar(content: Text('✅ $email added to manager list')),
    );
  }

  Future<void> _processOwnersAndManagers() async {
    if (!mounted) return;

    print('📧 Processing NEW owners and managers...');

    // Find newly added owner emails (emails that are in current list but not in original)
    List<String> newOwnerEmails = ownerEmails
        .where((email) => !_originalOwnerEmails.contains(email))
        .toList();

    // Find newly added manager emails (emails that are in current list but not in original)
    List<String> newManagerEmails = managerEmails
        .where((email) => !_originalManagerEmails.contains(email))
        .toList();

    print('New owners: $newOwnerEmails');
    print('New managers: $newManagerEmails');

    // Process only NEW owner emails
    for (String email in newOwnerEmails) {
      try {
        await EmailService().createUserAndSendEmail(
          email: email,
          userType: 'Owner',
          turfName: turfNameController.text.trim(),
          turfCode: turfCode.text,
        );
        print('✅ New owner processed: $email');
      } catch (e) {
        print('❌ Error processing new owner $email: $e');
        // Continue processing other emails even if one fails
      }
    }

    // Process only NEW manager emails
    for (String email in newManagerEmails) {
      try {
        await EmailService().createUserAndSendEmail(
          email: email,
          userType: 'Manager',
          turfName: turfNameController.text.trim(),
          turfCode: turfCode.text,
        );
        print('✅ New manager processed: $email');
      } catch (e) {
        print('❌ Error processing new manager $email: $e');
        // Continue processing other emails even if one fails
      }
    }

    // Update success message based on whether any new emails were processed
    if (newOwnerEmails.isNotEmpty || newManagerEmails.isNotEmpty) {
      print('✅ All NEW owners and managers processed successfully');
    } else {
      print('ℹ️ No new owners or managers to process');
    }
  }

  Future<void> _selectTime(BuildContext context, bool isStart) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: isStart
          ? (startTime ?? TimeOfDay.now())
          : (endTime ?? TimeOfDay.now()),
    );

    if (picked != null && mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          setState(() {
            if (isStart) {
              startTime = picked;
            } else {
              endTime = picked;
            }
          });
        }
      });
    }
  }

  Future<void> fetchCities() async {
    try {
      DocumentSnapshot doc = await FirebaseFirestore.instance
          .collection('Company')
          .doc('city')
          .get();

      if (!mounted) return;
      setState(() {
        // Ensure cities are correctly formatted on load
        cities = List<String>.from(doc['citys'] ?? [])
            .map((c) => _toSentenceCase(c))
            .toList();
      });
    } catch (e) {
      if (!mounted) return;
      _scaffoldKey.currentState?.showSnackBar(
        SnackBar(content: Text('Error fetching cities: $e')),
      );
    }
  }

  Future<void> addCity(String cityName) async {
    // Apply Sentence Case to the city name
    final formattedCity = _toSentenceCase(cityName);

    try {
      DocumentReference docRef =
          FirebaseFirestore.instance.collection('Company').doc('city');

      DocumentSnapshot snapshot = await docRef.get();

      if (snapshot.exists) {
        List<dynamic> existingCities = snapshot['citys'] ?? [];

        // Check if the city (case-insensitively) already exists
        bool cityExists = existingCities
            .map((city) => city.toString().toLowerCase())
            .contains(formattedCity.toLowerCase());

        if (cityExists) {
          if (!mounted) return;
          _scaffoldKey.currentState?.showSnackBar(
            const SnackBar(content: Text("City already exists")),
          );
          return;
        }
      }

      await docRef.update({
        'citys':
            FieldValue.arrayUnion([formattedCity]), // Save capitalized name
      });

      if (!mounted) return;
      setState(() {
        cities.add(formattedCity);
      });

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      _scaffoldKey.currentState?.showSnackBar(
        SnackBar(content: Text('Error adding city: $e')),
      );
    }
  }

  void showAddCityDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(
            "Add City",
            style: CustomTextStyle.bodyLarge(context),
          ),
          content: TextField(
            controller: _cityController,
            decoration: const InputDecoration(hintText: "Enter city name"),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel"),
            ),
            TextButton(
              onPressed: () {
                if (_cityController.text.isNotEmpty) {
                  addCity(_cityController.text.trim());
                }
              },
              child: const Text("Add"),
            ),
          ],
        );
      },
    );
  }

  Future<void> fetchSports() async {
    try {
      DocumentSnapshot doc = await FirebaseFirestore.instance
          .collection('Company')
          .doc('Sports')
          .get();

      if (!mounted) return;
      setState(() {
        sports = List<String>.from(doc['sports'] ?? []);
      });
    } catch (e) {
      if (!mounted) return;
      _scaffoldKey.currentState?.showSnackBar(
        SnackBar(content: Text('Error fetching sports: $e')),
      );
    }
  }

  Future<void> addSport(String sportName) async {
    try {
      // Capitalize first letter, keep rest as entered
      sportName = sportName.trim();
      if (sportName.isEmpty) return;

      sportName = sportName[0].toUpperCase() + sportName.substring(1);

      DocumentReference docRef =
          FirebaseFirestore.instance.collection('Company').doc('Sports');

      DocumentSnapshot snapshot = await docRef.get();

      List<String> existingSports = [];
      if (snapshot.exists) {
        existingSports = List<String>.from(snapshot['sports'] ?? []);
      }

      bool sportExists = existingSports
          .map((sport) => sport.toLowerCase())
          .contains(sportName.toLowerCase());

      if (sportExists) {
        if (!mounted) return;
        _scaffoldKey.currentState?.showSnackBar(
          const SnackBar(content: Text("Sport already exists")),
        );
        return;
      }

      await docRef.set({
        'sports': FieldValue.arrayUnion([sportName]),
      }, SetOptions(merge: true));

      if (!mounted) return;
      setState(() {
        sports.add(sportName);
      });

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      _scaffoldKey.currentState?.showSnackBar(
        SnackBar(content: Text('Error adding sport: $e')),
      );
    }
  }

  Future<void> deleteSport(String sportName) async {
    try {
      DocumentReference docRef =
          FirebaseFirestore.instance.collection('Company').doc('Sports');

      await docRef.update({
        'sports': FieldValue.arrayRemove([sportName]),
      });

      if (!mounted) return;
      setState(() {
        sports.remove(sportName);
        selectedSports.remove(sportName);
        // Also trigger the logic to remove associated equipment
        removeSport(sportName);
      });

      _scaffoldKey.currentState?.showSnackBar(
        SnackBar(content: Text("$sportName removed successfully.")),
      );
    } catch (e) {
      if (!mounted) return;
      _scaffoldKey.currentState?.showSnackBar(
        SnackBar(content: Text('Error deleting sport: $e')),
      );
    }
  }

  void showAddSportDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(
            "Add Sport",
            style: CustomTextStyle.bodyLarge(context),
          ),
          content: TextField(
            controller: _sportController,
            decoration: const InputDecoration(hintText: "Enter sport name"),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel"),
            ),
            TextButton(
              onPressed: () {
                if (_sportController.text.isNotEmpty) {
                  addSport(_sportController.text.trim());
                }
              },
              child: const Text("Add"),
            ),
          ],
        );
      },
    );
  }

  // --- New Equipment Functions ---
  Future<void> _pickEquipmentImage(String equipmentName) async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        allowMultiple: false,
      );

      if (result != null && result.files.single.path != null) {
        setState(() {
          equipmentImagePaths[equipmentName] = result.files.single.path!;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error picking image: $e')),
        );
      }
    }
  }

  Future<String?> _uploadEquipmentImage(String equipmentName) async {
    if (!equipmentImagePaths.containsKey(equipmentName)) return null;

    try {
      // No need for setState(_isUploading) here, submitForm handles it
      File file = File(equipmentImagePaths[equipmentName]!);
      String fileName =
          'equipment/${DateTime.now().millisecondsSinceEpoch}_${path.basename(file.path)}';

      final ref = FirebaseStorage.instance.ref().child(fileName);
      await ref.putFile(file);

      String downloadUrl = await ref.getDownloadURL();
      return downloadUrl;
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error uploading image: $e')),
        );
      }
      return null;
    }
  }

  void selectSport(String? sport) {
    if (!mounted || sport == null) return;

    if (!selectedSports.contains(sport)) {
      setState(() {
        selectedSports.add(sport);

        final mapKey = sportEquipmentMap.keys.firstWhere(
          (k) => k.toLowerCase() == sport.toLowerCase(),
          orElse: () => '',
        );

        if (mapKey.isNotEmpty) {
          for (var equipment in sportEquipmentMap[mapKey] ?? []) {
            // *** Initialize in equipmentData if it doesn't exist ***
            if (!equipmentData.containsKey(equipment)) {
              equipmentData[equipment] = {
                'isSelected': false, // Default to not selected
                'imageUrl': null, // Default to no image
              };
            }
          }
        }
      });
    }
  }

  void removeSport(String sport) {
    if (!mounted) return;

    setState(() {
      selectedSports.remove(sport);

      final mapKey = sportEquipmentMap.keys.firstWhere(
        (k) => k.toLowerCase() == sport.toLowerCase(),
        orElse: () => '',
      );

      if (mapKey.isNotEmpty) {
        List<String> equipmentAssociatedWithSport =
            sportEquipmentMap[mapKey] ?? [];

        // *** Remove equipment ONLY IF it's not associated with ANY OTHER selected sport ***
        List<String> equipmentToRemoveFromData = [];
        for (var equipmentName in equipmentAssociatedWithSport) {
          bool neededByOtherSport = false;
          for (var otherSelectedSport in selectedSports) {
            final otherMapKey = sportEquipmentMap.keys.firstWhere(
              (k) => k.toLowerCase() == otherSelectedSport.toLowerCase(),
              orElse: () => '',
            );
            if (otherMapKey.isNotEmpty &&
                (sportEquipmentMap[otherMapKey] ?? [])
                    .contains(equipmentName)) {
              neededByOtherSport = true;
              break;
            }
          }
          if (!neededByOtherSport) {
            equipmentToRemoveFromData.add(equipmentName);
          }
        }

        // Now remove the ones no longer needed
        for (var equipmentName in equipmentToRemoveFromData) {
          equipmentData.remove(equipmentName);
          equipmentImagePaths.remove(equipmentName); // Also remove local path
        }
      }
    });
  }
  // --- End New Equipment Functions ---

  @override
  void dispose() {
    // Dispose all controllers
    turfNameController.dispose();
    locationController.dispose();
    getDirectionController.dispose();
    contactNumberController.dispose();
    descriptionController.dispose();
    pricePerHourController.dispose();
    _ownerEmailController.dispose();
    _managerEmailController.dispose();
    turfCode.dispose();
    _sportController.dispose();
    _cityController.dispose();

    // --- New: Clean up temporary image files ---
    for (var path in equipmentImagePaths.values) {
      try {
        File(path).delete();
      } catch (e) {
        debugPrint('Error deleting temp file: $e');
      }
    }
    // --- End new dispose logic ---

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final inputTextStyle =
        TextStyle(color: Theme.of(context).colorScheme.onSurface);

    return ScaffoldMessenger(
      key: _scaffoldKey,
      child: Scaffold(
        appBar: AppBar(
          leading: const BackButtonWidget(),
          title: Text(widget.turfId!.get("name")),
        ),
        body: _isLoading
            ? Center(
                child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  if (_isUploading) Text("Uploading images, please wait..."),
                ],
              ))
            : SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: SizedBox(
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            child: UpdateImageComponent(turfId: widget.turfId),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 20,
                            runSpacing: 20,
                            children: [
                              SizedBox(
                                width: 350,
                                child: TextFormField(
                                  style: inputTextStyle,
                                  autovalidateMode:
                                      AutovalidateMode.onUserInteraction,
                                  decoration: const InputDecoration(
                                      labelText: 'Turf Code'),
                                  controller: turfCode,
                                  enabled: false,
                                ),
                              ),
                              SizedBox(
                                width: 350,
                                child: TextFormField(
                                  autovalidateMode:
                                      AutovalidateMode.onUserInteraction,
                                  style: inputTextStyle,
                                  decoration: const InputDecoration(
                                      labelText: 'Turf Name'),
                                  controller: turfNameController,
                                  validator: (value) {
                                    if (value == null || value.isEmpty) {
                                      return 'Please enter turf name';
                                    }
                                    return null;
                                  },
                                ),
                              ),
                              SizedBox(
                                width: 350,
                                child: TextFormField(
                                  style: inputTextStyle,
                                  autovalidateMode:
                                      AutovalidateMode.onUserInteraction,
                                  decoration: const InputDecoration(
                                      labelText: 'District'),
                                  controller: locationController,
                                  validator: (value) {
                                    if (value == null || value.isEmpty) {
                                      return 'Please enter location';
                                    }
                                    return null;
                                  },
                                ),
                              ),
                              SizedBox(
                                width: 350,
                                child: TextFormField(
                                  style: inputTextStyle,
                                  autovalidateMode:
                                      AutovalidateMode.onUserInteraction,
                                  decoration: const InputDecoration(
                                      labelText: 'Location URL'),
                                  keyboardType: TextInputType.url,
                                  controller: getDirectionController,
                                ),
                              ),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  SizedBox(
                                    width:
                                        MediaQuery.sizeOf(context).width - 90,
                                    child: DropdownButtonFormField<String>(
                                      decoration: const InputDecoration(
                                        labelText: "Select City",
                                      ),
                                      initialValue: selectedCity,
                                      borderRadius: BorderRadius.circular(12),
                                      items: cities
                                          .map((city) => DropdownMenuItem(
                                                value: city,
                                                child: Text(
                                                  city,
                                                  style: CustomTextStyle
                                                          .bodyMedium(context)
                                                      .copyWith(
                                                          color:
                                                              Theme.of(context)
                                                                  .colorScheme
                                                                  .onSurface),
                                                ),
                                              ))
                                          .toList(),
                                      onChanged: (value) {
                                        setState(() {
                                          selectedCity = value;
                                        });
                                      },
                                      validator: (value) {
                                        if (value == null || value.isEmpty) {
                                          return 'Please select a city';
                                        }
                                        return null;
                                      },
                                    ),
                                  ),
                                  IconButton(
                                    onPressed: showAddCityDialog,
                                    icon: const Icon(Icons.add),
                                  ),
                                ],
                              ),
                              SizedBox(
                                width: 350,
                                child: TextFormField(
                                  style: inputTextStyle,
                                  autovalidateMode:
                                      AutovalidateMode.onUserInteraction,
                                  decoration: const InputDecoration(
                                      labelText: 'Contact Number'),
                                  keyboardType: TextInputType.phone,
                                  controller: contactNumberController,
                                  validator: (value) {
                                    if (value == null || value.isEmpty) {
                                      return 'Please enter contact number';
                                    }
                                    if (value.length < 10) {
                                      return 'Please enter a valid phone number';
                                    }
                                    return null;
                                  },
                                ),
                              ),
                              SizedBox(
                                width: 350,
                                child: TextFormField(
                                  style: inputTextStyle,
                                  autovalidateMode:
                                      AutovalidateMode.onUserInteraction,
                                  decoration: const InputDecoration(
                                      labelText: 'Price Per Hour'),
                                  keyboardType: TextInputType.number,
                                  controller: pricePerHourController,
                                  validator: (value) {
                                    if (value == null || value.isEmpty) {
                                      return 'Please enter price';
                                    }
                                    if (double.tryParse(value) == null) {
                                      return 'Please enter a valid number';
                                    }
                                    return null;
                                  },
                                ),
                              ),
                              SizedBox(
                                width: 350,
                                child: DropdownButtonFormField<String>(
                                  style: inputTextStyle,
                                  autovalidateMode:
                                      AutovalidateMode.onUserInteraction,
                                  decoration: const InputDecoration(
                                      labelText: 'Turf Type'),
                                  initialValue: turfType,
                                  items: ['Grass', 'Synthetic', 'Hybrid']
                                      .map((type) => DropdownMenuItem<String>(
                                          value: type, child: Text(type)))
                                      .toList(),
                                  onChanged: (value) {
                                    setState(() {
                                      turfType = value;
                                    });
                                  },
                                  validator: (value) {
                                    if (value == null || value.isEmpty) {
                                      return 'Please select turf type';
                                    }
                                    return null;
                                  },
                                ),
                              ),
                              SizedBox(
                                width: 350,
                                child: DropdownButtonFormField(
                                  style: inputTextStyle,
                                  autovalidateMode:
                                      AutovalidateMode.onUserInteraction,
                                  decoration: const InputDecoration(
                                      labelText: 'Turf Size'),
                                  initialValue: turfSize,
                                  items: ['5-a-side', '7-a-side', '11-a-side']
                                      .map((size) => DropdownMenuItem(
                                          value: size, child: Text(size)))
                                      .toList(),
                                  onChanged: (value) {
                                    setState(() {
                                      turfSize = value;
                                    });
                                  },
                                  validator: (value) {
                                    if (value == null || value.isEmpty) {
                                      return 'Please select turf size';
                                    }
                                    return null;
                                  },
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: DropdownButtonFormField<String>(
                                          style: inputTextStyle,
                                          decoration: const InputDecoration(
                                              labelText: "Select Sport"),
                                          initialValue: null,
                                          items: sports
                                              .map(
                                                (sport) => DropdownMenuItem(
                                                  value: sport,
                                                  child: Row(
                                                    mainAxisAlignment:
                                                        MainAxisAlignment
                                                            .spaceBetween,
                                                    children: [
                                                      Text(sport),
                                                      (selectedSports.contains(
                                                                  sport) ||
                                                              selectedSport ==
                                                                  sport)
                                                          ? const SizedBox
                                                              .shrink()
                                                          : IconButton(
                                                              icon: const Icon(
                                                                  Icons.delete,
                                                                  color: Colors
                                                                      .red),
                                                              onPressed: () =>
                                                                  deleteSport(
                                                                      sport),
                                                            ),
                                                    ],
                                                  ),
                                                ),
                                              )
                                              .toList(),
                                          onChanged: selectSport,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      IconButton(
                                        onPressed: showAddSportDialog,
                                        icon: const Icon(Icons.add),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 16),
                                  Wrap(
                                    spacing: 8.0,
                                    children: selectedSports
                                        .map(
                                          (sport) => Chip(
                                            label: Text(sport),
                                            onDeleted: () => removeSport(sport),
                                          ),
                                        )
                                        .toList(),
                                  ),
                                ],
                              ),
                              SizedBox(
                                width: 350,
                                child: TextFormField(
                                  style: inputTextStyle,
                                  autovalidateMode:
                                      AutovalidateMode.onUserInteraction,
                                  decoration: const InputDecoration(
                                      labelText: 'Description'),
                                  maxLines: 3,
                                  controller: descriptionController,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: 350,
                            child: TextFormField(
                              style: inputTextStyle,
                              controller: _ownerEmailController,
                              decoration: InputDecoration(
                                labelText: 'Owner Emails',
                                border: const OutlineInputBorder(),
                                suffixIcon: IconButton(
                                  icon: const Icon(Icons.add),
                                  onPressed: _addOwnerEmail,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                          Wrap(
                            spacing: 10.0,
                            runSpacing: 10.0,
                            children: ownerEmails.map((email) {
                              return Chip(
                                label: Text(email),
                                onDeleted: () {
                                  setState(() {
                                    ownerEmails.remove(email);
                                  });
                                },
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: 350,
                            child: TextFormField(
                              style: inputTextStyle,
                              controller: _managerEmailController,
                              decoration: InputDecoration(
                                labelText: 'Manager Emails',
                                border: const OutlineInputBorder(),
                                suffixIcon: IconButton(
                                  icon: const Icon(Icons.add),
                                  onPressed: _addManagerEmail,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                          Wrap(
                            spacing: 10.0,
                            runSpacing: 10.0,
                            children: managerEmails.map((email) {
                              return Chip(
                                label: Text(email),
                                onDeleted: () {
                                  setState(() {
                                    managerEmails.remove(email);
                                  });
                                },
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Facilities',
                            style: CustomTextStyle.labelLarge(context).copyWith(
                              fontWeight: FontWeight.w500,
                              fontSize: 20,
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                          ),
                          Wrap(
                            spacing: 8,
                            children: availableFacilities.map((facility) {
                              return ChoiceChip(
                                label: Text(facility),
                                selected: selectedFacilities.contains(facility),
                                onSelected: (selected) {
                                  setState(() {
                                    if (selected) {
                                      selectedFacilities.add(facility);
                                    } else {
                                      selectedFacilities.remove(facility);
                                    }
                                  });
                                },
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Equipment',
                            style: CustomTextStyle.labelLarge(context).copyWith(
                              fontWeight: FontWeight.w500,
                              fontSize: 20,
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                          ),

                          // --- New Equipment UI ---
                          const SizedBox(height: 12),
                          if (selectedSports.isNotEmpty)
                            Builder(builder: (context) {
                              // Derive the list of equipment relevant to currently selected sports
                              Set<String> equipmentForSelectedSports = {};
                              for (var sport in selectedSports) {
                                final mapKey =
                                    sportEquipmentMap.keys.firstWhere(
                                  (k) => k.toLowerCase() == sport.toLowerCase(),
                                  orElse: () => '',
                                );
                                if (mapKey.isNotEmpty) {
                                  equipmentForSelectedSports
                                      .addAll(sportEquipmentMap[mapKey] ?? []);
                                }
                              }
                              // Initialize missing entries in equipmentData
                              for (var eqName in equipmentForSelectedSports) {
                                if (!equipmentData.containsKey(eqName)) {
                                  equipmentData[eqName] = {
                                    'isSelected': false,
                                    'imageUrl': null
                                  };
                                }
                              }

                              if (equipmentForSelectedSports.isEmpty) {
                                return Padding(
                                  padding: const EdgeInsets.only(left: 8.0),
                                  child: Text(
                                    "No specific equipment listed for selected sport(s).",
                                    style: CustomTextStyle.bodyMedium(context)
                                        .copyWith(fontStyle: FontStyle.italic),
                                  ),
                                );
                              }

                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: equipmentForSelectedSports
                                        .map((equipment) {
                                      // Iterate over relevant equipment
                                      final data = equipmentData[
                                          equipment]!; // Should exist now
                                      final localImagePath =
                                          equipmentImagePaths[equipment];
                                      final remoteImageUrl = data['imageUrl']
                                          as String?; // Get remote URL
                                      final bool isSelected =
                                          data['isSelected'] ?? false;

                                      return Card(
                                        elevation: isSelected ? 3 : 1,
                                        shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(12),
                                            side: BorderSide(
                                              color: isSelected
                                                  ? Theme.of(context)
                                                      .colorScheme
                                                      .primary
                                                  : Colors.grey
                                                      .withOpacity(0.3),
                                              width: isSelected ? 2 : 1,
                                            )),
                                        child: InkWell(
                                          onTap: () {
                                            setState(() {
                                              equipmentData[equipment]![
                                                  'isSelected'] = !isSelected;
                                            });
                                          },
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          child: Container(
                                            width: 110,
                                            padding: const EdgeInsets.all(8),
                                            child: Column(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Stack(
                                                  alignment:
                                                      Alignment.bottomRight,
                                                  children: [
                                                    Container(
                                                      width: 60,
                                                      height: 60,
                                                      decoration: BoxDecoration(
                                                        color: Theme.of(context)
                                                            .colorScheme
                                                            .surfaceContainerHighest,
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(8),
                                                        image: localImagePath !=
                                                                null
                                                            ? DecorationImage(
                                                                // 1. Show local file
                                                                image: FileImage(
                                                                    File(
                                                                        localImagePath)),
                                                                fit: BoxFit
                                                                    .cover,
                                                              )
                                                            : remoteImageUrl !=
                                                                    null
                                                                ? DecorationImage(
                                                                    // 2. Show remote file
                                                                    image: NetworkImage(
                                                                        remoteImageUrl),
                                                                    fit: BoxFit
                                                                        .cover,
                                                                  )
                                                                : null, // 3. No image
                                                      ),
                                                      child: localImagePath ==
                                                                  null &&
                                                              remoteImageUrl ==
                                                                  null
                                                          ? Icon(
                                                              // 3. Show placeholder
                                                              FluentIcons
                                                                  .toolbox_20_regular,
                                                              size: 30,
                                                              color: Theme.of(
                                                                      context)
                                                                  .colorScheme
                                                                  .onSurfaceVariant,
                                                            )
                                                          : null,
                                                    ),
                                                    InkWell(
                                                      onTap: () =>
                                                          _pickEquipmentImage(
                                                              equipment),
                                                      child: CircleAvatar(
                                                        radius: 12,
                                                        backgroundColor: Theme
                                                                .of(context)
                                                            .colorScheme
                                                            .primaryContainer,
                                                        child: Icon(
                                                            Icons.camera_alt,
                                                            size: 14,
                                                            color: Theme.of(
                                                                    context)
                                                                .colorScheme
                                                                .onPrimaryContainer),
                                                      ),
                                                    )
                                                  ],
                                                ),
                                                const SizedBox(height: 6),
                                                Text(
                                                  equipment,
                                                  style:
                                                      CustomTextStyle.bodySmall(
                                                              context)
                                                          .copyWith(
                                                    fontWeight: FontWeight.w500,
                                                    color: Theme.of(context)
                                                        .colorScheme
                                                        .onSurface,
                                                  ),
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  textAlign: TextAlign.center,
                                                ),
                                                Checkbox(
                                                  value: isSelected,
                                                  visualDensity:
                                                      VisualDensity.compact,
                                                  onChanged: (bool? value) {
                                                    setState(() {
                                                      equipmentData[equipment]![
                                                              'isSelected'] =
                                                          value ?? false;
                                                    });
                                                  },
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                  if (_isUploading)
                                    const Padding(
                                      padding: EdgeInsets.only(top: 12.0),
                                      child: LinearProgressIndicator(),
                                    ),
                                ],
                              );
                            })
                          else
                            const Padding(
                              padding: EdgeInsets.only(top: 8.0, left: 8.0),
                              child: Text(
                                "Select a sport first to manage its equipment.",
                                style: TextStyle(
                                    fontStyle: FontStyle.italic,
                                    color: Colors.grey),
                              ),
                            ),
                          // --- End New Equipment UI ---

                          const SizedBox(height: 10),
                          Text(
                            'Days of Operation',
                            style: CustomTextStyle.labelLarge(context).copyWith(
                              fontWeight: FontWeight.w500,
                              fontSize: 20,
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 10.0,
                            runSpacing: 10.0,
                            children: allDays.map((day) {
                              return ChoiceChip(
                                label: Text(day),
                                selected: selectedDays.contains(day),
                                onSelected: (selected) {
                                  setState(() {
                                    if (selected) {
                                      selectedDays.add(day);
                                      holiday.remove(day);
                                    } else {
                                      selectedDays.remove(day);
                                      if (!holiday.contains(day)) {
                                        int index = allDays.indexOf(day);
                                        holiday.insert(index, day);
                                      }
                                    }
                                  });
                                },
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Holidays',
                            style: CustomTextStyle.labelLarge(context).copyWith(
                              fontWeight: FontWeight.w500,
                              fontSize: 20,
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 10),
                          holiday.isNotEmpty
                              ? Wrap(
                                  spacing: 10.0,
                                  runSpacing: 10.0,
                                  children: holiday.map((day) {
                                    return ChoiceChip(
                                      label: Text(day),
                                      selected: selectedHoliDays.contains(day),
                                      onSelected: (selected) {
                                        setState(() {
                                          if (selected) {
                                            selectedHoliDays.add(day);
                                            selectedDays.remove(day);
                                          } else {
                                            selectedHoliDays.remove(day);
                                          }
                                        });
                                      },
                                    );
                                  }).toList(),
                                )
                              : Padding(
                                  padding: const EdgeInsets.only(left: 15),
                                  child: Text(
                                    "All days are working days",
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface,
                                    ),
                                  ),
                                ),
                          const SizedBox(height: 10),
                          Text(
                            'Operating Hours (Same for all selected days)',
                            style: CustomTextStyle.labelLarge(context).copyWith(
                              fontWeight: FontWeight.w500,
                              fontSize: 20,
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 10.0,
                            runSpacing: 10.0,
                            children: [
                              SizedBox(
                                width: 350,
                                child: ListTile(
                                  onTap: () => _selectTime(context, true),
                                  title: Text(startTime == null
                                      ? 'Select Start Time'
                                      : 'Start Time: ${startTime!.format(context)}'),
                                  trailing: const Icon(Icons.access_time),
                                ),
                              ),
                              const SizedBox(width: 10),
                              SizedBox(
                                width: 350,
                                child: ListTile(
                                  onTap: () => _selectTime(context, false),
                                  title: Text(endTime == null
                                      ? 'Select End Time'
                                      : 'End Time: ${endTime!.format(context)}'),
                                  trailing: const Icon(Icons.access_time),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          GradientButton(
                            onPressed: _isLoading ? null : submitForm,
                            widget: _isLoading
                                ? const CircularProgressIndicator(
                                    color: Colors.white)
                                : const Text('Update Turf'),
                          ),
                          const SizedBox(height: 20),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}
