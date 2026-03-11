import 'dart:io';
import 'package:turf/theme/app_text_theme.dart';
import 'package:turf/theme/gradiant_elevated_button.dart';
import 'package:turf/widgets/back_button.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

class turfSettingsUpdateScreen extends StatefulWidget {
  const turfSettingsUpdateScreen({super.key});

  @override
  State<turfSettingsUpdateScreen> createState() =>
      _turfSettingsUpdateScreenState();
}

class _turfSettingsUpdateScreenState extends State<turfSettingsUpdateScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _businessName = TextEditingController();
  final TextEditingController _websiteUrl = TextEditingController();
  final TextEditingController _linkedinUrl = TextEditingController();
  final TextEditingController _instagramUrl = TextEditingController();
  final TextEditingController _facebookUrl = TextEditingController();
  final TextEditingController _twitterUrl = TextEditingController();
  final TextEditingController _youtubeUrl = TextEditingController();
  final TextEditingController _termsUrl = TextEditingController();
  final TextEditingController _privacyPolicyUrl = TextEditingController();
  final TextEditingController _appVersion = TextEditingController();
  final TextEditingController _appDescription = TextEditingController();
  bool _maintenanceMode = false;
  File? _selectedLogo;
  bool _isLoading = true;
  String? _logoUrl; // Store the downloaded URL separately

  @override
  void initState() {
    super.initState();
    _fetchCompanyData();
  }

  Future<void> _fetchCompanyData() async {
    try {
      String? userEmail = FirebaseAuth.instance.currentUser?.email;

      if (userEmail == null) {
        Get.snackbar('Error', 'No user logged in!',
            snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.red);
        return;
      }

      var querySnapshot = await FirebaseFirestore.instance
          .collection('Company')
          .where('email_id', isEqualTo: userEmail)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        var doc = querySnapshot.docs.first;
        var data = doc.data();
        _businessName.text = data['business_name'] ?? '';
        _websiteUrl.text = data['website_url'] ?? '';
        _linkedinUrl.text = data['linkedin_url'] ?? '';
        _instagramUrl.text = data['instagram_url'] ?? '';
        _facebookUrl.text = data['facebook_url'] ?? '';
        _twitterUrl.text = data['twitter_url'] ?? '';
        _youtubeUrl.text = data['youtube_url'] ?? '';
        _termsUrl.text = data['terms_url'] ?? '';
        _privacyPolicyUrl.text = data['privacyPolicy_url'] ?? '';
        _appVersion.text = data['app_version'] ?? '';
        _appDescription.text = data['app_description'] ?? '';
        _maintenanceMode = data['maintenance_mode'] ?? false;

        if (data['logo_url'] != null) {
          _logoUrl = data['logo_url'];
        }
        setState(() {});
      } else {
        Get.snackbar('Error', 'No company data found for the logged-in user.',
            snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.red);
      }
    } catch (e) {
      Get.snackbar('Error', 'Failed to fetch data: $e',
          snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.red);
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  // UPDATED: Use image_picker for both mobile and web
  Future<void> _pickLogo() async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 512,
        maxHeight: 512,
      );

      if (image != null) {
        // For mobile: use File directly
        if (!kIsWeb) {
          File imageFile = File(image.path);
          await _uploadLogo(imageFile);
        }
        // For web: use the path and upload differently
        else {
          await _uploadLogoForWeb(image);
        }
      }
    } catch (e) {
      Get.snackbar('Error', 'Failed to pick image: $e',
          snackPosition: SnackPosition.BOTTOM);
    }
  }

  // Upload logo for mobile platforms
  Future<void> _uploadLogo(File imageFile) async {
    try {
      setState(() {
        _isLoading = true;
      });

      String fileName =
          'company_logos/${DateTime.now().millisecondsSinceEpoch}_${imageFile.path.split('/').last}';
      Reference storageRef = FirebaseStorage.instance.ref().child(fileName);

      UploadTask uploadTask = storageRef.putFile(imageFile);
      TaskSnapshot snapshot = await uploadTask;
      String downloadUrl = await snapshot.ref.getDownloadURL();

      setState(() {
        _logoUrl = downloadUrl;
        _selectedLogo = imageFile;
      });

      Get.snackbar('Success', 'Logo uploaded successfully!',
          snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.green);
    } catch (e) {
      Get.snackbar('Error', 'Failed to upload logo: $e',
          snackPosition: SnackPosition.BOTTOM);
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  // Upload logo for web platform
  Future<void> _uploadLogoForWeb(XFile image) async {
    try {
      setState(() {
        _isLoading = true;
      });

      // Convert XFile to Uint8List for web
      final bytes = await image.readAsBytes();

      String fileName =
          'company_logos/${DateTime.now().millisecondsSinceEpoch}_${image.name}';
      Reference storageRef = FirebaseStorage.instance.ref().child(fileName);

      UploadTask uploadTask = storageRef.putData(bytes);
      TaskSnapshot snapshot = await uploadTask;
      String downloadUrl = await snapshot.ref.getDownloadURL();

      setState(() {
        _logoUrl = downloadUrl;
      });

      Get.snackbar('Success', 'Logo uploaded successfully!',
          snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.green);
    } catch (e) {
      Get.snackbar('Error', 'Failed to upload logo: $e',
          snackPosition: SnackPosition.BOTTOM);
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _deleteLogo() {
    setState(() {
      _selectedLogo = null;
      _logoUrl = null;
    });
    Get.snackbar('Info', 'Logo deleted',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Theme.of(context).colorScheme.surfaceDim);
  }

  void _submitForm() async {
    if (_formKey.currentState!.validate()) {
      String? userEmail = FirebaseAuth.instance.currentUser?.email;

      if (userEmail == null) {
        Get.snackbar('Error', 'No user logged in!',
            snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.red);
        setState(() {});
        return;
      }

      final companyData = {
        'business_name': _businessName.text,
        'website_url': _websiteUrl.text,
        'linkedin_url': _linkedinUrl.text,
        'instagram_url': _instagramUrl.text,
        'facebook_url': _facebookUrl.text,
        'twitter_url': _twitterUrl.text,
        'youtube_url': _youtubeUrl.text,
        'terms_url': _termsUrl.text,
        'privacyPolicy_url': _privacyPolicyUrl.text,
        'app_version': _appVersion.text,
        'app_description': _appDescription.text,
        'maintenance_mode': _maintenanceMode,
        'logo_url': _logoUrl, // Use the stored URL
        'email_id': userEmail,
        'updated_at': FieldValue.serverTimestamp(),
      };

      try {
        setState(() {
          _isLoading = true;
        });

        var querySnapshot = await FirebaseFirestore.instance
            .collection('Company')
            .where('email_id', isEqualTo: userEmail)
            .get();

        if (querySnapshot.docs.isNotEmpty) {
          var doc = querySnapshot.docs.first;
          await FirebaseFirestore.instance
              .collection('Company')
              .doc(doc.id)
              .update(companyData);

          Get.snackbar('Success', 'Settings updated successfully!',
              snackPosition: SnackPosition.BOTTOM,
              backgroundColor: Colors.green);

          Navigator.pop(context);
        } else {
          Get.snackbar('Error', 'No company data found for the logged-in user.',
              snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.red);
        }
      } catch (e) {
        Get.snackbar('Error', 'Failed to update data: $e',
            snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.red);
      } finally {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: const BackButtonWidget(),
        title: const Text('Bookeymet Settings'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    Wrap(
                      runSpacing: 20,
                      spacing: 20,
                      children: [
                        ListTile(
                          title: Text(
                            'Maintenance Mode',
                            style: CustomTextStyle.labelLarge(context).copyWith(
                                fontWeight: FontWeight.bold,
                                color: Theme.of(context).colorScheme.onSurface),
                          ),
                          trailing: Switch(
                            value: _maintenanceMode,
                            onChanged: (value) {
                              setState(() {
                                _maintenanceMode = value;
                              });
                            },
                          ),
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            GestureDetector(
                              onTap: _pickLogo,
                              child: Container(
                                height: 100,
                                width: 100,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(16),
                                  shape: BoxShape.rectangle,
                                  border: Border.all(
                                    color:
                                        Theme.of(context).colorScheme.outline,
                                    width: 1,
                                  ),
                                ),
                                child: Stack(
                                  children: [
                                    if (_logoUrl != null)
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(16),
                                        child: Image.network(
                                          _logoUrl!,
                                          height: 100,
                                          width: 100,
                                          fit: BoxFit.cover,
                                          errorBuilder:
                                              (context, error, stackTrace) {
                                            return Center(
                                              child: Icon(
                                                FluentIcons.image_20_regular,
                                                size: 40,
                                                color: Theme.of(context)
                                                    .colorScheme
                                                    .outline,
                                              ),
                                            );
                                          },
                                        ),
                                      ),
                                    if (_logoUrl != null)
                                      Positioned(
                                        top: 3,
                                        right: 3,
                                        child: GestureDetector(
                                          onTap: _deleteLogo,
                                          child: CircleAvatar(
                                            backgroundColor: Colors.white,
                                            radius: 15,
                                            child: Icon(
                                              FluentIcons.delete_16_filled,
                                              color: Colors.red,
                                              size: 18,
                                            ),
                                          ),
                                        ),
                                      ),
                                    if (_logoUrl == null)
                                      Center(
                                        child: Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Icon(
                                              FluentIcons.add_20_filled,
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .outline,
                                              size: 30,
                                            ),
                                            Text(
                                              "Upload Logo",
                                              style: CustomTextStyle.labelSmall(
                                                      context)
                                                  .copyWith(
                                                      color: Theme.of(context)
                                                          .colorScheme
                                                          .outline),
                                            ),
                                          ],
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(
                          width: 350,
                          child: TextFormField(
                            controller: _businessName,
                            style: TextStyle(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withOpacity(
                                      0.87), // 👈 color for the input text
                            ),
                            decoration: InputDecoration(
                              labelText: 'Business Name',
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Business name is required';
                              }
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(height: 15),
                        SizedBox(
                          width: 350,
                          child: TextFormField(
                            controller: _appVersion,
                            style: TextStyle(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withOpacity(
                                      0.87), // 👈 color for the input text
                            ),
                            decoration:
                                const InputDecoration(labelText: 'App Version'),
                          ),
                        ),
                        const SizedBox(height: 15),
                        SizedBox(
                          width: 350,
                          child: TextFormField(
                            controller: _appDescription,
                            style: TextStyle(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withOpacity(
                                      0.87), // 👈 color for the input text
                            ),
                            decoration: const InputDecoration(
                                labelText: 'App Description'),
                          ),
                        ),
                        const SizedBox(height: 15),
                        SizedBox(
                          width: 350,
                          child: TextFormField(
                            controller: _websiteUrl,
                            style: TextStyle(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withOpacity(
                                      0.87), // 👈 color for the input text
                            ),
                            decoration:
                                const InputDecoration(labelText: 'Website Url'),
                          ),
                        ),
                        const SizedBox(height: 15),
                        SizedBox(
                          width: 350,
                          child: TextFormField(
                            controller: _linkedinUrl,
                            style: TextStyle(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withOpacity(
                                      0.87), // 👈 color for the input text
                            ),
                            decoration: const InputDecoration(
                                labelText: 'LinkedIn Url'),
                          ),
                        ),
                        const SizedBox(height: 15),
                        SizedBox(
                          width: 350,
                          child: TextFormField(
                            controller: _instagramUrl,
                            style: TextStyle(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withOpacity(
                                      0.87), // 👈 color for the input text
                            ),
                            decoration: const InputDecoration(
                                labelText: 'Instagram Url'),
                          ),
                        ),
                        const SizedBox(height: 15),
                        SizedBox(
                          width: 350,
                          child: TextFormField(
                            controller: _facebookUrl,
                            style: TextStyle(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withOpacity(
                                      0.87), // 👈 color for the input text
                            ),
                            decoration: const InputDecoration(
                                labelText: 'Facebook Url'),
                          ),
                        ),
                        const SizedBox(height: 15),
                        SizedBox(
                          width: 350,
                          child: TextFormField(
                            controller: _twitterUrl,
                            style: TextStyle(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withOpacity(
                                      0.87), // 👈 color for the input text
                            ),
                            decoration:
                                const InputDecoration(labelText: 'Twitter Url'),
                          ),
                        ),
                        const SizedBox(height: 15),
                        SizedBox(
                          width: 350,
                          child: TextFormField(
                            controller: _youtubeUrl,
                            style: TextStyle(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withOpacity(
                                      0.87), // 👈 color for the input text
                            ),
                            decoration:
                                const InputDecoration(labelText: 'YouTube Url'),
                          ),
                        ),
                        const SizedBox(height: 15),
                        SizedBox(
                          width: 350,
                          child: TextFormField(
                            controller: _termsUrl,
                            style: TextStyle(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withOpacity(
                                      0.87), // 👈 color for the input text
                            ),
                            decoration: const InputDecoration(
                                labelText: 'Terms & Conditions Url'),
                          ),
                        ),
                        const SizedBox(height: 15),
                        SizedBox(
                          width: 350,
                          child: TextFormField(
                            controller: _privacyPolicyUrl,
                            style: TextStyle(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withOpacity(
                                      0.87), // 👈 color for the input text
                            ),
                            decoration: const InputDecoration(
                                labelText: 'Privacy Policy Url'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    GradientButton(
                      onPressed: _submitForm,
                      widget: _isLoading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text("Update"),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
