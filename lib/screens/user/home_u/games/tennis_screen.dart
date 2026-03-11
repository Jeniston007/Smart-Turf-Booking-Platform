import 'package:turf/theme/app_color.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:turf/widgets/back_button.dart';
import 'package:turf/widgets/scaffold_gradient.dart';
import 'package:flutter/material.dart';

class TennisScreen extends StatefulWidget {
  const TennisScreen({super.key});

  @override
  State<TennisScreen> createState() => _TennisScreenState();
}

class _TennisScreenState extends State<TennisScreen> {
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(gradient: scaffoldGradient(context)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 50),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Row(
              children: [
                const BackButtonWidget(color: AppColors.white),
                const SizedBox(width: 10),
                Text(
                  'Tennis ',
                  overflow: TextOverflow.ellipsis,
                  style: CustomTextStyle.bodyLarge(context).copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
