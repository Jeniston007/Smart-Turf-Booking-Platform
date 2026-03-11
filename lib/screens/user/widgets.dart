import 'package:turf/theme/app_color.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:flutter/material.dart';

class GameCard extends StatelessWidget {
  const GameCard({super.key, required this.icon, required this.gameName});

  final IconData icon;
  final String gameName;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: SizedBox(
        height: 100,
        width: 70,
        child: Column(
          spacing: 4,
          children: [
            Icon(
              icon,
              color: AppColors.gray,
            ),
            Text(
              gameName,
              style: CustomTextStyle.bodySmall(context).copyWith(
                color: Theme.of(context).colorScheme.onSurface,
              ),
            )
          ],
        ),
      ),
    );
  }
}
