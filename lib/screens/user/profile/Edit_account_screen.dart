import 'dart:io';
import 'dart:ui';
import 'package:turf/components/loading_progress_indicator.dart';
import 'package:turf/components/network_check/network_status_helper.dart';
import 'package:turf/components/network_check/network_widget.dart';
import 'package:turf/widgets/loading_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

class UserEditAccountScreen extends StatefulWidget {
  const UserEditAccountScreen({super.key});

  @override
  State<UserEditAccountScreen> createState() => _UserEditAccountScreenState();
}

class _UserEditAccountScreenState extends State<UserEditAccountScreen> {
  Map<String, dynamic>? userData;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  List<String> genderOptions = ["Male", "Female", "Other"];
  List<String> sportsOptions = [
    "Cricket",
    "Football",
    "Basketball",
    "Tennis",
    "Badminton",
    "Hockey",
    "Volleyball",
    "Other"
  ];
  String? selectedGender;
  String? selectedSport;

  bool isEditing = false;
  bool isLoading = false;

  final TextEditingController contactController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController nameController = TextEditingController();
  final TextEditingController usernameController = TextEditingController();
  final TextEditingController dateController = TextEditingController();
  File? _profileImage;
  String? userDocId;
  String? _profileImageUrl;

  @override
  void initState() {
    super.initState();
    fetchUserData();
    _loadUserProfile();
    if (genderOptions.isNotEmpty) {
      selectedGender = genderOptions.first;
    }
    if (sportsOptions.isNotEmpty) {
      selectedSport = sportsOptions.first;
    }
  }

  void fetchUserData() async {
    User? user = _auth.currentUser;
    if (user != null) {
      var querySnapshot = await _firestore
          .collection('Users')
          .where('uid', isEqualTo: user.uid)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        setState(() {
          userData = querySnapshot.docs.first.data();
          contactController.text = userData!['contact_number'] ?? '';
          emailController.text = userData!['email'] ?? '';
          nameController.text = userData!['name'] ?? '';
          usernameController.text = userData!['username'] ?? '';
          dateController.text = userData!['dob'] ?? '';
          selectedGender = userData!['gender'] ?? '';
          selectedSport = userData!['fav_sport'] ?? '';
        });
      }
    }
  }

  void updateUserData() async {
    setState(() {
      isLoading = true;
    });

    User? user = _auth.currentUser;
    if (user != null) {
      var querySnapshot = await _firestore
          .collection('Users')
          .where('uid', isEqualTo: user.uid)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        await _saveUserProfile();
        await _firestore
            .collection('Users')
            .doc(querySnapshot.docs.first.id)
            .update({
          'name': nameController.text,
          'username': usernameController.text,
          'contact_number': contactController.text,
          'email': emailController.text,
          'dob': dateController.text.trim(),
          'gender': selectedGender,
          'fav_sport': selectedSport,
          'updated_at': Timestamp.now(),
        });

        setState(() {
          isEditing = false;
          isLoading = false;
        });
        Get.back();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Account updated successfully!')),
        );
      }
    }
  }

  Future<void> _loadUserProfile() async {
    final currentUser = _auth.currentUser;
    if (currentUser != null) {
      final querySnapshot = await FirebaseFirestore.instance
          .collection('Users')
          .where('uid', isEqualTo: currentUser.uid)
          .limit(1)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        setState(() {
          userDocId = querySnapshot.docs.first.id;
          _profileImageUrl = querySnapshot.docs.first['profile_pic_Url'];
        });
      }
    }
  }

  Future<void> _pickImage() async {
    final ImagePicker picker = ImagePicker();
    final XFile? pickedFile =
        await picker.pickImage(source: ImageSource.gallery);

    if (pickedFile != null) {
      setState(() {
        _profileImage = File(pickedFile.path);
      });
      await _saveUserProfile();
    }
  }

  Future<void> _saveUserProfile() async {
    try {
      final firestore = FirebaseFirestore.instance;
      final currentUser = _auth.currentUser;
      String? imageUrl;

      if (_profileImage != null) {
        debugPrint('📸 Starting profile image upload...');
        final storageRef = FirebaseStorage.instance.ref().child(
            'profile_pictures/${currentUser?.uid ?? DateTime.now().millisecondsSinceEpoch}');
        final uploadTask = storageRef.putFile(_profileImage!);
        final taskSnapshot = await uploadTask.whenComplete(() {});
        imageUrl = await taskSnapshot.ref.getDownloadURL();
        debugPrint('✅ Image uploaded successfully: $imageUrl');
      }

      if (currentUser != null && imageUrl != null) {
        final querySnapshot = await firestore
            .collection('Users')
            .where('uid', isEqualTo: currentUser.uid)
            .limit(1)
            .get();

        if (querySnapshot.docs.isNotEmpty) {
          debugPrint('💾 Updating Firestore with profile_pic_Url...');
          await firestore
              .collection('Users')
              .doc(querySnapshot.docs.first.id)
              .update({'profile_pic_Url': imageUrl});
          debugPrint('✅ Firestore updated successfully!');

          setState(() {
            _profileImageUrl = imageUrl;
            _profileImage = null;
            userDocId = querySnapshot.docs.first.id;
          });

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                  content: Text('Profile picture updated successfully!'),
                  backgroundColor: Colors.green),
            );
          }
        } else {
          debugPrint('⚠️ No user document found for uid: ${currentUser.uid}');
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                  content: Text('User profile not found'),
                  backgroundColor: Colors.orange),
            );
          }
        }
      } else if (_profileImage != null && imageUrl == null) {
        debugPrint('❌ Failed to get image URL after upload');
      }
    } catch (e) {
      debugPrint('❌ Error saving profile: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Error updating profile picture: $e'),
              backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _selectDate(BuildContext context) async {
    DateTime? selectedDate = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(1980),
      lastDate: DateTime.now(),
    );

    if (selectedDate != null) {
      setState(() {
        dateController.text = DateFormat('dd, MMM yyyy').format(selectedDate);
      });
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
                  setState(() {});
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPageScreenUI(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    final topPadding = MediaQuery.of(context).padding.top;
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    final horizontalPadding = screenWidth * 0.05;
    final profileRadius = screenWidth * 0.19;
    final buttonHeight = screenHeight * 0.065;

    return isLoading
        ? const LoadingScreen()
        : Scaffold(
            backgroundColor: const Color.fromARGB(255, 1, 1, 1),
            body: Stack(
              children: [
                // Base solid dark background
                Container(
                  color: const Color.fromARGB(255, 1, 1, 1),
                ),
                // Gradient overlays on specific areas
                Positioned(
                  top: 40,
                  left: -150,
                  child: Container(
                    width: 800,
                    height: 800,
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        colors: [
                          const Color(0xFF972DDB).withOpacity(0.35),
                          const Color(0xFF972DDB).withOpacity(0.0),
                        ],
                      ),
                    ),
                  ),
                ),
                // Positioned(
                //   bottom: -150,
                //   right: -100,
                //   child: Container(
                //     width: 350,
                //     height: 350,
                //     decoration: BoxDecoration(
                //       gradient: RadialGradient(
                //         colors: [
                //           const Color(0xFF972DDB).withOpacity(0.25),
                //           const Color(0xFF972DDB).withOpacity(0.0),
                //         ],
                //       ),
                //     ),
                //   ),
                // ),
                // Main content
                SafeArea(
                  bottom: false,
                  child: Column(
                    children: [
                      // Custom AppBar
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: horizontalPadding,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: const Color(0xFF972DDB),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: IconButton(
                                icon: const Icon(Icons.arrow_back,
                                    color: Colors.white, size: 24),
                                onPressed: () => Navigator.pop(context),
                                padding: EdgeInsets.zero,
                              ),
                            ),
                            const Expanded(
                              child: Text(
                                'Edit Profile',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w600,
                                  fontFamily: 'Poppins',
                                ),
                              ),
                            ),
                            const SizedBox(width: 48),
                          ],
                        ),
                      ),

                      // Scrollable Content
                      Expanded(
                        child: userData == null
                            ? const Center(child: LoadingProgressIndicator())
                            : SingleChildScrollView(
                                physics: const BouncingScrollPhysics(),
                                child: Padding(
                                  padding: EdgeInsets.fromLTRB(
                                    horizontalPadding,
                                    16,
                                    horizontalPadding,
                                    bottomPadding + 100,
                                  ),
                                  child: Column(
                                    children: [
                                      // Profile Image Section
                                      Column(
                                        children: [
                                          Stack(
                                            children: [
                                              Container(
                                                decoration: BoxDecoration(
                                                  color: Colors.white
                                                      .withOpacity(0.05),
                                                  shape: BoxShape.circle,
                                                  border: Border.all(
                                                    color: Colors.white
                                                        .withOpacity(0.12),
                                                    width: 1.2,
                                                  ),
                                                  boxShadow: [
                                                    BoxShadow(
                                                      color: Colors.black
                                                          .withOpacity(0.15),
                                                      blurRadius: 20,
                                                      spreadRadius: 0,
                                                      offset:
                                                          const Offset(0, 8),
                                                    ),
                                                    BoxShadow(
                                                      color: Colors.white
                                                          .withOpacity(0.05),
                                                      blurRadius: 30,
                                                      spreadRadius: -5,
                                                      offset:
                                                          const Offset(0, -2),
                                                    ),
                                                  ],
                                                ),
                                                child: ClipRRect(
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          profileRadius),
                                                  child: BackdropFilter(
                                                    filter: ImageFilter.blur(
                                                        sigmaX: 15, sigmaY: 15),
                                                    child: Container(
                                                      decoration: BoxDecoration(
                                                        color: Colors.white
                                                            .withOpacity(0.05),
                                                        shape: BoxShape.circle,
                                                      ),
                                                      padding:
                                                          const EdgeInsets.all(
                                                              4),
                                                      child: CircleAvatar(
                                                        radius: profileRadius,
                                                        backgroundColor:
                                                            Colors.grey[800],
                                                        backgroundImage: _profileImage !=
                                                                null
                                                            ? FileImage(
                                                                _profileImage!)
                                                            : (_profileImageUrl !=
                                                                        null &&
                                                                    _profileImageUrl!
                                                                        .isNotEmpty)
                                                                ? NetworkImage(
                                                                        _profileImageUrl!)
                                                                    as ImageProvider
                                                                : null,
                                                        child: (_profileImage ==
                                                                    null &&
                                                                _profileImageUrl ==
                                                                    null)
                                                            ? Icon(Icons.person,
                                                                size:
                                                                    profileRadius *
                                                                        0.8,
                                                                color: Colors
                                                                    .white54)
                                                            : null,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          SizedBox(height: screenHeight * 0.02),
                                          ElevatedButton.icon(
                                            onPressed: _pickImage,
                                            icon: const Icon(
                                                FluentIcons.edit_24_filled,
                                                size: 18),
                                            label: const Text(
                                              'Edit Avatar',
                                              style: TextStyle(
                                                  fontFamily: 'Poppins',
                                                  fontSize: 15,
                                                  fontWeight: FontWeight.w600),
                                            ),
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor:
                                                  const Color(0xFFFDFDFD),
                                              foregroundColor:
                                                  const Color(0xFF7C3AED),
                                              padding: EdgeInsets.symmetric(
                                                horizontal: screenWidth * 0.06,
                                                vertical: 12,
                                              ),
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      SizedBox(height: screenHeight * 0.035),

                                      // Name and Fav Sports Row
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                _buildLabel('Name'),
                                                const SizedBox(height: 8),
                                                _buildTextField(
                                                  controller: nameController,
                                                  hintText: 'Enter your name',
                                                  suffixIcon:
                                                      Icons.person_outline,
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                _buildLabel('Fav Sports'),
                                                const SizedBox(height: 8),
                                                _buildSportsDropdownField(),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                      SizedBox(height: screenHeight * 0.025),

                                      // Username Field
                                      _buildLabel('Username'),
                                      const SizedBox(height: 8),
                                      _buildTextField(
                                        controller: usernameController,
                                        hintText: 'Enter your username',
                                        suffixIcon: FluentIcons.edit_24_regular,
                                      ),
                                      SizedBox(height: screenHeight * 0.025),

                                      // Phone Number Field
                                      _buildLabel('Phone number'),
                                      const SizedBox(height: 8),
                                      _buildTextField(
                                        controller: contactController,
                                        hintText: 'Enter your phone number',
                                        suffixIcon: FluentIcons.edit_24_regular,
                                        keyboardType: TextInputType.phone,
                                        inputFormatters: [
                                          FilteringTextInputFormatter
                                              .digitsOnly,
                                          LengthLimitingTextInputFormatter(10),
                                        ],
                                      ),
                                      SizedBox(height: screenHeight * 0.025),

                                      // Email Field
                                      _buildLabel('Email'),
                                      const SizedBox(height: 8),
                                      _buildTextField(
                                        controller: emailController,
                                        hintText: 'Enter your email',
                                        suffixIcon:
                                            FluentIcons.edit_off_24_filled,
                                        enabled: false,
                                      ),
                                      SizedBox(height: screenHeight * 0.025),

                                      // Gender and DOB Row
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                _buildLabel('Gender'),
                                                const SizedBox(height: 8),
                                                _buildGenderDropdownField(),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                _buildLabel('DOB'),
                                                const SizedBox(height: 8),
                                                _buildDateField(),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            // Fixed Bottom Button with SafeArea
            bottomNavigationBar: Container(
              decoration: BoxDecoration(
                color: const Color.fromARGB(255, 1, 1, 1),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.3),
                    blurRadius: 20,
                    offset: const Offset(0, -5),
                  ),
                ],
              ),
              child: SafeArea(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    16,
                    horizontalPadding,
                    16,
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    height: buttonHeight.clamp(52.0, 60.0),
                    child: ElevatedButton(
                      onPressed: updateUserData,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF8400D8),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 0,
                      ),
                      child: const Text(
                        'Update Profile',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          fontFamily: 'Poppins',
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
  }

  Widget _buildLabel(String text) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 16,
          fontWeight: FontWeight.w500,
          fontFamily: 'Poppins',
        ),
        textAlign: TextAlign.left,
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hintText,
    required IconData suffixIcon,
    bool enabled = true,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
  }) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: Colors.white.withOpacity(0.12),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.15),
                blurRadius: 20,
                spreadRadius: 0,
                offset: const Offset(0, 8),
              ),
              BoxShadow(
                color: Colors.white.withOpacity(0.05),
                blurRadius: 30,
                spreadRadius: -5,
                offset: const Offset(0, -2),
              ),
            ],
          ),
          child: TextField(
            controller: controller,
            enabled: enabled,
            keyboardType: keyboardType,
            inputFormatters: inputFormatters,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontFamily: 'Poppins',
            ),
            decoration: InputDecoration(
              hintText: hintText,
              hintStyle: TextStyle(
                color: Colors.grey[600],
                fontSize: 15,
                fontFamily: 'Poppins',
              ),
              suffixIcon: Container(
                margin: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  suffixIcon,
                  color: Colors.grey[400],
                  size: 20,
                ),
              ),
              border: InputBorder.none,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGenderDropdownField() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: Colors.white.withOpacity(0.12),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.15),
                blurRadius: 20,
                spreadRadius: 0,
                offset: const Offset(0, 8),
              ),
              BoxShadow(
                color: Colors.white.withOpacity(0.05),
                blurRadius: 30,
                spreadRadius: -5,
                offset: const Offset(0, -2),
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: DropdownButtonFormField<String>(
            initialValue:
                genderOptions.contains(selectedGender) ? selectedGender : null,
            dropdownColor: const Color(0xFF2A2A2A),
            decoration: const InputDecoration(
              border: InputBorder.none,
              contentPadding: EdgeInsets.symmetric(vertical: 16),
            ),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontFamily: 'Poppins',
            ),
            icon: const Icon(Icons.arrow_drop_down, color: Colors.grey),
            hint: Text(
              'Select',
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 15,
                fontFamily: 'Poppins',
              ),
            ),
            items: genderOptions.map((String value) {
              return DropdownMenuItem<String>(
                value: value,
                child: Text(value),
              );
            }).toList(),
            onChanged: (String? newValue) {
              setState(() {
                selectedGender = newValue;
              });
            },
          ),
        ),
      ),
    );
  }

  Widget _buildSportsDropdownField() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: Colors.white.withOpacity(0.12),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.15),
                blurRadius: 20,
                spreadRadius: 0,
                offset: const Offset(0, 8),
              ),
              BoxShadow(
                color: Colors.white.withOpacity(0.05),
                blurRadius: 30,
                spreadRadius: -5,
                offset: const Offset(0, -2),
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: DropdownButtonFormField<String>(
            initialValue: sportsOptions.contains(selectedSport) ? selectedSport : null,
            dropdownColor: const Color(0xFF2A2A2A),
            decoration: const InputDecoration(
              border: InputBorder.none,
              contentPadding: EdgeInsets.symmetric(vertical: 16),
            ),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
            ),
            icon: const Icon(Icons.arrow_drop_down, color: Colors.grey),
            hint: Text(
              'Select',
              style: TextStyle(color: Colors.grey[600], fontSize: 15),
            ),
            items: sportsOptions.map((String value) {
              return DropdownMenuItem<String>(
                value: value,
                child: Text(value),
              );
            }).toList(),
            onChanged: (String? newValue) {
              setState(() {
                selectedSport = newValue;
              });
            },
          ),
        ),
      ),
    );
  }

  Widget _buildDateField() {
    return GestureDetector(
      onTap: () => _selectDate(context),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.05),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Colors.white.withOpacity(0.12),
                width: 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.15),
                  blurRadius: 20,
                  spreadRadius: 0,
                  offset: const Offset(0, 8),
                ),
                BoxShadow(
                  color: Colors.white.withOpacity(0.05),
                  blurRadius: 30,
                  spreadRadius: -5,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    dateController.text.isEmpty
                        ? 'Select date'
                        : dateController.text,
                    style: TextStyle(
                      color: dateController.text.isEmpty
                          ? Colors.grey[600]
                          : Colors.white,
                      fontSize: 14,
                      fontFamily: 'Poppins',
                    ),
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.calendar_today_outlined,
                        color: Colors.grey[400], size: 18),
                    const SizedBox(width: 4),
                    Icon(Icons.arrow_drop_down, color: Colors.grey[400]),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
