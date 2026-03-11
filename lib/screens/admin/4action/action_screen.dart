import 'package:turf/screens/routes/admin_menu_list.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:flutter/material.dart';

class ActionScreen extends StatefulWidget {
  const ActionScreen({super.key});

  @override
  State<ActionScreen> createState() => _ActionScreenState();
}

class _ActionScreenState extends State<ActionScreen> {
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
        title: const Text("Dashbaord"),
      ),
      body: Center(
        child: Text(
          "Action Screen",
          style: CustomTextStyle.bodyLarge(context)
              .copyWith(color: Theme.of(context).colorScheme.onSurface),
        ),
      ),
    );
  }
}
