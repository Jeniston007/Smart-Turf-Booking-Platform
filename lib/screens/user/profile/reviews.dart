import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart'; // Using Google Fonts for consistency if used elsewhere
import 'package:fluentui_system_icons/fluentui_system_icons.dart'; // Example: Using Fluent Icons

class Reviews extends StatelessWidget {
  const Reviews({super.key});

  @override
  Widget build(BuildContext context) {
    // Get the current theme's colors
    final Color iconColor =
        Theme.of(context).colorScheme.primary.withOpacity(0.6);
    final Color textColor =
        Theme.of(context).colorScheme.onSurface.withOpacity(0.6);
    final Color backgroundColor =
        Theme.of(context).scaffoldBackgroundColor; // Adapts to theme

    return Scaffold(
      backgroundColor:
          backgroundColor, // Ensure scaffold background matches theme
      appBar: AppBar(
        title: Text(
          'My Reviews',
          style: GoogleFonts.poppins(
            // Or your app's standard font
            fontWeight: FontWeight.w600,
          ),
        ),
        // Optional: Make AppBar background transparent or match scaffold
        backgroundColor: backgroundColor,
        elevation: 0, // Remove shadow
        foregroundColor:
            Theme.of(context).colorScheme.onSurface, // Icon/text color
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Icon(
                FluentIcons
                    .person_feedback_24_regular, // Icon representing reviews or feedback
                size: 80,
                color: iconColor, // Use theme-based color
              ),
              const SizedBox(height: 24),
              Text(
                'Coming Soon!',
                style: GoogleFonts.poppins(
                  // Or your app's standard font
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context)
                      .colorScheme
                      .primary, // Use primary color for heading
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                "Track all the reviews you've submitted right here. This feature is currently under development.",
                style: GoogleFonts.poppins(
                  // Or your app's standard font
                  fontSize: 15,
                  color: textColor, // Use theme-based text color
                  height: 1.5, // Improves readability
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
