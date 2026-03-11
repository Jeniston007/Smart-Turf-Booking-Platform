import 'dart:io';
import 'package:turf/theme/app_color.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:turf/theme/gradiant_elevated_button.dart';
import 'package:turf/widgets/loading_screen.dart';
import 'package:turf/widgets/textform_field.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../../widgets/back_button.dart';

class AdminMyAccountScreen extends StatefulWidget {
  const AdminMyAccountScreen({super.key});

  @override
  State<AdminMyAccountScreen> createState() => _AdminMyAccountScreenState();
}

class _AdminMyAccountScreenState extends State<AdminMyAccountScreen> {
  Map<String, dynamic>? userData;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  List<String> options = ["Male", "Female", "Other"];
  List<String> roles = [
    "Support Team",
    "Finance Team",
    "Operation Team",
    "Other",
  ];

  String? selectedValue = '';
  String? selectedRole;

  bool isEditing = false;
  bool isLoading = false;

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _contactNumberController =
      TextEditingController();
  final TextEditingController _dateOfBirthController = TextEditingController();

  File? _profileImage;

  String? _profileImageUrl;

  @override
  void initState() {
    super.initState();
    _loadUserProfile();

    _fetchAndPopulateUserData();
  }

  Future<void> _fetchAndPopulateUserData() async {
    User? user = _auth.currentUser;
    if (user != null) {
      var querySnapshot = await _firestore
          .collection('Users')
          .where('email', isEqualTo: user.email)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        setState(() {
          userData = querySnapshot.docs.first.data();

          _nameController.text = userData!['name'] ?? '';

          _emailController.text = userData!['email'] ?? '';

          _contactNumberController.text = userData!['contact_number'] ?? '';
          _dateOfBirthController.text = userData!['dob'] ?? '';

          selectedValue = userData!['gender'] ?? '';
          selectedRole = userData!['role'] ?? '';

          _profileImageUrl = userData!['profile_pic_Url'] ?? '';
        });
      }
    }
  }

  void fetchUserData() async {
    User? user = _auth.currentUser;
    if (user != null) {
      var querySnapshot = await _firestore
          .collection('Users')
          .where('email', isEqualTo: user.email)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        setState(() {
          _nameController.text = userData!['name'] ?? '';
          _emailController.text = userData!['email'] ?? '';

          _contactNumberController.text = userData!['contact_number'] ?? '';
          _dateOfBirthController.text = userData!['dob'] ?? '';
          selectedRole = userData!['role'] ?? '';

          selectedValue = userData!['gender'] ?? '';
          _profileImageUrl = userData!['profile_pic_Url'] ?? '';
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
          .where('email', isEqualTo: user.email)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        await _saveUserProfile();
        await _firestore
            .collection('Users')
            .doc(querySnapshot.docs.first.id)
            .update({
          'name': _nameController.text,
          'contact_number': _contactNumberController.text,
          'email': _emailController.text,
          'dob': _dateOfBirthController.text.trim(),
          'gender': selectedValue,
          'profile_pic_Url': _profileImageUrl,
          'role': selectedRole,
          'updated_at': Timestamp.now(),
        });

        setState(() {
          isEditing = false;
          isLoading = false;
        });
        Get.back();
        // Show success snackbar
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
        _dateOfBirthController.text =
            DateFormat('dd-MM-yyyy').format(selectedDate);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return isLoading
        ? const LoadingScreen()
        : Scaffold(
            floatingActionButtonLocation:
                FloatingActionButtonLocation.centerFloat,
            floatingActionButton: SizedBox(
              width: MediaQuery.sizeOf(context).width * .9,
              child: GradientButton(
                onPressed: updateUserData,
                widget: const Text('Update'),
              ),
            ),
            body: SingleChildScrollView(
              child: Column(
                children: [
                  const SizedBox(height: 40),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 15.0),
                    child: Row(
                      children: [
                        const BackButtonWidget(color: AppColors.white),
                        const SizedBox(width: 10),
                        Text(
                          'Edit Account',
                          overflow: TextOverflow.ellipsis,
                          style: CustomTextStyle.bodyLarge(context).copyWith(
                            color: Theme.of(context).colorScheme.onSurface,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  userData == null
                      ? const Center(child: CircularProgressIndicator())
                      : Padding(
                          padding: const EdgeInsets.all(17.0),
                          child: Column(
                            spacing: 20,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                spacing: 20,
                                children: [
                                  const SizedBox(height: 10),
                                  Stack(
                                    children: [
                                      Center(
                                        child: CircleAvatar(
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
                                              ? const Icon(Icons.person,
                                                  size: 50, color: Colors.white)
                                              : null,
                                        ),
                                      ),
                                      Positioned(
                                        bottom: 0,
                                        right: 140,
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
                                  BuildTextFormField(
                                    autovalidateMode: AutovalidateMode.always,
                                    controller: _nameController,
                                    labelText: 'Name',
                                    isValidate: false,
                                    validatorText: 'Name is required',
                                  ),
                                  BuildTextFormField(
                                    controller: _contactNumberController,
                                    labelText: 'Contact Number',
                                    autovalidateMode: AutovalidateMode.always,
                                    isValidate: true,
                                    validator: (value) {
                                      if (value == null || value.isEmpty) {
                                        return 'Contact number is required';
                                      } else if (value.length < 10) {
                                        return 'Invalid contact number';
                                      }
                                      return null;
                                    },
                                    inputFormatters: [
                                      FilteringTextInputFormatter.digitsOnly,
                                    ],
                                  ),
                                  BuildTextFormField(
                                    autovalidateMode:
                                        AutovalidateMode.onUserInteraction,
                                    controller: _emailController,
                                    keyboardType: TextInputType.emailAddress,
                                    labelText: 'Email',
                                    isValidate: true,
                                    validator: (value) {
                                      if (value == null || value.isEmpty) {
                                        return 'Email is required';
                                      }
                                      if (!RegExp(
                                              r"^[a-zA-Z0-9._%-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,4}$")
                                          .hasMatch(value)) {
                                        return 'Enter a valid email address';
                                      }

                                      return null;
                                    },
                                  ),
                                  BuildDropDown(
                                    labelText: 'Gender',
                                    selectedType: selectedValue ?? '',
                                    autovalidateMode: AutovalidateMode.always,
                                    userTypes: options,
                                    onChanged: (value) {
                                      setState(() {
                                        selectedValue = value ?? '';
                                      });
                                    },
                                    validatorText: 'Please select gender',
                                  ),
                                  BuildTextFormField(
                                    controller: _dateOfBirthController,
                                    labelText: 'Date of Birth',
                                    autovalidateMode:
                                        AutovalidateMode.onUserInteraction,
                                    onTap: () => _selectDate(context),
                                    isValidate: false,
                                    validatorText: 'Date of Birth is required',
                                  ),
                                  BuildDropDown(
                                    labelText: 'Role',
                                    selectedType: selectedRole ?? '',
                                    autovalidateMode: AutovalidateMode.always,
                                    userTypes: roles,
                                    onChanged: (value) {
                                      setState(() {
                                        selectedRole = value ?? '';
                                      });
                                    },
                                    validatorText: 'Please select role',
                                  ),
                                ],
                              ),
                              // SizedBox(
                              //   width: MediaQuery.sizeOf(context).width * .9,
                              //   child: GradientButton(
                              //     onPressed: updateUserData,
                              //     widget: const Text('Update'),
                              //   ),
                              // ),
                            ],
                          ),
                        )
                ],
              ),
            ),
          );
  }
}
