import 'package:turf/anim/fade_anim.dart';
import 'package:turf/firebase/firebase_service.dart';
import 'package:turf/theme/gradiant_elevated_button.dart';
import 'package:turf/widgets/textform_field.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'dart:io';

class AddUserScreen extends StatefulWidget {
  const AddUserScreen({super.key});

  @override
  _AddUserScreenState createState() => _AddUserScreenState();
}

class _AddUserScreenState extends State<AddUserScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final UserDataReferance userDataReference = UserDataReferance();

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _superCoinController = TextEditingController();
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

  // final TextEditingController _bankNameController = TextEditingController();
  // final TextEditingController _branchNameController = TextEditingController();
  // final TextEditingController _accountNumberController =
  //     TextEditingController();
  // final TextEditingController _ifscController = TextEditingController();
  // final TextEditingController _accountHolderNameController =
  // TextEditingController();
  final TextEditingController _accountTypeController = TextEditingController();

  final _email = false.obs;
  RxBool isEmailValid = false.obs;
  String _selectedGender = '';
  String _selectedUserType = '';
  String? _profilePicUrl;
  bool isFade = false;

  final List<String> genders = ['Male', 'Female', 'Other'];
  final List<String> userTypes = ['Admin', 'Owner', 'User'];
  // final List<String> adminRoles = [
  //   'Support Team',
  //   'Finance Team',
  //   'Operation Team',
  //   'Other'
  // ];
  final List<String> businessTypes = ['Private Turf', 'Commercial'];
  final List<String> accountType = ['Savings', 'Current'];

  List<Map<String, String>> _turfs = [];
  String _selectedTurfId = '';

  @override
  void initState() {
    super.initState();
    _fetchTurfs();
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

  Future<void> _pickProfilePicture() async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85, // Reduce image quality for faster uploads
      );

      if (image != null) {
        // Show loading indicator
        Get.dialog(
          const Center(child: CircularProgressIndicator()),
          barrierDismissible: false,
        );

        try {
          String downloadUrl;

          if (kIsWeb) {
            // Handle web platform
            final Uint8List fileBytes = await image.readAsBytes();
            String fileName =
                'profile_pictures/${DateTime.now().millisecondsSinceEpoch}_${image.name}';
            Reference storageRef =
                FirebaseStorage.instance.ref().child(fileName);
            UploadTask uploadTask = storageRef.putData(
              fileBytes,
              SettableMetadata(contentType: 'image/jpeg'),
            );
            TaskSnapshot snapshot = await uploadTask;
            downloadUrl = await snapshot.ref.getDownloadURL();
          } else {
            // Handle mobile platforms
            File file = File(image.path);
            String fileName =
                'profile_pictures/${DateTime.now().millisecondsSinceEpoch}_${image.name}';
            Reference storageRef =
                FirebaseStorage.instance.ref().child(fileName);
            UploadTask uploadTask = storageRef.putFile(
              file,
              SettableMetadata(contentType: 'image/jpeg'),
            );
            TaskSnapshot snapshot = await uploadTask;
            downloadUrl = await snapshot.ref.getDownloadURL();
          }

          // Close loading dialog
          if (Get.isDialogOpen ?? false) Get.back();

          setState(() {
            _profilePicUrl = downloadUrl;
          });

          Get.snackbar(
            'Success',
            'Profile picture uploaded successfully!',
            snackPosition: SnackPosition.BOTTOM,
            backgroundColor: Colors.green,
            colorText: Colors.white,
          );
        } catch (e) {
          if (Get.isDialogOpen ?? false) Get.back();
          debugPrint('Error uploading image: $e');
          Get.snackbar(
            'Upload Failed',
            'Failed to upload image: ${e.toString()}',
            snackPosition: SnackPosition.BOTTOM,
            backgroundColor: Colors.red,
            colorText: Colors.white,
          );
        }
      } else {
        if (Get.isDialogOpen ?? false) Get.back();
      }
    } catch (e) {
      if (Get.isDialogOpen ?? false) Get.back();
      debugPrint('Error picking image: $e');
      Get.snackbar(
        'Error',
        'Failed to pick image: ${e.toString()}',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }

  Future<void> _selectDateOfBirth(BuildContext context) async {
    DateTime yesterday = DateTime.now().subtract(const Duration(days: 1));
    DateTime? picked = await showDatePicker(
      context: context,
      initialDate: yesterday,
      firstDate: DateTime(1900),
      lastDate: yesterday,
    );
    if (picked != null) {
      setState(() {
        _dateOfBirthController.text =
            "${picked.day.toString().padLeft(2, '0')}/${picked.month.toString().padLeft(2, '0')}/${picked.year}";
      });
    }
  }

  Future<bool> checkEmail(String email) async {
    try {
      if (email.isEmpty) {
        return false;
      }

      final querySnapshot = await FirebaseFirestore.instance
          .collection('Users')
          .where('email', isEqualTo: email)
          .get();
      bool isEmailExist = querySnapshot.docs.isEmpty;
      return isEmailExist;
    } catch (e) {
      Get.snackbar('Error', 'Failed to check organization name: $e',
          snackPosition: SnackPosition.BOTTOM);
      return false;
    }
  }

  Future<void> _addUser() async {
    if (_formKey.currentState!.validate()) {
      try {
        bool isNotRepeatedEmail = await checkEmail(_emailController.text);

        if (!isNotRepeatedEmail) {
          _email.value = true;
          Get.snackbar('Error', 'Email already exists',
              snackPosition: SnackPosition.BOTTOM);
          return;
        } else {
          await userDataReference
              .addUser(
            name: _nameController.text,
            superCoin: _selectedUserType == 'User' &&
                    _superCoinController.text.isNotEmpty
                ? 1000
                : 0,
            email: _emailController.text,
            contactNumber: _contactNumberController.text,
            gender: _selectedGender,
            userType: _selectedUserType,
            profilePicUrl: _profilePicUrl ?? '',
            role:
                _selectedUserType == 'Admin' && _roleController.text.isNotEmpty
                    ? _roleController.text
                    : '',
            turfId: _selectedUserType != 'User' && _selectedTurfId.isNotEmpty
                ? _selectedTurfId
                : '',
            dateOfBirth: _dateOfBirthController.text,
            businessType: _selectedUserType == 'Owner' &&
                    _businessTypeController.text.isNotEmpty
                ? _businessTypeController.text
                : '',
            businessAddress: _selectedUserType == 'Owner' &&
                    _businessAddressController.text.isNotEmpty
                ? _businessAddressController.text
                : '',
            registrationNumber: _selectedUserType == 'Owner' &&
                    _registrationNumController.text.isNotEmpty
                ? _registrationNumController.text
                : '',
            // bankName: _selectedUserType == 'Owner' &&
            //         _bankNameController.text.isNotEmpty
            //     ? _bankNameController.text
            //     : '',
            // branchName: _selectedUserType == 'Owner' &&
            //         _branchNameController.text.isNotEmpty
            //     ? _branchNameController.text
            //     : '',
            // accountNumber: _selectedUserType == 'Owner' &&
            //         _accountNumberController.text.isNotEmpty
            //     ? _accountNumberController.text
            //     : '',
            // ifscCode:
            //     _selectedUserType == 'Owner' && _ifscController.text.isNotEmpty
            //         ? _ifscController.text
            //         : '',
            // accountHolderName: _selectedUserType == 'Owner' &&
            //         _accountHolderNameController.text.isNotEmpty
            //     ? _accountHolderNameController.text
            //     : '',
            accountType: _selectedUserType == 'Owner' &&
                    _accountTypeController.text.isNotEmpty
                ? _accountTypeController.text
                : '',
          )
              .whenComplete(() {
            Get.back();
            Get.snackbar('Success', 'User added successfully!',
                snackPosition: SnackPosition.BOTTOM);
          });
        }
      } catch (e) {
        Get.snackbar('Error', 'Failed to add user: $e',
            snackPosition: SnackPosition.BOTTOM);
      }
    }
  }

  String _nameLabelText() {
    switch (_selectedUserType) {
      case 'Admin':
        return 'Admin name';
      case 'Owner':
        return 'Owner name';
      case 'User':
        return 'Name';
    }
    return 'Name';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Add User'),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
              child: Column(
                children: [
                  Container(
                    height: 100,
                    width: 100,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      color: Colors.grey[200],
                      shape: BoxShape.rectangle,
                    ),
                    child: Stack(
                      children: [
                        // Show either the profile picture or a default user icon
                        _profilePicUrl != null
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(16),
                                child: Image.network(
                                  _profilePicUrl!,
                                  height: 100,
                                  width: 100,
                                  fit: BoxFit.cover,
                                  loadingBuilder:
                                      (context, child, loadingProgress) {
                                    if (loadingProgress == null) return child;
                                    return const Center(
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        valueColor:
                                            AlwaysStoppedAnimation<Color>(
                                                Colors.purple),
                                      ),
                                    );
                                  },
                                  errorBuilder: (context, error, stackTrace) =>
                                      const Center(
                                    child: Icon(
                                      FluentIcons.person_24_filled,
                                      size: 50,
                                      color: Colors.grey,
                                    ),
                                  ),
                                ),
                              )
                            : const Center(
                                child: Icon(
                                  FluentIcons.person_24_filled,
                                  size: 50,
                                  color: Colors.grey,
                                ),
                              ),
                        // Delete button (only shown when there's a profile picture)
                        if (_profilePicUrl != null)
                          Positioned(
                            top: 4,
                            right: 4,
                            child: GestureDetector(
                              onTap: () {
                                setState(() {
                                  _profilePicUrl = null;
                                });
                              },
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: Colors.red,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 2,
                                  ),
                                ),
                                child: const Icon(
                                  Icons.close,
                                  color: Colors.white,
                                  size: 14,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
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
                  const SizedBox(height: 8),
                  //User Type
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 650),
                    child: BuildDropDown(
                      autovalidateMode: AutovalidateMode.onUserInteraction,
                      labelText: 'User Type',
                      selectedType: _selectedUserType,
                      userTypes: userTypes,
                      onChanged: (value) {
                        setState(() {
                          _selectedUserType = value!;
                          if (_selectedUserType != 'Admin') {
                            _roleController.text = '';
                          }
                        });
                      },
                      validatorText: 'User type is required',
                    ),
                  ),
                  const SizedBox(
                    height: 16,
                  ),
                  FadeAnimation(
                    child: ConstrainedBox(
                      key: ValueKey(_selectedUserType),
                      constraints: const BoxConstraints(maxWidth: 650),
                      child: Column(
                        spacing: 16.0,
                        children: [
                          //Name
                          BuildTextFormField(
                              autovalidateMode:
                                  AutovalidateMode.onUserInteraction,
                              controller: _nameController,
                              labelText: _nameLabelText(),
                              isValidate: false,
                              validatorText: 'Name is required'),
                          if (_selectedUserType == 'User')
                            TextFormField(
                              controller: _superCoinController,
                              enabled: false,
                              decoration: const InputDecoration(
                                labelText: '1000',
                              ),
                              keyboardType: TextInputType.number,
                            ),

                          // Email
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
                              if (_email.value) {
                                return 'Email already exists';
                              }
                              return null;
                            },
                          ),
                          //Contact No
                          BuildTextFormField(
                            autovalidateMode:
                                AutovalidateMode.onUserInteraction,
                            controller: _contactNumberController,
                            labelText: 'Contact Number',
                            isValidate: true,
                            keyboardType: TextInputType.phone,
                            inputFormatters: [
                              LengthLimitingTextInputFormatter(10),
                              FilteringTextInputFormatter.digitsOnly,
                              FilteringTextInputFormatter.deny(
                                  RegExp('[a-zA-Z]')),
                              FilteringTextInputFormatter.deny(
                                  RegExp('[abFeG]')),
                            ],
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Contact number is required';
                              }
                              if (!RegExp(r"^[0-9]{10}").hasMatch(value)) {
                                return 'Enter a valid 10-digit contact number';
                              }
                              return null;
                            },
                          ),
                          //Gender
                          if (_selectedUserType != 'Owner')
                            BuildDropDown(
                              autovalidateMode:
                                  AutovalidateMode.onUserInteraction,
                              labelText: 'Gender',
                              selectedType: _selectedGender,
                              userTypes: genders,
                              onChanged: (value) {
                                setState(() {
                                  _selectedGender = value!;
                                });
                              },
                              validatorText: 'Gender is required',
                            ),
                          //Admin Role
                          // if (_selectedUserType == 'Admin')
                          //   BuildDropDown(
                          //     autovalidateMode:
                          //         AutovalidateMode.onUserInteraction,
                          //     labelText: 'Role',
                          //     selectedType: _roleController.text,
                          //     userTypes: adminRoles,
                          //     onChanged: (value) {
                          //       setState(() {
                          //         _roleController.text = value!;
                          //       });
                          //     },
                          //     validatorText: 'Role is required for Admin',
                          //   ),
                          //Turf ID

                          //DOB
                          BuildTextFormField(
                            autovalidateMode:
                                AutovalidateMode.onUserInteraction,
                            controller: _dateOfBirthController,
                            labelText: 'Date of Birth',
                            isValidate: false,
                            readOnly: true,
                            onTap: () => _selectDateOfBirth(context),
                            validatorText: 'Date of Birth is required',
                          ),
                          if (_selectedUserType == 'Owner')
                            Column(
                              spacing: 16.0,
                              children: [
                                //Business Type
                                BuildDropDown(
                                  autovalidateMode:
                                      AutovalidateMode.onUserInteraction,
                                  labelText: 'Business Type',
                                  selectedType: _businessTypeController.text,
                                  userTypes: businessTypes,
                                  onChanged: (value) {
                                    setState(() {
                                      _businessTypeController.text = value!;
                                    });
                                  },
                                  validatorText: 'Business type is required',
                                ),
                                //Business Address
                                BuildTextFormField(
                                  autovalidateMode:
                                      AutovalidateMode.onUserInteraction,
                                  controller: _businessAddressController,
                                  labelText: 'Business Address',
                                  isValidate: false,
                                  validatorText: 'Business Address is required',
                                ),
                                //License/Registration Number (if applicable)
                                BuildTextFormField(
                                  autovalidateMode:
                                      AutovalidateMode.onUserInteraction,
                                  controller: _registrationNumController,
                                  labelText: 'License/Registration Number',
                                  isValidate: false,
                                  validatorText:
                                      'License/Registration number is required',
                                ),
                                //Bank account details

                                //   BuildTextFormField(
                                //     controller: _bankNameController,
                                //     labelText: 'Bank Name',
                                //     autovalidateMode:
                                //         AutovalidateMode.onUserInteraction,
                                //     isValidate: false,
                                //     validatorText: 'Bank Name is required',
                                //   ),
                                //   BuildTextFormField(
                                //     controller: _branchNameController,
                                //     labelText: ' Branch Name',
                                //     autovalidateMode:
                                //         AutovalidateMode.onUserInteraction,
                                //     isValidate: false,
                                //     validatorText: ' Branch Name is require',
                                //   ),
                                //   BuildTextFormField(
                                //     controller: _accountNumberController,
                                //     labelText: 'Account Number',
                                //     autovalidateMode:
                                //         AutovalidateMode.onUserInteraction,
                                //     isValidate: false,
                                //     validatorText: 'Account Number is required',
                                //   ),
                                //   BuildTextFormField(
                                //     controller: _ifscController,
                                //     labelText: 'IFSC Code Number',
                                //     autovalidateMode:
                                //         AutovalidateMode.onUserInteraction,
                                //     isValidate: false,
                                //     validatorText: 'IFSC Code is required',
                                //   ),
                                //   BuildTextFormField(
                                //     controller: _accountHolderNameController,
                                //     labelText: ' Account Holder Name',
                                //     autovalidateMode:
                                //         AutovalidateMode.onUserInteraction,
                                //     isValidate: false,
                                //     validatorText:
                                //         'Account Holder Name is required',
                                //   ),
                                //   BuildDropDown(
                                //     autovalidateMode:
                                //         AutovalidateMode.onUserInteraction,
                                //     labelText: 'Account Type',
                                //     selectedType: _accountTypeController.text,
                                //     userTypes: accountType,
                                //     onChanged: (value) {
                                //       setState(() {
                                //         _accountTypeController.text = value!;
                                //       });
                                //     },
                                //     validatorText: 'Account type is required',
                                //   ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  GradientButton(
                    onPressed: () {
                      setState(() {
                        _addUser();
                      });
                    },
                    widget: const Text('Add User'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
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

  Widget buildEmailField({
    required String labelText,
    required TextEditingController controller,
    FormFieldValidator? validator,
  }) {
    return TextFormField(
      autovalidateMode: AutovalidateMode.onUserInteraction,
      controller: controller,
      keyboardType: TextInputType.emailAddress,
      validator: validator,
      decoration: InputDecoration(
        prefixIcon: const Icon(Icons.inbox_rounded),
        labelText: labelText,
      ),
    );
  }
}
