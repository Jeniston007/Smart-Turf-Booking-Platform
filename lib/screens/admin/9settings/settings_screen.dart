import 'package:turf/screens/admin/9settings/banner_images.dart';
import 'package:turf/screens/admin/9settings/service_settings/header_video.dart';
import 'package:turf/screens/admin/9settings/service_settings/views/sercive_fee_screen.dart';
import 'package:turf/screens/admin/settings/bookymet_settings_update_screen.dart';
import 'package:turf/screens/routes/admin_menu_list.dart';
import 'package:turf/theme/theme_provider.dart';
import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String selectedBookTypeDropdown = "Choose Type";

  @override
  Widget build(BuildContext context) {
    double totalWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      drawer: totalWidth < 800
          ? const Drawer(
              width: 250,
              child: AdminMenuList(),
            )
          : null,
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(FluentIcons.person_16_filled),
              title: const Text('My Accounts'),
              trailing: const Icon(FluentIcons.arrow_circle_right_24_filled),
              onTap: () {
                Get.toNamed("/adminmyaccountscreen");
              },
            ),
            const Divider(),
            const ListTile(
              leading: Icon(FluentIcons.color_16_filled),
              title: Text('Dark Mode'),
              trailing: ThemeSwitch(),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(FluentIcons.ticket_diagonal_16_filled),
              title: const Text('Banner'),
              trailing: const Icon(FluentIcons.arrow_circle_right_24_filled),
              onTap: () {
                Get.to(const BannerImagesScreen());
              },
            ),
            const Divider(),
            ListTile(
              leading: const Icon(FluentIcons.ticket_diagonal_16_filled),
              title: const Text('Header Video'),
              trailing: const Icon(FluentIcons.arrow_circle_right_24_filled),
              onTap: () {
                Get.to(const HeaderVideoScreen());
              },
            ),
            const Divider(),
            ListTile(
              leading: const Icon(FluentIcons.settings_20_filled),
              title: const Text('Bookeymet Settings'),
              trailing: const Icon(FluentIcons.arrow_circle_right_24_filled),
              onTap: () {
                Get.to(const turfSettingsUpdateScreen());
              },
            ),
            const Divider(),
            ListTile(
              leading: const Icon(FluentIcons.settings_20_filled),
              title: const Text('service Fee Settings'),
              trailing: const Icon(FluentIcons.arrow_circle_right_24_filled),
              onTap: () {
                Get.to(() => ServiceFeeScreen());
              },
            ),
          ],
        ),
      ),
    );
  }
}
