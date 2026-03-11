import 'package:turf/screens/auth/signin_screen.dart';
import 'package:turf/screens/routes/admin_menu_controller.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:turf/theme/gradiant_elevated_button.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class AdminMenuList extends StatefulWidget {
  const AdminMenuList({super.key});

  @override
  State<AdminMenuList> createState() => _AdminMenuListState();
}

class _AdminMenuListState extends State<AdminMenuList> {
  Future signOut() async {
    await FirebaseAuth.instance.signOut();
    Get.back();
    debugPrint('---------Signout Successfully----------');
    Get.offAll(() => const SigninScreen());
  }

  @override
  Widget build(BuildContext context) {
    final double totalWidth = MediaQuery.of(context).size.width;
    final SideMenuController sideMenuController = Get.put(SideMenuController());

    void updateMenuIndex(int index) {
      if (totalWidth > 800) {
        sideMenuController.menuindex.value = index;
      } else {
        Get.back();
        sideMenuController.menuindex.value = index;
      }
    }

    return Obx(
      () => Stack(
        children: [
          ListView(
            children: [
              const SizedBox(height: 20),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                alignment: WrapAlignment.start,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: SizedBox(
                      height: 70,
                      width: 80,
                      child: Image.network(
                        "https://firebasestorage.googleapis.com/v0/b/turf.firebasestorage.app/o/company_logos%2FIMG_8284.png?alt=media&token=c07a52c0-6dce-44ae-987d-01116e598dc8",
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  Text(
                    "turf",
                    style: CustomTextStyle.titleLarge(context).copyWith(
                        color: Theme.of(context).colorScheme.onSurface),
                  )
                ],
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 20),
                    _buildMenuTile(
                      context,
                      title: "Dashboard",
                      icon: FluentIcons.board_24_filled,
                      isSelected: sideMenuController.menuindex.value == 0,
                      onTap: () => updateMenuIndex(0),
                    ),
                    const SizedBox(height: 5),
                    _buildMenuTile(
                      context,
                      title: "Turfs",
                      icon: FluentIcons.building_government_24_filled,
                      isSelected: sideMenuController.menuindex.value == 1,
                      onTap: () => updateMenuIndex(1),
                    ),
                    const SizedBox(height: 5),
                    _buildMenuTile(
                      context,
                      title: "Users",
                      icon: FluentIcons.people_community_20_filled,
                      isSelected: sideMenuController.menuindex.value == 2,
                      onTap: () => updateMenuIndex(2),
                    ),
                    const SizedBox(height: 5),
                    _buildMenuTile(
                      context,
                      title: "Notifications",
                      icon: FluentIcons.alert_24_filled,
                      isSelected: sideMenuController.menuindex.value == 3,
                      onTap: () => updateMenuIndex(3),
                    ),
                    const SizedBox(height: 5),
                    _buildMenuTile(
                      context,
                      title: "Subscription",
                      icon: FluentIcons.text_subscript_20_filled,
                      isSelected: sideMenuController.menuindex.value == 4,
                      onTap: () => updateMenuIndex(4),
                    ),
                    const SizedBox(height: 5),
                    _buildMenuTile(
                      context,
                      title: "Marketing Promotion",
                      icon: FluentIcons.megaphone_24_filled,
                      isSelected: sideMenuController.menuindex.value == 5,
                      onTap: () => updateMenuIndex(5),
                    ),
                    const SizedBox(height: 5),
                    _buildMenuTile(
                      context,
                      title: "Booking",
                      icon: FluentIcons.board_24_filled,
                      isSelected: sideMenuController.menuindex.value == 6,
                      onTap: () => updateMenuIndex(6),
                    ),
                    const SizedBox(height: 5),
                    _buildMenuTile(
                      context,
                      title: "Settings",
                      icon: FluentIcons.settings_20_filled,
                      isSelected: sideMenuController.menuindex.value == 7,
                      onTap: () => updateMenuIndex(7),
                    ),
                    const SizedBox(height: 5),
                    _buildMenuTile(
                      context,
                      title: "Help/Support",
                      icon: FluentIcons.person_support_20_filled,
                      isSelected: sideMenuController.menuindex.value == 8,
                      onTap: () => updateMenuIndex(8),
                    ),
                    const SizedBox(height: 5),
                    _buildMenuTile(
                      context,
                      title: "cancellations/refunds",
                      icon: FluentIcons.calendar_cancel_16_regular,
                      isSelected: sideMenuController.menuindex.value == 9,
                      onTap: () => updateMenuIndex(9),
                    ),
                    const SizedBox(height: 5),
                    _buildLogoutTile(context),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Container _buildMenuTile(
    BuildContext context, {
    required String title,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        gradient: isSelected
            ? const LinearGradient(
                colors: [
                  Color.fromARGB(255, 176, 98, 255),
                  Color.fromARGB(255, 140, 40, 239),
                  Color.fromARGB(255, 134, 39, 230),
                  Color.fromARGB(255, 126, 35, 218),
                  Color.fromARGB(255, 105, 27, 182),
                  Color.fromARGB(255, 90, 24, 154),
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              )
            : null,
        borderRadius: BorderRadius.circular(16),
      ),
      child: ListTile(
        title: Text(
          title,
          style: CustomTextStyle.titleMedium(context).copyWith(
            fontWeight: FontWeight.w700,
            color: isSelected
                ? Colors.white
                : Theme.of(context).colorScheme.secondary,
          ),
        ),
        leading: Icon(
          icon,
          color: isSelected
              ? Colors.white
              : Theme.of(context).colorScheme.secondary,
        ),
        onTap: onTap,
        selected: isSelected,
      ),
    );
  }

  ListTile _buildLogoutTile(BuildContext context) {
    return ListTile(
      title: Text(
        "Logout",
        style: CustomTextStyle.titleMedium(context).copyWith(
          color: Theme.of(context).colorScheme.error,
        ),
      ),
      leading: Icon(
        FluentIcons.arrow_exit_20_filled,
        color: Theme.of(context).colorScheme.error,
      ),
      onTap: () {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Text(
              "Logout",
              style: CustomTextStyle.titleMedium(context)
                  .copyWith(color: Theme.of(context).colorScheme.onSurface),
            ),
            content: Text(
              "Are you sure?",
              style: CustomTextStyle.labelMedium(context)
                  .copyWith(color: Theme.of(context).colorScheme.onSurface),
            ),
            actions: [
              TextButton(
                style: ButtonStyle(
                  shape: WidgetStateProperty.all(
                    RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
                onPressed: () => Get.back(),
                child: Text(
                  "No",
                  style: CustomTextStyle.labelLarge(context)
                      .copyWith(color: Theme.of(context).colorScheme.onSurface),
                ),
              ),
              GradientButton(
                onPressed: () {
                  signOut();
                },
                widget: const Text(
                  "Yes",
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
