import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart'; // Using Google Fonts for consistency if used elsewhere

class ClaimedVouchers extends StatelessWidget {
  const ClaimedVouchers({super.key});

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
          'Claimed Vouchers',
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
                Icons
                    .construction_rounded, // Or Icons.update, Icons.hourglass_empty, etc.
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
                "We're working hard to bring your claimed vouchers here. Stay tuned for updates!",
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
