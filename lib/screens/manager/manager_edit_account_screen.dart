import 'dart:io';
import 'package:turf/components/loading_progress_indicator.dart';
import 'package:turf/components/network_check/network_status_helper.dart';
import 'package:turf/components/network_check/network_widget.dart';
import 'package:turf/theme/app_color.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:turf/theme/gradiant_elevated_button.dart';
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
import '../../../widgets/back_button.dart';

class ManagerEditAccountScreen extends StatefulWidget {
  const ManagerEditAccountScreen({super.key});

  @override
  State<ManagerEditAccountScreen> createState() =>
      _ManagerEditAccountScreenState();
}

class _ManagerEditAccountScreenState extends State<ManagerEditAccountScreen> {
  Map<String, dynamic>? userData;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  List<String> options = ["Male", "Female", "Other"];
  String? selectedValue;

  bool isEditing = false;
  bool isLoading = false;

  final TextEditingController contactController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController nameController = TextEditingController();
  final TextEditingController dateController = TextEditingController();
  File? _profileImage;
  String? userDocId;
  String? _profileImageUrl;

  @override
  void initState() {
    super.initState();
    fetchUserData();
    _loadUserProfile();
    if (options.isNotEmpty) {
      selectedValue = options.first;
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
          dateController.text = userData!['dob'] ?? '';
          selectedValue = userData!['gender'] ?? '';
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
          'contact_number': contactController.text,
          'email': emailController.text,
          'dob': dateController.text.trim(),
          'gender': selectedValue,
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
          .where('email', isEqualTo: currentUser.email)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        setState(() {
          _profileImageUrl = querySnapshot.docs.first['profile_pic_Url'];
        });
      }
    }
  }

  /// Pick an image and upload it to Firebase Storage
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

  /// Save or update user profile image in Firestore & Firebase Storage
  Future<void> _saveUserProfile() async {
    try {
      final firestore = FirebaseFirestore.instance;
      final currentUser = _auth.currentUser;
      String? imageUrl;

      if (_profileImage != null) {
        final storageRef = FirebaseStorage.instance.ref().child(
            'profile_pictures/${currentUser?.uid ?? DateTime.now().millisecondsSinceEpoch}');
        final uploadTask = storageRef.putFile(_profileImage!);
        final taskSnapshot = await uploadTask.whenComplete(() {});
        imageUrl = await taskSnapshot.ref.getDownloadURL();
      }

      if (currentUser != null && imageUrl != null) {
        final querySnapshot = await firestore
            .collection('Users')
            .where('email', isEqualTo: currentUser.email)
            .get();

        if (querySnapshot.docs.isNotEmpty) {
          await firestore
              .collection('Users')
              .doc(querySnapshot.docs.first.id)
              .update({'profile_pic_Url': imageUrl});
        }

        setState(() {
          _profileImageUrl = imageUrl;
          _profileImage = null; // Reset file selection
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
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
        dateController.text = DateFormat('dd-MM-yyyy').format(selectedDate);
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
    return isLoading
        ? const LoadingScreen()
        : Scaffold(
            floatingActionButtonLocation:
                FloatingActionButtonLocation.centerDocked,
            floatingActionButton: SizedBox(
              width: MediaQuery.sizeOf(context).width * .9,
              child: GradientButton(
                onPressed: updateUserData,
                widget: const Text('Update'),
              ),
            ),
            appBar: AppBar(
              backgroundColor: AppColors.tertiary3,
              elevation: 0,
              leading: const BackButtonWidget(
                color: Colors.white,
              ),
              title: Text(
                'Edit Account',
                style: CustomTextStyle.titleMedium(context).copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            body: SingleChildScrollView(
              child: Column(
                children: [
                  userData == null
                      ? const Center(child: LoadingProgressIndicator())
                      : Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // const SizedBox(height: 5),
                                  Text(
                                    "Personal information won't be part of your public profile",
                                    style: CustomTextStyle.bodyMedium(context)
                                        .copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Stack(
                                    children: [
                                      CircleAvatar(
                                        radius: 40,
                                        backgroundColor: Colors.grey[200],
                                        backgroundImage: _profileImage != null
                                            ? FileImage(_profileImage!)
                                            : (_profileImageUrl != null &&
                                                    _profileImageUrl!
                                                        .isNotEmpty)
                                                ? NetworkImage(
                                                        _profileImageUrl!)
                                                    as ImageProvider
                                                : null,
                                        child: (_profileImage == null &&
                                                _profileImageUrl == null)
                                            ? Icon(Icons.person,
                                                size: 50,
                                                color: Theme.of(context)
                                                    .colorScheme
                                                    .onSurface)
                                            : null,
                                      ),
                                      Positioned(
                                        bottom: 0,
                                        right: 0,
                                        child: GestureDetector(
                                          onTap: _pickImage,
                                          child: CircleAvatar(
                                            radius: 15,
                                            backgroundColor: Theme.of(context)
                                                .colorScheme
                                                .surface,
                                            child: Icon(
                                                FluentIcons.edit_24_filled,
                                                size: 16,
                                                color: Theme.of(context)
                                                    .colorScheme
                                                    .secondary),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(
                                    height: 20,
                                  ),
                                  Text(
                                    "Name",
                                    style: CustomTextStyle.bodyMedium(context)
                                        .copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  TextFormField(
                                    style: CustomTextStyle.bodyMedium(context)
                                        .copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface,
                                    ),
                                    controller: nameController,
                                    decoration: InputDecoration(
                                      enabledBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      hintText: "Enter Your name",
                                      hintStyle:
                                          CustomTextStyle.bodyMedium(context)
                                              .copyWith(
                                                  fontWeight: FontWeight.bold,
                                                  color: Theme.of(context)
                                                      .colorScheme
                                                      .onSurface),
                                      // filled: true,
                                      // fillColor: Theme.of(context)
                                      //     .colorScheme
                                      //     .secondary,
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 20),
                                  Text(
                                    "Mobile number",
                                    style: CustomTextStyle.bodyMedium(context)
                                        .copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  TextFormField(
                                    autovalidateMode:
                                        AutovalidateMode.onUserInteraction,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.digitsOnly,
                                      LengthLimitingTextInputFormatter(10),
                                    ],
                                    keyboardType: TextInputType.phone,
                                    maxLength: 10,
                                    validator: (value) {
                                      if (value == null || value.isEmpty) {
                                        return 'Please enter contact number';
                                      }
                                      if (value.length != 10) {
                                        return 'Contact number must be 10 digits';
                                      }
                                      return null;
                                    },
                                    style: CustomTextStyle.bodyMedium(context)
                                        .copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface,
                                    ),
                                    controller: contactController,
                                    //  enabled: isEditing,
                                    decoration: InputDecoration(
                                      hintText: "Enter your phone number",
                                      hintStyle:
                                          CustomTextStyle.bodyMedium(context)
                                              .copyWith(
                                        fontWeight: FontWeight.bold,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface,
                                      ),
                                      // filled: true,
                                      // fillColor: Theme.of(context)
                                      //     .colorScheme
                                      //     .secondary,
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    "Email",
                                    style: CustomTextStyle.bodyMedium(context)
                                        .copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  TextFormField(
                                      style: CustomTextStyle.bodyMedium(context)
                                          .copyWith(
                                        fontWeight: FontWeight.bold,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface,
                                      ),
                                      controller: emailController,
                                      enabled: false,
                                      decoration: InputDecoration(
                                        hintText: "Enter your email",
                                        hintStyle:
                                            CustomTextStyle.bodyMedium(context)
                                                .copyWith(
                                          fontWeight: FontWeight.bold,
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onSurface,
                                        ),
                                        enabledBorder: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                      )),
                                  const SizedBox(
                                    height: 20,
                                  ),
                                  Text(
                                    "Gender",
                                    style: CustomTextStyle.bodyMedium(context)
                                        .copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface,
                                    ),
                                  ),
                                  const SizedBox(
                                    height: 10,
                                  ),
                                  DropdownButtonFormField<String>(
                                    style: CustomTextStyle.bodyMedium(context)
                                        .copyWith(
                                            fontWeight: FontWeight.bold,
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onSurface),
                                    hint: Text(
                                      "Choose Gender",
                                      style: CustomTextStyle.bodyMedium(context)
                                          .copyWith(
                                        fontWeight: FontWeight.bold,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .surface,
                                      ),
                                    ),
                                    elevation: 5,
                                    icon: Icon(
                                      Icons.arrow_drop_down,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface,
                                    ),
                                    dropdownColor:
                                        Theme.of(context).colorScheme.secondary,
                                    borderRadius: BorderRadius.circular(10),
                                    decoration: InputDecoration(
                                      enabledBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                    initialValue: options.contains(selectedValue)
                                        ? selectedValue
                                        : null, // Prevents mismatches
                                    onChanged: (String? newValue) {
                                      setState(() {
                                        selectedValue = newValue;
                                      });
                                    },
                                    items: options.map((String value) {
                                      return DropdownMenuItem<String>(
                                        value: value,
                                        child: Text(value),
                                      );
                                    }).toList(),
                                  ),
                                  const SizedBox(
                                    height: 20,
                                  ),
                                  Text(
                                    "Date of birth",
                                    style: CustomTextStyle.bodyMedium(context)
                                        .copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface,
                                    ),
                                  ),
                                  const SizedBox(
                                    height: 10,
                                  ),
                                  TextFormField(
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium!
                                        .copyWith(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onSurface,
                                        ),
                                    controller: dateController,
                                    readOnly: true,
                                    onTap: () {
                                      _selectDate(context);
                                    },
                                    decoration: InputDecoration(
                                      suffixIcon: Icon(
                                        Icons.arrow_drop_down,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .primary,
                                      ),
                                      hintText: 'Choose DOB',
                                      hintStyle: Theme.of(context)
                                          .textTheme
                                          .titleMedium!
                                          .copyWith(
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .onSurface),
                                      enabledBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                    validator: (value) {
                                      if (value!.isEmpty) {
                                        return 'Please select a date';
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(
                                    height: 50,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        )
                ],
              ),
            ),
          );
  }
}
