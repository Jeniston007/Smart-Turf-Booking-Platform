import 'package:turf/theme/app_text_theme.dart';
import 'package:turf/theme/theme_provider.dart';
import 'package:turf/widgets/back_button.dart';
import 'package:turf/widgets/scaffold_gradient.dart';
import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';

class UserSettingsScreen extends StatefulWidget {
  const UserSettingsScreen({super.key});

  @override
  State<UserSettingsScreen> createState() => _UserSettingsScreenState();
}

class _UserSettingsScreenState extends State<UserSettingsScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(gradient: scaffoldGradient(context)),
        child: Column(
          children: [
            const SizedBox(height: 50),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Row(
                children: [
                  BackButtonWidget(
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Settings Screen',
                    overflow: TextOverflow.ellipsis,
                    style: CustomTextStyle.titleMedium(context).copyWith(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(
              height: 20,
            ),
            ListTile(
              leading: const Icon(FluentIcons.color_16_filled),
              title: Text(
                'Dark Mode',
                style: CustomTextStyle.titleMedium(context).copyWith(
                  color: Theme.of(context).colorScheme.onSurface,
                  //   fontWeight: FontWeight.bold,
                ),
              ),
              trailing: const ThemeSwitch(),
            ),
          ],
        ),
      ),
    );
  }
}
