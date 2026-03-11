import 'package:turf/screens/routes/admin_menu_controller.dart';
import 'package:turf/screens/routes/admin_menu_list.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class AdminMainScreen extends StatefulWidget {
  const AdminMainScreen({super.key});

  @override
  State<AdminMainScreen> createState() => _AdminMainScreenState();
}

class _AdminMainScreenState extends State<AdminMainScreen> {
  bool isloading = false;

  @override
  Widget build(BuildContext context) {
    double totalWidth = MediaQuery.of(context).size.width;
    SideMenuController sideMenuController = Get.put(SideMenuController());
    return Scaffold(
      body: Row(
        children: [
          if (totalWidth > 800)
            Padding(
              padding: const EdgeInsets.all(10.0),
              child: Drawer(
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
                width: 250,
                child: const AdminMenuList(),
              ),
            ),
          Flexible(
            child: SizedBox(
              child: Obx(
                () => sideMenuController
                    .menupage[sideMenuController.menuindex.value],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
