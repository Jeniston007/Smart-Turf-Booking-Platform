import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class ElevatedButtonAppTheme {
  static ElevatedButtonThemeData gradientElevatedButtonTheme() {
    return ElevatedButtonThemeData(
      style: ButtonStyle(
        padding: WidgetStateProperty.all(
          const EdgeInsets.all(16),
        ),
        shape: WidgetStateProperty.all(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        shadowColor: WidgetStateProperty.all(Colors.transparent),
        backgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) {
            return Colors.grey;
          }
          return Colors.transparent;
        }),
        foregroundColor: WidgetStateProperty.all(Colors.white),
        textStyle: WidgetStateProperty.all(
          GoogleFonts.play(
            textStyle: const TextStyle(
              fontSize: 12,
              letterSpacing: 0.5,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }

  static BoxDecoration gradientDecoration({BorderRadius? borderRadius}) {
    return BoxDecoration(
      gradient: const LinearGradient(
        colors: [
          Color.fromARGB(255, 100, 29, 175),
          Color.fromARGB(255, 100, 29, 175),

          // Color.fromARGB(255, 140, 40, 239),
          // Color.fromARGB(255, 140, 40, 239),
        ],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ),
      borderRadius: borderRadius ?? const BorderRadius.all(Radius.circular(16)),
    );
  }
}

class GradientButton extends StatelessWidget {
  final VoidCallback? onPressed; // Changed to nullable
  final Widget widget;
  final Gradient? gradient;
  final double? width;
  final double? height;
  final BorderRadius? borderRadius;
  final EdgeInsets? padding;

  const GradientButton({
    super.key,
    this.onPressed, // Changed from required to optional
    required this.widget,
    this.gradient,
    this.width,
    this.height,
    this.borderRadius,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primary,
        borderRadius: borderRadius ?? BorderRadius.circular(8),
        boxShadow: onPressed != null
            ? [
                BoxShadow(
                  color: Colors.black.withOpacity(0.2),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: ElevatedButton(
        onPressed: onPressed, // Can be null now
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          padding: padding ??
              const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: borderRadius ?? BorderRadius.circular(8),
          ),
          foregroundColor: Theme.of(context).colorScheme.onPrimary,
          disabledForegroundColor:
              Theme.of(context).colorScheme.onSurface.withOpacity(0.38),
          disabledBackgroundColor:
              Theme.of(context).colorScheme.onSurface.withOpacity(0.12),
        ),
        child: widget,
      ),
    );
  }
}
