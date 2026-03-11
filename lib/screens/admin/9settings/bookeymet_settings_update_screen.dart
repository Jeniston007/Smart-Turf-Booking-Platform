// ignore_for_file: avoid_web_libraries_in_flutter

import 'dart:io';

import 'package:flutter/material.dart';
// import 'dart:html' as html;

class BookeymetSettingsUpdateScreen extends StatefulWidget {
  const BookeymetSettingsUpdateScreen({super.key});

  @override
  State<BookeymetSettingsUpdateScreen> createState() =>
      _BookeymetSettingsUpdateScreenState();
}

class _BookeymetSettingsUpdateScreenState
    extends State<BookeymetSettingsUpdateScreen> {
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

  @override
  void initState() {
    super.initState();
    // _fetchCompanyData();
  }

  // Future<void> _fetchCompanyData() async {
  //   try {
  //     String? userEmail = FirebaseAuth.instance.currentUser?.email;

  //     if (userEmail == null) {
  //       Get.snackbar('Error', 'No user logged in!',
  //           snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.red);
  //       return;
  //     }

  //     var querySnapshot = await FirebaseFirestore.instance
  //         .collection('Company')
  //         .where('email_id', isEqualTo: userEmail)
  //         .get();

  //     if (querySnapshot.docs.isNotEmpty) {
  //       var doc = querySnapshot.docs.first;
  //       var data = doc.data();
  //       _businessName.text = data['business_name'] ?? '';
  //       _websiteUrl.text = data['website_url'] ?? '';
  //       _linkedinUrl.text = data['linkedin_url'] ?? '';
  //       _instagramUrl.text = data['instagram_url'] ?? '';
  //       _facebookUrl.text = data['facebook_url'] ?? '';
  //       _twitterUrl.text = data['twitter_url'] ?? '';
  //       _youtubeUrl.text = data['youtube_url'] ?? '';
  //       _termsUrl.text = data['terms_url'] ?? '';
  //       _privacyPolicyUrl.text = data['privacyPolicy_url'] ?? '';
  //       _appVersion.text = data['app_version'] ?? '';
  //       _appDescription.text = data['app_description'] ?? '';
  //       _maintenanceMode = data['maintenance_mode'] ?? false;

  //       if (data['logo_url'] != null) {
  //         _selectedLogo = File(data['logo_url']);
  //       }
  //       setState(() {});
  //     } else {
  //       Get.snackbar('Error', 'No company data found for the logged-in user.',
  //           snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.red);
  //     }
  //   } catch (e) {
  //     Get.snackbar('Error', 'Failed to fetch data: $e',
  //         snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.red);
  //   } finally {
  //     setState(() {
  //       _isLoading = false;
  //     });
  //   }
  // }

  // Future<void> _pickLogo() async {
  //   final html.FileUploadInputElement uploadInput =
  //       html.FileUploadInputElement()..accept = 'image/*';

  //   uploadInput.click();

  //   uploadInput.onChange.listen((e) async {
  //     final files = uploadInput.files;
  //     if (files?.isEmpty ?? true) {
  //       Get.snackbar('Error', 'No image selected',
  //           snackPosition: SnackPosition.BOTTOM);
  //       return;
  //     }

  //     try {
  //       final html.File selectedFile = files!.first;

  //       final reader = html.FileReader();
  //       reader.readAsArrayBuffer(selectedFile);

  //       reader.onLoadEnd.listen((e) async {
  //         final uint8List = reader.result as Uint8List;
  //         final base64Image = base64Encode(uint8List);

  //         String fileName =
  //             'company_logos/${DateTime.now().millisecondsSinceEpoch}_${selectedFile.name}';
  //         Reference storageRef = FirebaseStorage.instance.ref().child(fileName);

  //         // Upload the image data
  //         UploadTask uploadTask = storageRef.putData(uint8List);
  //         TaskSnapshot snapshot = await uploadTask;
  //         String downloadUrl = await snapshot.ref.getDownloadURL();

  //         setState(() {
  //           _selectedLogo =
  //               File(downloadUrl); // You can update _selectedLogo as needed
  //         });

  //         Get.snackbar('Success', 'Logo uploaded successfully!',
  //             snackPosition: SnackPosition.BOTTOM,
  //             backgroundColor: Colors.green);
  //       });
  //     } catch (e) {
  //       debugPrint(e.toString());
  //       Get.snackbar('Error', 'Failed to upload logo: $e',
  //           snackPosition: SnackPosition.BOTTOM);
  //     }
  //   });
  // }

  // void _deleteLogo() {
  //   setState(() {
  //     // _selectedLogo = null;
  //   });
  //   Get.snackbar('Info', 'Logo deleted',
  //       snackPosition: SnackPosition.BOTTOM,
  //       backgroundColor: Theme.of(context).colorScheme.surfaceDim);
  // }

  // void _submitForm() async {
  //   // Check if the platform is Windows before proceeding
  //   if (kIsWeb) {
  //     if (_formKey.currentState!.validate()) {
  //       String? userEmail = FirebaseAuth.instance.currentUser?.email;

  //       if (userEmail == null) {
  //         Get.snackbar('Error', 'No user logged in!',
  //             snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.red);
  //         setState(() {});
  //         return;
  //       }

  //       final companyData = {
  //         'business_name': _businessName.text,
  //         'website_url': _websiteUrl.text,
  //         'linkedin_url': _linkedinUrl.text,
  //         'instagram_url': _instagramUrl.text,
  //         'facebook_url': _facebookUrl.text,
  //         'twitter_url': _twitterUrl.text,
  //         'youtube_url': _youtubeUrl.text,
  //         'terms_url': _termsUrl.text,
  //         'privacyPolicy_url': _privacyPolicyUrl.text,
  //         'app_version': _appVersion.text,
  //         'app_description': _appDescription.text,
  //         'maintenance_mode': _maintenanceMode,
  //         'logo_url': _selectedLogo?.path,
  //         'email_id': userEmail,
  //         'updated_at': FieldValue.serverTimestamp(),
  //       };

  //       try {
  //         var querySnapshot = await FirebaseFirestore.instance
  //             .collection('Company')
  //             .where('email_id', isEqualTo: userEmail)
  //             .get();

  //         if (querySnapshot.docs.isNotEmpty) {
  //           var doc = querySnapshot.docs.first;
  //           await FirebaseFirestore.instance
  //               .collection('Company')
  //               .doc(doc.id)
  //               .update(companyData);

  //           Get.snackbar('Success', 'Settings updated successfully!',
  //               snackPosition: SnackPosition.BOTTOM,
  //               backgroundColor: Colors.green);

  //           Navigator.pop(context);
  //         } else {
  //           Get.snackbar(
  //               'Error', 'No company data found for the logged-in user.',
  //               snackPosition: SnackPosition.BOTTOM,
  //               backgroundColor: Colors.red);
  //         }
  //       } catch (e) {
  //         Get.snackbar('Error', 'Failed to update data: $e',
  //             snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.red);
  //       } finally {
  //         setState(() {});
  //       }
  //     }
  //   } else {
  //     Get.snackbar('Error', 'Form can only be submitted on Windows.',
  //         snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.red);
  //   }
  // }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        // appBar: AppBar(
        //   leading:  BackButtonWidget(),
        //   title: const Text('Bookeymet Settings'),
        // ),
        // body: _isLoading
        //     ? const Center(child: CircularProgressIndicator())
        //     : SingleChildScrollView(
        //         padding: const EdgeInsets.all(16.0),
        //         child: Form(
        //           key: _formKey,
        //           child: Column(
        //             children: [
        //               Wrap(
        //                 runSpacing: 20,
        //                 spacing: 20,
        //                 children: [
        //                   ListTile(
        //                     title: Text(
        //                       'Maintenance Mode',
        //                       style: CustomTextStyle.labelLarge(context).copyWith(
        //                           fontWeight: FontWeight.bold,
        //                           color: Theme.of(context).colorScheme.onSurface),
        //                     ),
        //                     trailing: Switch(
        //                       value: _maintenanceMode,
        //                       onChanged: (value) {
        //                         setState(() {
        //                           _maintenanceMode = value;
        //                         });
        //                       },
        //                     ),
        //                   ),
        //                   Row(
        //                     mainAxisAlignment: MainAxisAlignment.center,
        //                     children: [
        //                       GestureDetector(
        //                         onTap: _pickLogo,
        //                         child: Container(
        //                           height: 100,
        //                           width: 100,
        //                           decoration: BoxDecoration(
        //                             borderRadius: BorderRadius.circular(16),
        //                             shape: BoxShape.rectangle,
        //                           ),
        //                           child: Stack(
        //                             children: [
        //                               if (_selectedLogo != null)
        //                                 Image.network(
        //                                   _selectedLogo!.path,
        //                                   height: 100,
        //                                   width: 100,
        //                                   fit: BoxFit.cover,
        //                                 ),
        //                               if (_selectedLogo != null)
        //                                 Positioned(
        //                                   top: 3,
        //                                   right: 3,
        //                                   child: GestureDetector(
        //                                     onTap: _deleteLogo,
        //                                     child: const CircleAvatar(
        //                                       backgroundColor: Colors.white,
        //                                       radius: 15,
        //                                       child: Icon(
        //                                         FluentIcons.delete_16_filled,
        //                                         color: Colors.black,
        //                                       ),
        //                                     ),
        //                                   ),
        //                                 ),
        //                               if (_selectedLogo == null)
        //                                 Center(
        //                                   child: Text(
        //                                     "Upload Logo",
        //                                     style: CustomTextStyle.labelLarge(
        //                                             context)
        //                                         .copyWith(
        //                                             color: Theme.of(context)
        //                                                 .colorScheme
        //                                                 .surface),
        //                                   ),
        //                                 ),
        //                             ],
        //                           ),
        //                         ),
        //                       ),
        //                     ],
        //                   ),
        //                   SizedBox(
        //                     width: 350,
        //                     child: TextFormField(
        //                       controller: _businessName,
        //                       decoration: const InputDecoration(
        //                           labelText: 'Business Name'),
        //                       validator: (value) {
        //                         if (value == null || value.isEmpty) {
        //                           return 'Business name is required';
        //                         }
        //                         return null;
        //                       },
        //                     ),
        //                   ),
        //                   const SizedBox(height: 15),
        //                   SizedBox(
        //                     width: 350,
        //                     child: TextFormField(
        //                       controller: _appVersion,
        //                       decoration:
        //                           const InputDecoration(labelText: 'App Version'),
        //                     ),
        //                   ),
        //                   const SizedBox(height: 15),
        //                   SizedBox(
        //                     width: 350,
        //                     child: TextFormField(
        //                       controller: _appDescription,
        //                       decoration: const InputDecoration(
        //                           labelText: 'App Description'),
        //                     ),
        //                   ),
        //                   const SizedBox(height: 15),
        //                   SizedBox(
        //                     width: 350,
        //                     child: TextFormField(
        //                       controller: _websiteUrl,
        //                       decoration:
        //                           const InputDecoration(labelText: 'Website Url'),
        //                     ),
        //                   ),
        //                   const SizedBox(height: 15),
        //                   SizedBox(
        //                     width: 350,
        //                     child: TextFormField(
        //                       controller: _linkedinUrl,
        //                       decoration: const InputDecoration(
        //                           labelText: 'LinkedIn Url'),
        //                     ),
        //                   ),
        //                   const SizedBox(height: 15),
        //                   SizedBox(
        //                     width: 350,
        //                     child: TextFormField(
        //                       controller: _instagramUrl,
        //                       decoration: const InputDecoration(
        //                           labelText: 'Instagram Url'),
        //                     ),
        //                   ),
        //                   const SizedBox(height: 15),
        //                   SizedBox(
        //                     width: 350,
        //                     child: TextFormField(
        //                       controller: _facebookUrl,
        //                       decoration: const InputDecoration(
        //                           labelText: 'Facebook Url'),
        //                     ),
        //                   ),
        //                   const SizedBox(height: 15),
        //                   SizedBox(
        //                     width: 350,
        //                     child: TextFormField(
        //                       controller: _twitterUrl,
        //                       decoration:
        //                           const InputDecoration(labelText: 'Twitter Url'),
        //                     ),
        //                   ),
        //                   const SizedBox(height: 15),
        //                   SizedBox(
        //                     width: 350,
        //                     child: TextFormField(
        //                       controller: _youtubeUrl,
        //                       decoration:
        //                           const InputDecoration(labelText: 'YouTube Url'),
        //                     ),
        //                   ),
        //                   const SizedBox(height: 15),
        //                   SizedBox(
        //                     width: 350,
        //                     child: TextFormField(
        //                       controller: _termsUrl,
        //                       decoration: const InputDecoration(
        //                           labelText: 'Terms & Conditions Url'),
        //                     ),
        //                   ),
        //                   const SizedBox(height: 15),
        //                   SizedBox(
        //                     width: 350,
        //                     child: TextFormField(
        //                       controller: _privacyPolicyUrl,
        //                       decoration: const InputDecoration(
        //                           labelText: 'Privacy Policy Url'),
        //                     ),
        //                   ),
        //                   if (_isLoading)
        //                     const Center(
        //                       child: CircularProgressIndicator(),
        //                     ),
        //                 ],
        //               ),
        //               const SizedBox(height: 18),
        //               GradientButton(
        //                 onPressed: _submitForm,
        //                 widget: const Text("Update"),
        //               ),
        //             ],
        //           ),
        //         ),
        //       ),
        );
  }
}
