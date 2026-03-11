import 'package:flutter/material.dart';

LinearGradient scaffoldGradient(BuildContext context) {
  return LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Theme.of(context).colorScheme.surface,
      Theme.of(context).colorScheme.surface,
    ],
  );
}
