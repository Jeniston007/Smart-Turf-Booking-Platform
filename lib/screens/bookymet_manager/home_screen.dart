import 'package:turf/theme/app_text_theme.dart';
import 'package:flutter/material.dart';

class turfManagerHomeScreen extends StatelessWidget {
  const turfManagerHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Home Screen'),
      ),
      body: Center(
        child: Text(
          'turf Manager',
          style: CustomTextStyle.bodyMedium(context).copyWith(
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
      ),
    );
  }
}
