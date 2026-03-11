import 'package:flutter/material.dart';

class ThemeHandler {
  static Color aprimaryColorWithAlpha(BuildContext context) {
    final bool isDarkMode = Theme.of(context).brightness == Brightness.dark;
    return Theme.of(context).colorScheme.surfaceContainer;
  }
}
