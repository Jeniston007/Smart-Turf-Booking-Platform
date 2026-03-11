import 'package:flutter/material.dart';
import 'package:turf/screens/manager/manager_edit_account_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:turf/components/loading_progress_indicator.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:turf/theme/theme_provider.dart';
import 'package:get/get.dart';
import 'package:turf/screens/auth/signin_screen.dart';
import 'package:turf/theme/gradiant_elevated_button.dart';
// import 'package:turf/theme/app_color.dart';
import 'package:fluentui_system_icons/fluentui_system_icons.dart';

class ManagerProfile extends StatefulWidget {
  const ManagerProfile({super.key});

  @override
  State<ManagerProfile> createState() => _ManagerProfileState();
}

class _ManagerProfileState extends State<ManagerProfile> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();

  String? _profileImageUrl;
  String? _gender;
  String? _dob;

  bool _profileLoaded = false;

  Future<void> _loadProfile() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final query = await FirebaseFirestore.instance
        .collection('Users')
        .where('email', isEqualTo: user.email)
        .limit(1)
        .get();
    if (query.docs.isNotEmpty) {
      final data = query.docs.first.data();
      _nameController.text = data['name'] ?? '';
      _phoneController.text = data['contact_number'] ?? '';
      _profileImageUrl = data['profile_pic_Url'];
      _gender = data['gender'] ?? '';
      _dob = data['dob'] ?? '';
      _profileLoaded = true;
      setState(() {});
      return;
    }
    // mark loaded even if no doc found to stop loading state
    _profileLoaded = true;
    setState(() {});
  }

  // Editing is done in ManagerEditAccountScreen. No inline save here.

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> signOut() async {
    await FirebaseAuth.instance.signOut();
    Get.back();
    debugPrint('---------Signout Successfully----------');
    Get.offAll(() => const SigninScreen());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Profile',
          style: CustomTextStyle.titleMedium(context).copyWith(
            color: Theme.of(context).colorScheme.onPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const ManagerEditAccountScreen(),
                ),
              );
              // refresh profile after edit
              _loadProfile();
            },
          )
        ],
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              !_profileLoaded
                  ? const Center(child: LoadingProgressIndicator())
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Personal information won't be part of your public profile",
                          style: CustomTextStyle.bodyMedium(context).copyWith(
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Stack(
                          children: [
                            CircleAvatar(
                              radius: 40,
                              backgroundColor: Theme.of(context)
                                  .colorScheme
                                  .surfaceContainer,
                              backgroundImage: _profileImageUrl != null &&
                                      _profileImageUrl!.isNotEmpty
                                  ? NetworkImage(_profileImageUrl!)
                                      as ImageProvider
                                  : null,
                              child: (_profileImageUrl == null ||
                                      _profileImageUrl!.isEmpty)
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
                                onTap: () async {
                                  await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          const ManagerEditAccountScreen(),
                                    ),
                                  );
                                  _loadProfile();
                                },
                                child: CircleAvatar(
                                  radius: 15,
                                  backgroundColor:
                                      Theme.of(context).colorScheme.surface,
                                  child: Icon(
                                    FluentIcons.edit_24_filled,
                                    size: 16,
                                    color:
                                        Theme.of(context).colorScheme.secondary,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        Text(
                          "Name",
                          style: CustomTextStyle.bodyMedium(context).copyWith(
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).colorScheme.onSurface),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _nameController.text.isNotEmpty
                              ? _nameController.text
                              : '-',
                          style: CustomTextStyle.bodyMedium(context).copyWith(
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          "Mobile number",
                          style: CustomTextStyle.bodyMedium(context).copyWith(
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).colorScheme.onSurface),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _phoneController.text.isNotEmpty
                              ? _phoneController.text
                              : '-',
                          style: CustomTextStyle.bodyMedium(context).copyWith(
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          "Email",
                          style: CustomTextStyle.bodyMedium(context).copyWith(
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).colorScheme.onSurface),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          FirebaseAuth.instance.currentUser?.email ?? '-',
                          style: CustomTextStyle.bodyMedium(context).copyWith(
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          "Gender",
                          style: CustomTextStyle.bodyMedium(context).copyWith(
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).colorScheme.onSurface),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _gender != null && _gender!.isNotEmpty
                              ? _gender!
                              : '-',
                          style: CustomTextStyle.bodyMedium(context).copyWith(
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          "Date of birth",
                          style: CustomTextStyle.bodyMedium(context).copyWith(
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).colorScheme.onSurface),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _dob != null && _dob!.isNotEmpty ? _dob! : '-',
                          style: CustomTextStyle.bodyMedium(context).copyWith(
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Theme toggle
                        ListTile(
                          tileColor:
                              Theme.of(context).colorScheme.surfaceContainer,
                          onTap: () {},
                          title: Text(
                            "Theme",
                            style:
                                CustomTextStyle.labelMedium(context).copyWith(
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                          ),
                          trailing: SizedBox(
                              width: MediaQuery.of(context).size.width * 0.08,
                              child: const ThemeSwitch()),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                            side: BorderSide(
                              color: Theme.of(context)
                                  .colorScheme
                                  .surfaceContainerHighest,
                              width: 1.0,
                            ),
                          ),
                        ),

                        const SizedBox(height: 24),

                        // Logout
                        ListTile(
                          tileColor:
                              Theme.of(context).colorScheme.surfaceContainer,
                          onTap: () {
                            showDialog(
                              context: context,
                              builder: (context) => AlertDialog(
                                backgroundColor: Theme.of(context)
                                    .colorScheme
                                    .surfaceContainer,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                title: Text(
                                  "Logout",
                                  style: CustomTextStyle.titleMedium(context)
                                      .copyWith(
                                          fontWeight: FontWeight.bold,
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onSurface),
                                ),
                                content: Text(
                                  "Are you sure?",
                                  style: CustomTextStyle.labelMedium(context)
                                      .copyWith(
                                          fontWeight: FontWeight.bold,
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onSurface),
                                ),
                                actions: [
                                  TextButton(
                                    style: ButtonStyle(
                                      shape: WidgetStateProperty.all(
                                        RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(16),
                                        ),
                                      ),
                                    ),
                                    onPressed: () => Get.back(),
                                    child: Text(
                                      "No",
                                      style:
                                          CustomTextStyle.labelMedium(context)
                                              .copyWith(
                                                  fontWeight: FontWeight.bold,
                                                  color: Theme.of(context)
                                                      .colorScheme
                                                      .onSurface),
                                    ),
                                  ),
                                  GradientButton(
                                    onPressed: () {
                                      signOut();
                                    },
                                    widget: Text(
                                      "Yes",
                                      style:
                                          CustomTextStyle.labelMedium(context)
                                              .copyWith(
                                                  fontWeight: FontWeight.bold,
                                                  color: Theme.of(context)
                                                      .colorScheme
                                                      .onSurface),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                          leading: Icon(
                            FluentIcons.arrow_exit_20_filled,
                            color: Theme.of(context).colorScheme.error,
                          ),
                          title: Text(
                            "Logout",
                            style: CustomTextStyle.bodyMedium(context).copyWith(
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                            side: BorderSide(
                              color: Theme.of(context)
                                  .colorScheme
                                  .surfaceContainerHighest,
                              width: 1.0,
                            ),
                          ),
                        ),
                      ], // end inner Column children
                    ),
            ], // end outer Column children
          ),
        ),
      ),
    );
  }
}
