import 'package:turf/screens/onboarding/onboarding_screen.dart';
import 'package:turf/theme/gradiant_elevated_button.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/route_manager.dart';

class TestSampleMainScreen extends StatefulWidget {
  const TestSampleMainScreen({super.key});

  @override
  State<TestSampleMainScreen> createState() => _TestSampleMainScreenState();
}

class _TestSampleMainScreenState extends State<TestSampleMainScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: GradientButton(
          onPressed: () {
            FirebaseAuth.instance.signOut();
            Get.offAll(() => const OnboardingScreen());
          },
          widget: const Text("Out"),
        ),
      ),
    );
  }
}
