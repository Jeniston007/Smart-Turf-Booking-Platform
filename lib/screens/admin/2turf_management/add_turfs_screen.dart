// ignore_for_file: avoid_print, use_build_context_synchronously

import 'dart:io';
import 'dart:math';
import 'package:turf/components/image_component.dart';
import 'package:turf/firebase/firebase_service.dart';
import 'package:turf/screens/services/email_service.dart';
import 'package:turf/services/ola_maps_service.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:path/path.dart' as path;
import 'package:turf/theme/gradiant_elevated_button.dart';
import 'package:turf/widgets/back_button.dart';
import 'package:turf/widgets/location_picker_widget.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class AddTurfScreen extends StatefulWidget {
  const AddTurfScreen({super.key});

  @override
  State<AddTurfScreen> createState() => _AddTurfScreenState();
}

class _AddTurfScreenState extends State<AddTurfScreen> {
  final _formKey = GlobalKey<FormState>();
  final _scaffoldKey = GlobalKey<ScaffoldMessengerState>();
  final TurfDataReferance _turfService = TurfDataReferance();
  final ScrollController _scrollController = ScrollController();
  final OlaMapsService _olaMapsService = OlaMapsService();

  // Text Editing Controllers
  final TextEditingController _turfNameController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();
  final TextEditingController _getDirectionController = TextEditingController();
  final TextEditingController _contactNumberController =
      TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _pricePerHourController = TextEditingController();
  final TextEditingController _sportController = TextEditingController();
  final TextEditingController _cityController = TextEditingController();
  final TextEditingController _ownerEmailController = TextEditingController();
  final TextEditingController _managerEmailController = TextEditingController();

  String? turfName,
      location,
      contactNumber,
      turfType,
      turfSize,
      description,
      getDirection;
  double? pricePerHour;
  TimeOfDay? startTime, endTime;
  List<String> selectedFacilities = [];
  List<String> selectedDays = [];
  List<String> selectedHoliDays = [];
  List<String> imageUrls = [];
  List<String> ownerEmails = [];
  List<String> managerEmails = [];
  String? turfCode;
  String? selectedCity;
  List<String> cities = [];
  List<String> sports = [];
  List<String> selectedSports = [];
  // Equipment related state

  final Map<String, Map<String, dynamic>> equipmentData =
      {}; // {equipmentName: {imageUrl: 'url', isSelected: bool}}
  final Map<String, String> equipmentImagePaths =
      {}; // {equipmentName: localImagePath}

  bool _isUploading = false;
  String? selectedSport;
  String _newFacility = '';

  // Location coordinates
  double? _latitude;
  double? _longitude;

  bool _isLoading = false;
  bool _isAddingOwnerEmail = false;
  bool _isAddingManagerEmail = false;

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
  };

  List<String> get selectedEquipment => equipmentData.entries
      .where((entry) => entry.value['isSelected'] == true)
      .map((entry) => entry.key)
      .toList();

  void generateTurfCode() {
    final random = Random();
    final randomString = List.generate(4, (index) => random.nextInt(10)).join();
    turfCode = 'TURF-$randomString';
  }

  @override
  void initState() {
    super.initState();
    generateTurfCode();
    fetchCities();
    fetchSports();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _sportController.dispose();
    _cityController.dispose();
    _ownerEmailController.dispose();
    _managerEmailController.dispose();
    _turfNameController.dispose();
    _locationController.dispose();
    _getDirectionController.dispose();
    _contactNumberController.dispose();
    _descriptionController.dispose();
    _pricePerHourController.dispose();
    // Clean up temporary image files
    for (var path in equipmentImagePaths.values) {
      try {
        File(path).delete();
      } catch (e) {
        debugPrint('Error deleting temp file: $e');
      }
    }
    super.dispose();
  }

// Add this widget to your AddTurfScreen
  Widget _buildTestEmailButton() {
    return ElevatedButton.icon(
      icon: const Icon(Icons.email),
      label: const Text('Test Email Service'),
      onPressed: () async {
        setState(() {
          _isLoading = true;
        });

        try {
          final result = await EmailService().testConnection();
          if (result) {
            _scaffoldKey.currentState?.showSnackBar(
              const SnackBar(
                content: Text('✅ Email service is working correctly!'),
                backgroundColor: Colors.green,
              ),
            );
          } else {
            _scaffoldKey.currentState?.showSnackBar(
              const SnackBar(
                content: Text('❌ Email service failed. Check configuration.'),
                backgroundColor: Colors.red,
              ),
            );
          }
        } catch (e) {
          _scaffoldKey.currentState?.showSnackBar(
            SnackBar(
              content: Text('Error testing email: $e'),
              backgroundColor: Colors.red,
            ),
          );
        } finally {
          setState(() {
            _isLoading = false;
          });
        }
      },
    );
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

  /// Extract coordinates from Google Maps URL when pasted
  Future<void> _extractCoordinatesFromMapsLink(String url) async {
    if (url.isEmpty || !url.contains('maps')) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      // Extract coordinates from URL (now async to handle redirects)
      final coords =
          await _olaMapsService.extractCoordinatesFromGoogleMapsUrl(url);

      if (coords != null) {
        setState(() {
          _latitude = coords['lat'];
          _longitude = coords['lng'];
        });

        // If location is empty, reverse geocode to get address
        if (_locationController.text.isEmpty &&
            _latitude != null &&
            _longitude != null) {
          final address =
              await _olaMapsService.reverseGeocode(_latitude!, _longitude!);
          if (address != null) {
            setState(() {
              _locationController.text = address;
            });
          }
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                  '✓ Coordinates extracted: ${_latitude?.toStringAsFixed(6)}, ${_longitude?.toStringAsFixed(6)}'),
              backgroundColor: Colors.green,
              duration: const Duration(seconds: 3),
            ),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                  '⚠️ Could not extract coordinates from this link. Please try pasting the full Google Maps URL.'),
              backgroundColor: Colors.orange,
              duration: Duration(seconds: 3),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  // --- START Sentence Case Helper ---
  String _toSentenceCase(String text) {
    if (text.isEmpty) return text;
    final lower = text.toLowerCase().trim();
    if (lower.isEmpty) return lower;
    return lower[0].toUpperCase() + lower.substring(1);
  }

  Future<void> _addOwnerEmail() async {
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

  Future<void> _addManagerEmail() async {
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

    print('📧 Processing owners and managers...');

    // Process all owner emails
    for (String email in ownerEmails) {
      try {
        await EmailService().createUserAndSendEmail(
          email: email,
          userType: 'Owner',
          turfName: _turfNameController.text.trim(),
          turfCode: turfCode!,
        );
        print('✅ Owner processed: $email');
      } catch (e) {
        print('❌ Error processing owner $email: $e');
        // Continue processing other emails even if one fails
      }
    }

    // Process all manager emails
    for (String email in managerEmails) {
      try {
        await EmailService().createUserAndSendEmail(
          email: email,
          userType: 'Manager',
          turfName: _turfNameController.text.trim(),
          turfCode: turfCode!,
        );
        print('✅ Manager processed: $email');
      } catch (e) {
        print('❌ Error processing manager $email: $e');
        // Continue processing other emails even if one fails
      }
    }

    print('✅ All owners and managers processed successfully');
  }

  void submitForm(
      dynamic scaffoldKey,
      dynamic formKey,
      dynamic pricePerHourController,
      dynamic getDirectionController,
      dynamic turfNameController,
      dynamic descriptionController,
      dynamic locationController,
      dynamic contactNumberController) async {
    if (!mounted) return;

    // FIRST: Validate form fields (this triggers all validator functions)
    if (!formKey.currentState!.validate()) {
      scaffoldKey.currentState?.showSnackBar(
        const SnackBar(
          content: Text('Please fill all the details in the form'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    // THEN: Save form state
    formKey.currentState!.save();

    // NOW: Check for additional required fields not covered by validators
    List<String> missingFields = [];

    // Check turf images
    if (imageUrls.isEmpty) {
      missingFields.add('Turf Images');
    }

    // Check sports
    if (selectedSports.isEmpty) {
      missingFields.add('Available Sports (at least one)');
    }

    // Check owner emails
    if (ownerEmails.isEmpty) {
      missingFields.add('Owner Email (at least one)');
    }

    // Check schedule
    if (selectedDays.isEmpty && selectedHoliDays.length != 7) {
      missingFields.add('Working Days (at least one)');
    }

    // Check operating hours
    if (startTime == null || endTime == null) {
      missingFields.add('Operating Hours (Start & End Time)');
    }

    // Show specific missing fields
    if (missingFields.isNotEmpty) {
      scaffoldKey.currentState?.showSnackBar(
        SnackBar(
          content: Text('Missing: ${missingFields.join(", ")}'),
          backgroundColor: Colors.orange,
          duration: const Duration(seconds: 4),
        ),
      );
      return;
    }

    // Proceed with form submission
    setState(() {
      _isLoading = true;
      _isUploading = true;
    });

    Map<String, String?> equipmentDetailsMap = {};
    List<String> currentlySelectedEquipment = selectedEquipment;

    for (String equipmentName in currentlySelectedEquipment) {
      String? uploadedUrl;
      if (equipmentImagePaths.containsKey(equipmentName)) {
        uploadedUrl = await _uploadEquipmentImage(equipmentName);
        if (uploadedUrl == null && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Failed to upload image for $equipmentName. Skipping image.',
              ),
            ),
          );
        }
      }
      equipmentDetailsMap[equipmentName] = uploadedUrl;
    }

    if (!mounted) return;

    setState(() {
      _isUploading = false;
    });

    // Prepare availability map
    Map<String, dynamic> availability = {};
    for (var day in selectedDays) {
      availability[day] = {
        'starttime': startTime!.format(context),
        'endtime': endTime!.format(context),
      };
    }

    for (var holidayDay in selectedHoliDays) {
      availability[holidayDay] = {
        'starttime': 'Closed',
        'endtime': 'Closed',
      };
    }

    setState(() {
      _isLoading = true;
    });

    final formattedCity = _toSentenceCase(selectedCity!);

    try {
      // Process owners and managers
      await _processOwnersAndManagers();

      // Add turf to database
      await _turfService.addTurf(
        name: turfNameController.text.trim(),
        city: formattedCity,
        location: locationController.text.trim(),
        getDirection: getDirectionController.text.trim(),
        contactNumber: contactNumberController.text.trim(),
        pricePerHour: pricePerHourController.text.trim(),
        facilities: selectedFacilities,
        equipmentDetails: equipmentDetailsMap,
        turfType: turfType!,
        turfSize: turfSize!,
        description: descriptionController.text.trim(),
        availability: availability,
        availableSports: selectedSports,
        selectedImages: imageUrls,
        turfCode: turfCode!,
        ownerIds: ownerEmails,
        managerids: managerEmails,
        selectedDays: selectedDays,
        selectedHoliDays: selectedHoliDays,
        latitude: _latitude,
        longitude: _longitude,
      );

      if (!mounted) return;

      scaffoldKey.currentState?.showSnackBar(
        const SnackBar(
          content: Text(
            'Turf added successfully! Emails sent to all owners and managers.',
          ),
        ),
      );

      await Future.delayed(const Duration(milliseconds: 800));

      if (mounted) {
        Get.back();
      }
    } catch (e) {
      if (!mounted) return;

      scaffoldKey.currentState?.showSnackBar(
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

  Future<void> fetchCities() async {
    try {
      DocumentSnapshot doc = await FirebaseFirestore.instance
          .collection('Company')
          .doc('city')
          .get();

      if (!mounted) return;
      setState(() {
        // Cities should already be capitalized if added correctly,
        // but we ensure it for safety on load.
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
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setState) {
            return AlertDialog(
              title: Text(
                "Add City",
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              content: SizedBox(
                height: 300,
                width: 300,
                child: Column(
                  children: [
                    TextField(
                      controller: _cityController,
                      decoration:
                          const InputDecoration(hintText: "Enter city name"),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Expanded(
                      child: ListView.builder(
                        itemBuilder: (context, index) {
                          return ListTile(
                            title: Text(cities[index]),
                            trailing: IconButton(
                              onPressed: () {
                                deleteCity(cities[index]);
                                Navigator.pop(context);
                                setState(() {});
                              },
                              icon: Icon(
                                Icons.delete,
                                color: Theme.of(context).colorScheme.error,
                              ),
                            ),
                          );
                        },
                        itemCount: cities.length,
                      ),
                    ),
                  ],
                ),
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
                      _cityController.clear();
                      setState(() {});
                    }
                  },
                  child: const Text("Add"),
                ),
              ],
            );
          },
        );
      },
    );
  }

  deleteCity(String cityName) async {
    try {
      DocumentReference docRef =
          FirebaseFirestore.instance.collection('Company').doc('city');

      await docRef.update({
        'citys': FieldValue.arrayRemove([cityName]),
      });

      if (!mounted) return;
      setState(() {
        cities.remove(cityName);
        if (selectedCity == cityName) {
          selectedCity = null;
        }
      });

      _scaffoldKey.currentState?.showSnackBar(
        SnackBar(content: Text("$cityName removed")),
      );
    } catch (e) {
      if (!mounted) return;
      _scaffoldKey.currentState?.showSnackBar(
        SnackBar(content: Text('Error deleting city: $e')),
      );
    }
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
      });

      _scaffoldKey.currentState?.showSnackBar(
        SnackBar(content: Text("$sportName removed")),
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
      setState(() => _isUploading = true);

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
    } finally {
      if (mounted) {
        setState(() => _isUploading = false);
      }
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
                // 'imageUrl': null, // We don't store the final URL here anymore
                'isSelected': false, // Default to not selected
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

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16.0),
      child: Text(
        title,
        style: CustomTextStyle.headlineSmall(context).copyWith(
          color: Theme.of(context).colorScheme.primary,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildInputField({
    required String label,
    required TextEditingController controller,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
    bool enabled = true,
    int? maxLines,
    Widget? suffixIcon,
    Function(String)? onChanged,
  }) {
    return Container(
      width: 350,
      margin: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        style: TextStyle(
            color: Theme.of(context).brightness == Brightness.dark
                ? Colors.white
                : null,
            fontSize: 16),
        autovalidateMode: AutovalidateMode.onUserInteraction,
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          filled: true,
          fillColor: Theme.of(context).colorScheme.surface,
          suffixIcon: suffixIcon,
        ),
        keyboardType: keyboardType,
        validator: validator,
        enabled: enabled,
        maxLines: maxLines,
        onChanged: onChanged,
      ),
    );
  }

  Widget _buildDropdownField({
    required String label,
    required List<String> items,
    required String? value,
    required Function(String?) onChanged,
    String? Function(String?)? validator,
  }) {
    return Container(
      width: 350,
      margin: const EdgeInsets.only(bottom: 16),
      child: DropdownButtonFormField<String>(
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          filled: true,
          fillColor: Theme.of(context).colorScheme.surface,
        ),
        initialValue: value,
        items: items.map((item) {
          return DropdownMenuItem(
            value: item,
            child: Text(
              item,
              style: TextStyle(
                  color: Theme.of(context).brightness == Brightness.dark
                      ? Colors.white
                      : null,
                  fontSize: 16),
            ),
          );
        }).toList(),
        onChanged: onChanged,
        validator: validator,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ScaffoldMessenger(
      key: _scaffoldKey,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Add New Turf'),
          leading: const BackButtonWidget(),
          centerTitle: true,
          elevation: 0,
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                controller: _scrollController,
                padding: const EdgeInsets.all(20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildSectionTitle('Turf Images'),
                      Center(
                        child: ImageComponent(
                          onImagesPicked: (List<String> imageUrls) {
                            setState(() {
                              this.imageUrls = imageUrls;
                            });
                          },
                        ),
                      ),
                      const SizedBox(height: 20),
                      _buildSectionTitle('Basic Information'),
                      Wrap(
                        spacing: 20,
                        runSpacing: 16,
                        children: [
                          _buildInputField(
                            label: 'Turf Code',
                            controller: TextEditingController(text: turfCode),
                            validator: (value) => value == null || value.isEmpty
                                ? 'Required field'
                                : null,
                            enabled: false,
                          ),
                          _buildInputField(
                            label: 'Turf Name',
                            controller: _turfNameController,
                            validator: (value) => value == null || value.isEmpty
                                ? 'Please enter turf name'
                                : null,
                          ),
                          _buildInputField(
                            label: 'Location',
                            controller: _locationController,
                            validator: (value) => value == null || value.isEmpty
                                ? 'Please enter location'
                                : null,
                            suffixIcon: IconButton(
                              icon: const Icon(Icons.my_location,
                                  color: Colors.blue),
                              tooltip:
                                  'Geocode this address to get coordinates',
                              onPressed: _isLoading
                                  ? null
                                  : () async {
                                      if (_locationController.text
                                          .trim()
                                          .isEmpty) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                                'Please enter an address first'),
                                            backgroundColor: Colors.orange,
                                          ),
                                        );
                                        return;
                                      }

                                      setState(() {
                                        _isLoading = true;
                                      });

                                      try {
                                        final coords = await _olaMapsService
                                            .geocodeAddress(
                                          _locationController.text.trim(),
                                        );

                                        if (coords != null) {
                                          setState(() {
                                            _latitude = coords['lat'];
                                            _longitude = coords['lng'];
                                          });

                                          if (mounted) {
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(
                                              SnackBar(
                                                content: Text(
                                                  '✓ Coordinates found: ${_latitude?.toStringAsFixed(6)}, ${_longitude?.toStringAsFixed(6)}',
                                                ),
                                                backgroundColor: Colors.green,
                                                duration:
                                                    const Duration(seconds: 3),
                                              ),
                                            );
                                          }
                                        } else {
                                          if (mounted) {
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(
                                              const SnackBar(
                                                content: Text(
                                                  '⚠️ Could not find coordinates for this address. Try using GPS or Google Maps link.',
                                                ),
                                                backgroundColor: Colors.orange,
                                                duration: Duration(seconds: 3),
                                              ),
                                            );
                                          }
                                        }
                                      } catch (e) {
                                        if (mounted) {
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            SnackBar(
                                              content: Text('Error: $e'),
                                              backgroundColor: Colors.red,
                                            ),
                                          );
                                        }
                                      } finally {
                                        setState(() {
                                          _isLoading = false;
                                        });
                                      }
                                    },
                            ),
                          ),
                          const SizedBox(height: 16),
                          // Location Picker Widget
                          LocationPickerWidget(
                            initialAddress: _locationController.text,
                            initialLat: _latitude,
                            initialLng: _longitude,
                            onLocationSelected: (lat, lng, address) {
                              setState(() {
                                _latitude = lat;
                                _longitude = lng;
                                _locationController.text = address;
                              });
                            },
                          ),
                          const SizedBox(height: 16),
                          _buildInputField(
                            label: 'Get Direction (URL)',
                            controller: _getDirectionController,
                            validator: (value) => value == null || value.isEmpty
                                ? 'Please enter direction URL'
                                : null,
                            keyboardType: TextInputType.url,
                            suffixIcon: IconButton(
                              icon:
                                  const Icon(Icons.search, color: Colors.blue),
                              tooltip:
                                  'Extract coordinates from Google Maps link',
                              onPressed: () {
                                if (_getDirectionController.text.isNotEmpty) {
                                  _extractCoordinatesFromMapsLink(
                                      _getDirectionController.text);
                                }
                              },
                            ),
                            onChanged: (value) {
                              // Auto-detect and extract if it's a Google Maps URL
                              if (value.contains('maps.google') ||
                                  value.contains('maps.app.goo.gl') ||
                                  value.contains('goo.gl/maps')) {
                                _extractCoordinatesFromMapsLink(value);
                              }
                            },
                          ),
                          Row(
                            children: [
                              Expanded(
                                child: _buildDropdownField(
                                  label: "Select City",
                                  items: cities,
                                  value: selectedCity,
                                  onChanged: (value) {
                                    setState(() {
                                      selectedCity = value;
                                    });
                                  },
                                  validator: (value) => value == null
                                      ? 'Please select a city'
                                      : null,
                                ),
                              ),
                              IconButton(
                                onPressed: showAddCityDialog,
                                icon: Icon(Icons.add,
                                    color:
                                        Theme.of(context).colorScheme.primary),
                                tooltip: "Add City",
                              ),
                            ],
                          ),
                          _buildInputField(
                            label: 'Contact Number',
                            controller: _contactNumberController,
                            validator: (value) => value == null || value.isEmpty
                                ? 'Please enter contact number'
                                : null,
                            keyboardType: TextInputType.phone,
                          ),
                          _buildInputField(
                            label: 'Price Per Hour (\$)',
                            controller: _pricePerHourController,
                            validator: (value) =>
                                value == null || double.tryParse(value) == null
                                    ? 'Enter a valid price'
                                    : null,
                            keyboardType: TextInputType.number,
                          ),
                          _buildDropdownField(
                            label: 'Turf Type',
                            items: ['Grass', 'Synthetic', 'Hybrid'],
                            value: turfType,
                            onChanged: (value) => turfType = value,
                          ),
                          _buildDropdownField(
                            label: 'Turf Size',
                            items: ['5-a-side', '7-a-side', '11-a-side'],
                            value: turfSize,
                            onChanged: (value) => turfSize = value,
                            validator: (value) => value == null
                                ? 'Please select turf size'
                                : null,
                          ),
                        ],
                      ),
                      _buildSectionTitle('Available Sports'),
                      Row(
                        children: [
                          Expanded(
                            child: _buildDropdownField(
                              label: "Select Sport",
                              items: sports,
                              value: null,
                              onChanged: selectSport,
                            ),
                          ),
                          IconButton(
                            onPressed: showAddSportDialog,
                            icon: Icon(Icons.add,
                                color: Theme.of(context).colorScheme.primary),
                            tooltip: "Add Sport",
                          ),
                        ],
                      ),
                      if (selectedSports.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          children: selectedSports.map((sport) {
                            return Chip(
                              label: Text(sport),
                              deleteIcon: const Icon(Icons.close, size: 16),
                              onDeleted: () => removeSport(sport),
                              backgroundColor: Theme.of(context)
                                  .colorScheme
                                  .primaryContainer,
                            );
                          }).toList(),
                        ),
                      ],
                      const SizedBox(
                        height: 10,
                      ),
                      _buildInputField(
                        label: 'Description',
                        controller: _descriptionController,
                        validator: (value) => value == null || value.isEmpty
                            ? 'Please enter description'
                            : null,
                        maxLines: 3,
                      ),
                      _buildSectionTitle('Owner Emails'),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _ownerEmailController,
                              keyboardType: TextInputType.emailAddress,
                              style: TextStyle(
                                  color: Theme.of(context).brightness ==
                                          Brightness.dark
                                      ? Colors.white
                                      : null,
                                  fontSize: 16),
                              decoration: InputDecoration(
                                hintText: 'Enter owner email',
                                hintStyle: TextStyle(
                                    color: Theme.of(context).brightness ==
                                            Brightness.dark
                                        ? Colors.white70
                                        : null,
                                    fontSize: 16),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                filled: true,
                                fillColor:
                                    Theme.of(context).colorScheme.surface,
                              ),
                            ),
                          ),
                          _isAddingOwnerEmail
                              ? const Padding(
                                  padding: EdgeInsets.all(8.0),
                                  child: SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2),
                                  ),
                                )
                              : IconButton(
                                  icon: Icon(Icons.add,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .primary),
                                  onPressed: _addOwnerEmail,
                                ),
                        ],
                      ),
                      if (ownerEmails.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          children: ownerEmails.map((email) {
                            return Chip(
                              label: Text(email),
                              deleteIcon: const Icon(Icons.close, size: 16),
                              onDeleted: () {
                                setState(() {
                                  ownerEmails.remove(email);
                                });
                              },
                              backgroundColor: Theme.of(context)
                                  .colorScheme
                                  .secondaryContainer,
                            );
                          }).toList(),
                        ),
                      ],
                      _buildSectionTitle('Manager Emails'),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _managerEmailController,
                              keyboardType: TextInputType.emailAddress,
                              style: TextStyle(
                                  color: Theme.of(context).brightness ==
                                          Brightness.dark
                                      ? Colors.white
                                      : null,
                                  fontSize: 16),
                              decoration: InputDecoration(
                                hintText: 'Enter manager email',
                                hintStyle: TextStyle(
                                    color: Theme.of(context).brightness ==
                                            Brightness.dark
                                        ? Colors.white70
                                        : null,
                                    fontSize: 16),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                filled: true,
                                fillColor:
                                    Theme.of(context).colorScheme.surface,
                              ),
                            ),
                          ),
                          _isAddingManagerEmail
                              ? const Padding(
                                  padding: EdgeInsets.all(8.0),
                                  child: SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2),
                                  ),
                                )
                              : IconButton(
                                  icon: Icon(Icons.add,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .primary),
                                  onPressed: _addManagerEmail,
                                ),
                        ],
                      ),
                      if (managerEmails.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          children: managerEmails.map((email) {
                            return Chip(
                              label: Text(email),
                              deleteIcon: const Icon(Icons.close, size: 16),
                              onDeleted: () {
                                setState(() {
                                  managerEmails.remove(email);
                                });
                              },
                              backgroundColor: Theme.of(context)
                                  .colorScheme
                                  .tertiaryContainer,
                            );
                          }).toList(),
                        ),
                      ],
                      _buildSectionTitle('Facilities'),
                      // Custom facility input
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: TextEditingController(),
                              onChanged: (value) {
                                _newFacility = value.trim();
                              },
                              onFieldSubmitted: (value) {
                                if (_newFacility.isNotEmpty) {
                                  setState(() {
                                    if (!availableFacilities
                                        .contains(_newFacility)) {
                                      availableFacilities.add(_newFacility);
                                    }
                                    if (!selectedFacilities
                                        .contains(_newFacility)) {
                                      selectedFacilities.add(_newFacility);
                                    }
                                    _newFacility = '';
                                  });
                                }
                              },
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.onSurface,
                                fontSize: 16,
                              ),
                              decoration: InputDecoration(
                                hintText: 'Add custom facility',
                                hintStyle: TextStyle(
                                  color: Theme.of(context).hintColor,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                filled: true,
                                fillColor:
                                    Theme.of(context).colorScheme.surface,
                                contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 12),
                                enabledBorder: OutlineInputBorder(
                                  borderSide: BorderSide(
                                    color: Theme.of(context).dividerColor,
                                    width: 1.0,
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderSide: BorderSide(
                                    color:
                                        Theme.of(context).colorScheme.primary,
                                    width: 2.0,
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton(
                            icon: const Icon(Icons.add),
                            onPressed: () {
                              if (_newFacility.isNotEmpty) {
                                setState(() {
                                  if (!availableFacilities
                                      .contains(_newFacility)) {
                                    availableFacilities.add(_newFacility);
                                  }
                                  if (!selectedFacilities
                                      .contains(_newFacility)) {
                                    selectedFacilities.add(_newFacility);
                                  }
                                  _newFacility = '';
                                  // Clear the text field
                                  FocusScope.of(context).unfocus();
                                });
                              } else {
                                // Show a message if the field is empty
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content:
                                        Text('Please enter a facility name'),
                                    duration: Duration(seconds: 2),
                                  ),
                                );
                              }
                            },
                            tooltip: 'Add facility',
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      // Facilities chips
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: availableFacilities.map((facility) {
                          return FilterChip(
                            label: Text(facility),
                            selected: selectedFacilities.contains(facility),
                            onSelected: (selected) {
                              setState(() {
                                selected
                                    ? selectedFacilities.add(facility)
                                    : selectedFacilities.remove(facility);
                              });
                            },
                            selectedColor:
                                Theme.of(context).colorScheme.primary,
                            checkmarkColor: Colors.white,
                            deleteIcon: availableFacilities.length > 3
                                ? const Icon(Icons.close, size: 16)
                                : null,
                            onDeleted: availableFacilities.length > 3
                                ? () {
                                    setState(() {
                                      availableFacilities.remove(facility);
                                      selectedFacilities.remove(facility);
                                    });
                                  }
                                : null,
                          );
                        }).toList(),
                      ),
                      _buildSectionTitle('Equipment'),
                      if (selectedSports
                          .isNotEmpty) // Show only if sports are selected
                        Builder(// Use Builder to get fresh context if needed
                            builder: (context) {
                          // Derive the list of equipment relevant to currently selected sports
                          Set<String> equipmentForSelectedSports = {};
                          for (var sport in selectedSports) {
                            final mapKey = sportEquipmentMap.keys.firstWhere(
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
                              equipmentData[eqName] = {'isSelected': false};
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
                                children:
                                    equipmentForSelectedSports.map((equipment) {
                                  // Iterate over relevant equipment
                                  final data = equipmentData[
                                      equipment]!; // Should exist now
                                  final localImagePath =
                                      equipmentImagePaths[equipment];
                                  final bool isSelected =
                                      data['isSelected'] ?? false;

                                  return Card(
                                    elevation: isSelected
                                        ? 3
                                        : 1, // Highlight selected
                                    shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        side: BorderSide(
                                          color: isSelected
                                              ? Theme.of(context)
                                                  .colorScheme
                                                  .primary
                                              : Colors.grey.withOpacity(0.3),
                                          width: isSelected ? 2 : 1,
                                        )),
                                    child: InkWell(
                                      onTap: () {
                                        setState(() {
                                          equipmentData[equipment]![
                                              'isSelected'] = !isSelected;
                                        });
                                      },
                                      borderRadius: BorderRadius.circular(12),
                                      child: Container(
                                        width: 110, // Adjust width as needed
                                        padding: const EdgeInsets.all(8),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            // Equipment Image Preview or Picker Icon
                                            Stack(
                                              alignment: Alignment.bottomRight,
                                              children: [
                                                Container(
                                                  width:
                                                      60, // Smaller image preview
                                                  height: 60,
                                                  decoration: BoxDecoration(
                                                    color: Theme.of(context)
                                                        .colorScheme
                                                        .surfaceContainerHighest,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            8),
                                                    image: localImagePath !=
                                                            null
                                                        ? DecorationImage(
                                                            image: FileImage(File(
                                                                localImagePath)),
                                                            fit: BoxFit.cover,
                                                          )
                                                        : null, // No image initially or after removal
                                                  ),
                                                  // Show icon if no image selected
                                                  child: localImagePath == null
                                                      ? Icon(
                                                          FluentIcons
                                                              .toolbox_20_regular,
                                                          size: 30,
                                                          color: Theme.of(
                                                                  context)
                                                              .colorScheme
                                                              .onSurfaceVariant)
                                                      : null,
                                                ),
                                                // Camera Icon to pick/change image
                                                InkWell(
                                                  onTap: () =>
                                                      _pickEquipmentImage(
                                                          equipment),
                                                  child: CircleAvatar(
                                                    radius: 12,
                                                    backgroundColor:
                                                        Theme.of(context)
                                                            .colorScheme
                                                            .primaryContainer,
                                                    child: Icon(
                                                        Icons.camera_alt,
                                                        size: 14,
                                                        color: Theme.of(context)
                                                            .colorScheme
                                                            .onPrimaryContainer),
                                                  ),
                                                )
                                              ],
                                            ),
                                            const SizedBox(height: 6),
                                            // Equipment Name
                                            Text(
                                              equipment,
                                              style: CustomTextStyle.bodySmall(
                                                      context)
                                                  .copyWith(
                                                fontWeight: FontWeight.w500,
                                                color: Theme.of(context)
                                                    .colorScheme
                                                    .onSurface,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              textAlign: TextAlign.center,
                                            ),
                                            // Checkbox for selection
                                            Checkbox(
                                              value: isSelected,
                                              visualDensity: VisualDensity
                                                  .compact, // Make checkbox smaller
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
                      else // Show message if no sports are selected
                        Padding(
                          padding: const EdgeInsets.only(left: 8.0),
                          child: Text(
                            "Select a sport first to manage its equipment.",
                            style: CustomTextStyle.bodyMedium(context).copyWith(
                                fontStyle: FontStyle.italic,
                                color: Theme.of(context).hintColor),
                          ),
                        ),
                      _buildSectionTitle('Schedule'),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: allDays.map((day) {
                          return FilterChip(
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
                      _buildSectionTitle('Holidays'),
                      holiday.isNotEmpty
                          ? Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: holiday.map((day) {
                                return FilterChip(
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
                              padding: const EdgeInsets.only(left: 8.0),
                              child: Text(
                                "All days are working days",
                                style: CustomTextStyle.bodyMedium(context)
                                    .copyWith(fontStyle: FontStyle.italic),
                              ),
                            ),
                      _buildSectionTitle('Operating Hours'),
                      Text(
                        'Same time will be applied to all selected working days',
                        style: CustomTextStyle.bodySmall(context).copyWith(
                          color: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withAlpha(25),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 20,
                        runSpacing: 16,
                        children: [
                          SizedBox(
                            width: 350,
                            child: Card(
                              elevation: 2,
                              child: ListTile(
                                leading: const Icon(Icons.access_time),
                                title: Text(startTime == null
                                    ? 'Select Start Time'
                                    : 'Start: ${startTime!.format(context)}'),
                                onTap: () => _selectTime(context, true),
                                tileColor:
                                    Theme.of(context).colorScheme.surface,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                          SizedBox(
                            width: 350,
                            child: Card(
                              elevation: 2,
                              child: ListTile(
                                leading: const Icon(Icons.access_time),
                                title: Text(endTime == null
                                    ? 'Select End Time'
                                    : 'End: ${endTime!.format(context)}'),
                                onTap: () => _selectTime(context, false),
                                tileColor:
                                    Theme.of(context).colorScheme.surface,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 32),
                      Center(
                        child: GradientButton(
                          onPressed: _isLoading
                              ? null
                              : () => submitForm(
                                    _scaffoldKey,
                                    _formKey,
                                    _pricePerHourController,
                                    _getDirectionController,
                                    _turfNameController,
                                    _descriptionController,
                                    _locationController,
                                    _contactNumberController,
                                  ),
                          widget: _isLoading
                              ? const CircularProgressIndicator(
                                  color: Colors.white)
                              : const Text('Add Turf',
                                  style: TextStyle(fontSize: 16)),
                          width: 200,
                          height: 50,
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}
