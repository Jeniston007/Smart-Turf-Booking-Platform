import 'package:turf/anim/fade_anim.dart';
import 'package:turf/firebase/firebase_service.dart';
import 'package:turf/widgets/back_button.dart';
import 'package:turf/widgets/textform_field.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:turf/theme/gradiant_elevated_button.dart';
import 'package:turf/widgets/loading_screen.dart';
import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'dart:io';

class EditUserScreen extends StatefulWidget {
  final String userId;

  const EditUserScreen({super.key, required this.userId});

  @override
  _EditUserScreenState createState() => _EditUserScreenState();
}

class _EditUserScreenState extends State<EditUserScreen> {
  final _formKey = GlobalKey<FormState>();
  final UserDataReferance userDataReference = UserDataReferance();

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _contactNumberController =
      TextEditingController();
  final TextEditingController _roleController = TextEditingController();
  final TextEditingController _dateOfBirthController = TextEditingController();
  final TextEditingController _businessAddressController =
      TextEditingController();
  final TextEditingController _businessTypeController = TextEditingController();
  final TextEditingController _registrationNumController =
      TextEditingController();
  final TextEditingController _bankAccountDetailsController =
      TextEditingController();
  final TextEditingController _ifscController = TextEditingController();
  final TextEditingController _branchNameController = TextEditingController();
  final TextEditingController _accountNumberController =
      TextEditingController();
  final TextEditingController _accountHolderNameController =
      TextEditingController();
  final TextEditingController _accountTypeController = TextEditingController();

  String _selectedGender = '';
  String _selectedUserType = '';
  String? _profilePicUrl;

  String _accountType = '';
  bool loading = false;

  final List<String> genders = ['Male', 'Female', 'Other'];
  final List<String> userTypes = ['Admin', 'Owner', 'User'];
  final List<String> adminRoles = [
    'Support Team',
    'Finance Team',
    'Operation Team',
    'Other'
  ];
  final List<String> businessTypes = ['Private Turf', 'Commercial'];

  List<Map<String, String>> _turfs = [];
  String _selectedTurfId = '';

  @override
  void initState() {
    super.initState();
    _fetchTurfs();
    _fetchUserData();
  }

  Future<void> _fetchTurfs() async {
    try {
      final snapshot =
          await FirebaseFirestore.instance.collection('Turfs').get();
      setState(() {
        _turfs = snapshot.docs
            .map((doc) => {
                  'id': doc.id,
                  'name': doc.data()['name'] as String,
                })
            .toList();
      });
    } catch (e) {
      Get.snackbar('Error', 'Failed to fetch turfs: $e',
          snackPosition: SnackPosition.BOTTOM);
    }
  }

  Future<void> _fetchUserData() async {
    try {
      final userData = await userDataReference.getUser(widget.userId);
      if (userData != null) {
        setState(() {
          _nameController.text = userData['name'] ?? '';
          _emailController.text = userData['email'] ?? '';
          _contactNumberController.text = userData['contact_number'] ?? '';
          _roleController.text = userData['role'] ?? '';
          _selectedTurfId = userData['turfId'] ?? '';
          _dateOfBirthController.text = userData['dob'] ?? '';
          _businessAddressController.text = userData['business_address'] ?? '';
          _businessTypeController.text = userData['business_type'] ?? '';
          _registrationNumController.text =
              userData['registration_number'] ?? '';
          _bankAccountDetailsController.text =
              userData['bank_account_details'] ?? '';
          _selectedGender = userData['gender'] ?? '';
          _selectedUserType = userData['user_type'] ?? '';
          _profilePicUrl = userData['profile_pic_Url'] ?? '';
          _ifscController.text = userData['ifsc_code'] ?? '';
          _branchNameController.text = userData['branch_name'] ?? '';
          _accountNumberController.text = userData['account_number'] ?? '';
          _accountHolderNameController.text =
              userData['account_holder_name'] ?? '';
          _accountTypeController.text = userData['account_type'] ?? '';

          _accountType = userData['account_type'] ?? '';
        });
      } else {
        Get.snackbar('Error', 'User not found',
            snackPosition: SnackPosition.BOTTOM);
      }
    } catch (e) {
      Get.snackbar('Error', 'Failed to fetch user data: $e',
          snackPosition: SnackPosition.BOTTOM);
    }
  }

  Future<void> _pickProfilePicture() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);

    if (image != null) {
      try {
        if (kIsWeb) {
          Uint8List fileBytes = await image.readAsBytes();
          String fileName =
              'profile_pictures/${DateTime.now().millisecondsSinceEpoch}_${image.name}';
          Reference storageRef = FirebaseStorage.instance.ref().child(fileName);
          UploadTask uploadTask = storageRef.putData(fileBytes);
          TaskSnapshot snapshot = await uploadTask;
          String downloadUrl = await snapshot.ref.getDownloadURL();

          setState(() {
            _profilePicUrl = downloadUrl;
          });

          Get.snackbar('Success', 'Profile picture uploaded successfully!',
              snackPosition: SnackPosition.BOTTOM,
              backgroundColor: Colors.green);
        } else {
          File file = File(image.path);
          String fileName =
              'profile_pictures/${DateTime.now().millisecondsSinceEpoch}_${image.name}';
          Reference storageRef = FirebaseStorage.instance.ref().child(fileName);
          UploadTask uploadTask = storageRef.putFile(file);
          TaskSnapshot snapshot = await uploadTask;
          String downloadUrl = await snapshot.ref.getDownloadURL();

          setState(() {
            _profilePicUrl = downloadUrl;
          });

          Get.snackbar('Success', 'Profile picture uploaded successfully!',
              snackPosition: SnackPosition.BOTTOM,
              backgroundColor: Colors.green);
        }
      } catch (e) {
        debugPrint(e.toString());
        Get.snackbar('Error', 'Failed to upload profile picture: $e',
            snackPosition: SnackPosition.BOTTOM);
      }
    } else {
      Get.snackbar('Error', 'No image selected',
          snackPosition: SnackPosition.BOTTOM);
    }
  }

  Future<void> _updateUser() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        loading = true;
      });
      try {
        await userDataReference
            .updateUser(
          userID: widget.userId,
          name: _nameController.text,
          email: _emailController.text,
          contactNumber: _contactNumberController.text,
          gender: _selectedGender,
          userType: _selectedUserType,
          profilePicUrl: _profilePicUrl ?? '',
          role: _roleController.text,
          turfId: _selectedTurfId,
          dateOfBirth: _dateOfBirthController.text,
          businessType: _businessTypeController.text,
          businessAddress: _businessAddressController.text,
          registrationNumber: _registrationNumController.text,
          bankName: _branchNameController.text,
          branchName: _branchNameController.text,
          accountNumber: _accountNumberController.text,
          ifscCode: _ifscController.text,
          accountHolderName: _accountHolderNameController.text,
          accountType: _accountTypeController.text,
        )
            .whenComplete(() {
          setState(() {
            loading = false;
          });
          Get.back();
          Get.snackbar('Success', 'User updated successfully!',
              snackPosition: SnackPosition.BOTTOM);
        });
      } catch (e) {
        Get.snackbar('Error', 'Failed to update user: $e',
            snackPosition: SnackPosition.BOTTOM);
      }
    }
  }

  Future<void> _deleteUser() async {
    final bool? isDeleted = await _showDialog();
    if (isDeleted == true) {
      setState(() {
        loading = true;
      });
      try {
        await userDataReference.deleteUser(widget.userId).whenComplete(() {
          setState(() {
            loading = false;
          });
          Get.back();
          Get.snackbar('Success', 'User deleted successfully!',
              snackPosition: SnackPosition.BOTTOM);
        });
      } catch (e) {
        setState(() {
          loading = false;
        });
        Get.snackbar('Error', 'Failed to delete user: $e',
            snackPosition: SnackPosition.BOTTOM);
      }
    } else {
      Get.snackbar('Unsuccessful', 'User not deleted successfully',
          snackPosition: SnackPosition.BOTTOM,
          forwardAnimationCurve: Curves.easeIn);
    }
  }

  Future<void> _selectDateOfBirth(BuildContext context) async {
    DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
    );
    setState(() {
      _dateOfBirthController.text =
          "${picked!.day.toString().padLeft(2, '0')}/${picked.month.toString().padLeft(2, '0')}/${picked.year}";
    });
  }

  @override
  Widget build(BuildContext context) {
    String? selectedTurfName;
    if (_turfs.any((t) => t['id'] == _selectedTurfId)) {
      selectedTurfName =
          _turfs.firstWhere((t) => t['id'] == _selectedTurfId)['name'];
    }

    return loading
        ? const LoadingScreen()
        : Scaffold(
            appBar: AppBar(
              leading: const BackButtonWidget(),
              title: const Text('Edit User'),
              actions: [
                GradientButton(
                    onPressed: _deleteUser, widget: const Text('Delete User')),
                const SizedBox(
                  width: 20,
                ),
              ],
            ),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Form(
                  key: _formKey,
                  child: SingleChildScrollView(
                    child: Column(
                      spacing: 16,
                      children: [
                        Container(
                          height: 100,
                          width: 100,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            shape: BoxShape.rectangle,
                            color: Colors.grey[200],
                          ),
                          child: Stack(
                            children: [
                              if (_profilePicUrl != null &&
                                  _profilePicUrl!.isNotEmpty)
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(16),
                                  child: Image.network(
                                    _profilePicUrl!,
                                    height: 100,
                                    width: 100,
                                    fit: BoxFit.cover,
                                    errorBuilder: (context, error, stackTrace) {
                                      return const Center(
                                        child: Icon(
                                          FluentIcons.person_24_filled,
                                          size: 50,
                                          color: Colors.grey,
                                        ),
                                      );
                                    },
                                  ),
                                )
                              else
                                const Center(
                                  child: Icon(
                                    FluentIcons.person_24_filled,
                                    size: 50,
                                    color: Colors.grey,
                                  ),
                                ),
                              if (_profilePicUrl != null &&
                                  _profilePicUrl!.isNotEmpty)
                                Positioned(
                                  top: 3,
                                  right: 3,
                                  child: GestureDetector(
                                    onTap: () {
                                      setState(() {
                                        _profilePicUrl = null;
                                      });
                                    },
                                    child: const CircleAvatar(
                                      backgroundColor: Colors.white,
                                      radius: 15,
                                      child: Icon(
                                        FluentIcons.delete_16_filled,
                                        color: Colors.black,
                                        size: 16,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton.icon(
                          onPressed: _pickProfilePicture,
                          icon: const Icon(
                            FluentIcons.arrow_upload_24_regular,
                            size: 18,
                            color: Colors.white,
                          ),
                          label: const Text(
                            'Upload Image',
                            style: TextStyle(color: Colors.white),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.purple[800],
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        ),
                        const SizedBox(
                          height: 8,
                        ),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 650),
                          child: BuildDropDown(
                            autovalidateMode: AutovalidateMode.always,
                            labelText: 'User Type',
                            selectedType: _selectedUserType,
                            userTypes: userTypes,
                            onChanged: (value) {
                              setState(() {
                                _selectedUserType = value ?? '';
                              });
                            },
                            validatorText: 'User Type is required',
                          ),
                        ),
                        FadeAnimation(
                          child: ConstrainedBox(
                            key: ValueKey(_selectedUserType),
                            constraints: const BoxConstraints(maxWidth: 650),
                            child: Column(
                              spacing: 16,
                              children: [
                                //name
                                BuildTextFormField(
                                  autovalidateMode: AutovalidateMode.always,
                                  controller: _nameController,
                                  labelText: 'Name',
                                  isValidate: false,
                                  validatorText: 'Name is required',
                                ),
                                //email
                                BuildTextFormField(
                                  autovalidateMode: AutovalidateMode.always,
                                  controller: _emailController,
                                  labelText: 'Email',
                                  isValidate: true,
                                  validator: (value) {
                                    if (value == null || value.isEmpty) {
                                      return 'Email is required';
                                    } else if (!GetUtils.isEmail(value)) {
                                      return 'Invalid email address';
                                    }
                                    return null;
                                  },
                                ),
                                //contact no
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
                                //gender
                                if (_selectedUserType != 'Owner')
                                  BuildDropDown(
                                    labelText: 'Gender',
                                    selectedType: _selectedGender,
                                    autovalidateMode: AutovalidateMode.always,
                                    userTypes: genders,
                                    onChanged: (value) {
                                      setState(() {
                                        _selectedGender = value ?? '';
                                      });
                                    },
                                    validatorText: 'Please select gender',
                                  ),
                                //Role
                                if (_selectedUserType == 'Admin')
                                  BuildDropDown(
                                    labelText: 'Role',
                                    selectedType: _roleController.text,
                                    autovalidateMode: AutovalidateMode.always,
                                    userTypes: adminRoles,
                                    onChanged: (value) {
                                      setState(() {
                                        _roleController.text = value!;
                                      });
                                    },
                                    validatorText: 'Role is required for Admin',
                                  ),
                                //turf id
                                if (_selectedUserType != "User")
                                  BuildDropDown(
                                    labelText: 'Turf ID',
                                    selectedType: selectedTurfName ?? '',
                                    autovalidateMode: AutovalidateMode.always,
                                    userTypes:
                                        _turfs.map((t) => t['name']!).toList(),
                                    onChanged: (value) {
                                      if (value != null && value.isNotEmpty) {
                                        setState(() {
                                          _selectedTurfId = _turfs.firstWhere(
                                              (t) => t['name'] == value)['id']!;
                                        });
                                      }
                                    },
                                    validatorText: 'Turf ID is required',
                                  ),
                                //DOB
                                BuildTextFormField(
                                  controller: _dateOfBirthController,
                                  labelText: 'Date of Birth',
                                  autovalidateMode:
                                      AutovalidateMode.onUserInteraction,
                                  onTap: () => _selectDateOfBirth(context),
                                  isValidate: false,
                                  validatorText: 'Date of Birth is required',
                                ),
                                if (_selectedUserType == 'Owner')
                                  Column(
                                    spacing: 8,
                                    children: [
                                      BuildDropDown(
                                        labelText: 'Business Type',
                                        selectedType:
                                            _businessTypeController.text,
                                        autovalidateMode:
                                            AutovalidateMode.onUserInteraction,
                                        userTypes: businessTypes,
                                        onChanged: (value) {
                                          setState(() {
                                            _businessTypeController.text =
                                                value!;
                                          });
                                        },
                                        validatorText:
                                            'Business Type is required',
                                      ),
                                      BuildTextFormField(
                                        controller: _businessAddressController,
                                        labelText: 'Business Address',
                                        autovalidateMode:
                                            AutovalidateMode.always,
                                        isValidate: false,
                                        validatorText:
                                            'Business Address is required',
                                      ),
                                      BuildTextFormField(
                                        controller: _registrationNumController,
                                        labelText:
                                            'License/Registration Number',
                                        autovalidateMode:
                                            AutovalidateMode.always,
                                        isValidate: false,
                                        validatorText:
                                            'License/Registration number is required',
                                      ),
                                    ],
                                  ),
                              ],
                            ),
                          ),
                        ),
                        GradientButton(
                          onPressed: _updateUser,
                          widget: const Text('Update User'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
  }

  Future<dynamic> _showDialog() {
    return showDialog(
      context: context,
      builder: (BuildContext ctx) {
        return AlertDialog(
          backgroundColor: Theme.of(context).brightness == Brightness.dark
              ? const Color(0xFF2C2C2C)
              : Colors.white,
          title: Text(
            'Please Confirm',
            style: TextStyle(
              color: Theme.of(context).brightness == Brightness.dark
                  ? Colors.white
                  : Colors.black,
            ),
          ),
          content: Text(
            'Are you sure to remove the user?',
            style: TextStyle(
              color: Theme.of(context).brightness == Brightness.dark
                  ? Colors.white70
                  : Colors.black87,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Yes'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('No'),
            ),
          ],
        );
      },
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _contactNumberController.dispose();
    _roleController.dispose();
    _dateOfBirthController.dispose();
    super.dispose();
  }
}

class UserData {
  final String name;
  final String email;
  final String contactNumber;
  final String gender;
  final String userType;
  final String profilePicUrl;
  final String role;
  final String turfId;
  final String dateOfBirth;
  final String businessType;
  final String businessAddress;
  final String registrationNumber;
  final String bankName;
  final String branchName;
  final String accountNumber;
  final String ifscCode;
  final String accountHolderName;
  final String accountType;

  UserData({
    required this.name,
    required this.email,
    required this.contactNumber,
    required this.gender,
    required this.userType,
    required this.profilePicUrl,
    required this.role,
    required this.turfId,
    required this.dateOfBirth,
    required this.businessType,
    required this.businessAddress,
    required this.registrationNumber,
    required this.bankName,
    required this.branchName,
    required this.accountNumber,
    required this.ifscCode,
    required this.accountHolderName,
    required this.accountType,
  });

  factory UserData.fromMap(Map<String, dynamic> map) {
    return UserData(
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      contactNumber: map['contactNumber'] ?? '',
      gender: map['gender'] ?? '',
      userType: map['userType'] ?? '',
      profilePicUrl: map['profilePicUrl'] ?? '',
      role: map['role'] ?? '',
      turfId: map['turfId'] ?? '',
      dateOfBirth: map['dateOfBirth'] ?? '',
      businessType: map['businessType'] ?? '',
      businessAddress: map['businessAddress'] ?? '',
      registrationNumber: map['registrationNumber'] ?? '',
      bankName: map['bankName'] ?? '',
      branchName: map['branchName'] ?? '',
      accountNumber: map['accountNumber'] ?? '',
      ifscCode: map['ifscCode'] ?? '',
      accountHolderName: map['accountHolderName'] ?? '',
      accountType: map['accountType'] ?? '',
    );
  }
}
