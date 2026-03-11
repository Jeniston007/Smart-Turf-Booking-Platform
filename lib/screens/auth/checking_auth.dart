import 'package:turf/components/loading_progress_indicator.dart';
import 'package:turf/screens/owner/home_screen.dart';
import 'package:turf/screens/user/home_u/user_main_screen.dart';
import 'package:turf/screens/user/location_getting/service_handler/location_getting_service.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';

class CheckingAuth extends StatefulWidget {
  const CheckingAuth({super.key});

  @override
  State<CheckingAuth> createState() => _CheckingAuthState();
}

class _CheckingAuthState extends State<CheckingAuth> {
  bool _isChecking = true;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _checkAuthAndNavigate();
  }

  Future<void> _checkAuthAndNavigate() async {
    try {
      debugPrint('🔍 Checking authentication status...');

      // Wait a bit for Firebase to initialize
      await Future.delayed(const Duration(milliseconds: 500));

      final User? user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        debugPrint('❌ No user found, redirecting to onboarding...');
        Get.offAllNamed('/onboarding');
        return;
      }

      debugPrint('✅ User authenticated: ${user.uid}');
      debugPrint('📧 User email: ${user.email}');

      // Get user data from Firestore
      final DocumentSnapshot userDoc = await FirebaseFirestore.instance
          .collection('Users')
          .doc(user.uid)
          .get();

      if (!userDoc.exists) {
        debugPrint('❌ User document not found in Firestore');
        // Create a basic user document
        await FirebaseFirestore.instance.collection('Users').doc(user.uid).set({
          'email': user.email,
          'uid': user.uid,
          'user_type': 'User',
          'created_at': FieldValue.serverTimestamp(),
          'name': user.displayName ?? '',
          'profile_pic_Url': user.photoURL ?? '',
          'city': '',
          'dob': '',
          'contact_number': '',
          'gender': '',
          'supercoin': 1000,
        });

        debugPrint('✅ Created new user document');

        // After creating user, check if city is needed
        _checkUserCityAndNavigate(user.uid, 'User');
        return;
      }

      final Map<String, dynamic> userData =
          userDoc.data() as Map<String, dynamic>;
      final String role = userData['user_type'] ?? 'User';
      final String userCity = userData['city'] ?? '';

      debugPrint('🎯 User role: $role');
      debugPrint('🏙️ User city: $userCity');

      _checkUserCityAndNavigate(user.uid, role, userCity: userCity);
    } catch (e) {
      debugPrint('❌ Error in auth check: $e');
      setState(() {
        _hasError = true;
        _isChecking = false;
      });

      // Show error and redirect to onboarding after delay
      Future.delayed(const Duration(seconds: 2), () {
        Get.offAllNamed('/onboarding');
      });
    }
  }

  void _checkUserCityAndNavigate(String userId, String role,
      {String userCity = ''}) {
    if (role == 'User' && userCity.isEmpty) {
      debugPrint(
          '📍 User needs to select city, showing city selection screen...');
      // Navigate to city selection screen
      Get.offAll(() => SearchCityScreen(
            userId: userId,
            onCitySelected: (selectedCity) {
              debugPrint('🏙️ City selected: $selectedCity');
              // Navigate to user main screen after city selection
              Get.offAll(() => const UserMainScreen());
            },
          ));
    } else {
      _navigateBasedOnRole(role, userId);
    }
  }

  void _navigateBasedOnRole(String role, String userId) {
    debugPrint('🔄 Navigating based on role: $role');

    switch (role) {
      case 'Admin':
        Get.offAllNamed('/adminmainscreen');
        break;
      case 'Owner':
        Get.offAll(() => HomeScreen(userId: userId));
        break;
      case 'User':
        Get.offAllNamed('/usermainscreen');
        break;
      case 'Manager':
        Get.offAllNamed('/managermainscreen'); // Make sure this route exists
        break;
      case 'Turf Manager':
        Get.offAllNamed(
            '/turfmanagerhomescreen'); // Make sure this route exists
        break;
      case 'turf Manager':
        Get.offAllNamed(
            '/turfmanagerhomescreen'); // Make sure this route exists
        break;
      default:
        debugPrint('❌ Unknown role: $role, redirecting to user screen');
        Get.offAllNamed('/usermainscreen');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF3D0064),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(
              color: Colors.white,
            ),
            const SizedBox(height: 20),
            Text(
              _hasError ? 'Something went wrong' : 'Checking authentication...',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontFamily: 'Poppins',
              ),
            ),
            if (_hasError) ...[
              const SizedBox(height: 10),
              const Text(
                'Redirecting to home...',
                style: TextStyle(
                  color: Colors.white54,
                  fontSize: 14,
                  fontFamily: 'Poppins',
                ),
              ),
            ]
          ],
        ),
      ),
    );
  }
}

class SearchCityScreen extends StatefulWidget {
  final String userId;
  final Function(String) onCitySelected;

  const SearchCityScreen({
    super.key,
    required this.userId,
    required this.onCitySelected,
  });

  @override
  State<SearchCityScreen> createState() => _SearchCityScreenState();
}

class _SearchCityScreenState extends State<SearchCityScreen> {
  TextEditingController searchController = TextEditingController();
  List<String> allCities = [];
  List<String> filteredCities = [];
  bool _isLoading = true;
  bool _gpsisLoading = false;

  @override
  void initState() {
    super.initState();
    fetchCities();
  }

  Future<void> fetchCities() async {
    try {
      DocumentSnapshot snapshot = await FirebaseFirestore.instance
          .collection('Company')
          .doc('city')
          .get();

      if (snapshot.exists) {
        List<dynamic> cities = snapshot['citys'] ?? [];
        setState(() {
          allCities = cities.map((city) => city.toString()).toList();
          filteredCities = List.from(allCities);
          _isLoading = false;
        });
      } else {
        setState(() {
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint("Error fetching cities: $e");
      setState(() {
        _isLoading = false;
      });
    }
  }

  void filterCities(String query) {
    setState(() {
      filteredCities = allCities
          .where((city) => city.toLowerCase().contains(query.toLowerCase()))
          .toList();
    });
  }

  Future<void> fetchDistrict() async {
    debugPrint("Fetching district...");
    setState(() {
      _gpsisLoading = true;
    });

    try {
      LocationPermission permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          _showLocationPermissionDialog();
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        _showLocationPermissionDialog();
        return;
      }

      final locationService = GPSLocationService();
      final String? district =
          await locationService.getUserDistrictFromGPS(context);

      if (district != null) {
        // Update user's city in Firestore
        await FirebaseFirestore.instance
            .collection('Users')
            .doc(widget.userId)
            .update({'city': district});

        debugPrint("Location updated to: $district");
        widget.onCitySelected(district);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Unable to fetch current location'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      debugPrint("Error fetching district: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() {
        _gpsisLoading = false;
      });
    }
  }

  void _showLocationPermissionDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Location Permission Required"),
        content: const Text(
            "Please enable location permission in app settings to use your current location."),
        actions: [
          TextButton(
            onPressed: () {
              Geolocator.openAppSettings();
              Navigator.pop(ctx);
            },
            child: const Text("Open Settings"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Cancel"),
          ),
        ],
      ),
    );
  }

  Future<void> _selectCity(String city) async {
    try {
      // Update user's city in Firestore
      await FirebaseFirestore.instance
          .collection('Users')
          .doc(widget.userId)
          .update({'city': city});

      debugPrint("City selected and updated: $city");
      widget.onCitySelected(city);
    } catch (e) {
      debugPrint("Error updating city: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Error updating location'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: Theme.of(context).colorScheme.surface,
        body: const Center(child: LoadingProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
        title: Text(
          'Enter Your Location',
          style: CustomTextStyle.bodyLarge(context).copyWith(
            fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
      ),
      body: _gpsisLoading
          ? const Center(child: LoadingProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Search Field
                      SizedBox(
                        height: 42,
                        child: TextField(
                          controller: searchController,
                          onChanged: filterCities,
                          style: CustomTextStyle.bodyMedium(context).copyWith(
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                          decoration: InputDecoration(
                            fillColor:
                                Theme.of(context).colorScheme.surfaceContainer,
                            filled: true,
                            hintText: 'Search for location',
                            prefixIcon: Icon(
                              Icons.search_rounded,
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(24.0),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16.0),

                      // Current Location Option
                      Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Column(
                          children: [
                            GestureDetector(
                              onTap: fetchDistrict,
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.location_on_rounded,
                                    color:
                                        Theme.of(context).colorScheme.onSurface,
                                  ),
                                  const SizedBox(width: 12),
                                  Text(
                                    'Use Current Location',
                                    style: CustomTextStyle.bodyMedium(context)
                                        .copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),
                            Divider(
                              color: Theme.of(context)
                                  .colorScheme
                                  .surfaceContainer,
                              thickness: 1.5,
                            ),
                            const SizedBox(height: 16),

                            // Available Cities Header
                            Row(
                              children: [
                                Expanded(
                                  child: Divider(
                                    thickness: 1.5,
                                    color: Theme.of(context)
                                        .colorScheme
                                        .surfaceContainer,
                                  ),
                                ),
                                Padding(
                                  padding:
                                      const EdgeInsets.symmetric(horizontal: 8),
                                  child: Text(
                                    'Available Cities',
                                    style: CustomTextStyle.bodyMedium(context)
                                        .copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: Divider(
                                    thickness: 1.5,
                                    color: Theme.of(context)
                                        .colorScheme
                                        .surfaceContainer,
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

                // Cities List
                Expanded(
                  child: ListView.builder(
                    physics: const BouncingScrollPhysics(),
                    itemCount: filteredCities.length,
                    itemBuilder: (context, index) {
                      return ListTile(
                        leading: Icon(
                          FluentIcons.location_12_filled,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                        title: Text(
                          filteredCities[index],
                          style: CustomTextStyle.bodyLarge(context).copyWith(
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                        onTap: () => _selectCity(filteredCities[index]),
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }
}
