import 'package:turf/theme/app_text_theme.dart';
import 'package:flutter/material.dart';

class TourMoreViewScreen extends StatefulWidget {
  final String tourDescription;
  const TourMoreViewScreen({super.key, required this.tourDescription});

  @override
  State<TourMoreViewScreen> createState() => _TourMoreViewScreenState();
}

class _TourMoreViewScreenState extends State<TourMoreViewScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Description"),
      ),
      body: Padding(
        padding: const EdgeInsets.all(15.0),
        child: Column(
          children: [
            const SizedBox(
              height: 10,
            ),
            Text(
              widget.tourDescription,
              style: CustomTextStyle.labelMedium(context).copyWith(
                color: Theme.of(context).colorScheme.onSurface,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
