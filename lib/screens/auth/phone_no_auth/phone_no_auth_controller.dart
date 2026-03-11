import 'dart:async';
import 'dart:developer';

import 'package:turf/screens/auth/checking_auth.dart';
import 'package:turf/screens/auth/phone_no_auth/email_setup.dart';
import 'package:turf/screens/auth/phone_no_auth/k_otp_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class PhoneNoAuthController extends GetxController {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  var isLoading = false.obs;
  var phoneNumber = ''.obs;
  var email = ''.obs;
  var verificationId = ''.obs;
  var otpCode = ''.obs;
  var timerSeconds = 30.obs;
  var canResend = false.obs;

  final phoneController = TextEditingController();

  final otp1Controller = TextEditingController();
  final otp2Controller = TextEditingController();
  final otp3Controller = TextEditingController();
  final otp4Controller = TextEditingController();
  final otp5Controller = TextEditingController();
  final otp6Controller = TextEditingController();

  final emailController = TextEditingController();

  // Focus nodes for OTP fields
  final otp1Focus = FocusNode();
  final otp2Focus = FocusNode();
  final otp3Focus = FocusNode();
  final otp4Focus = FocusNode();
  final otp5Focus = FocusNode();
  final otp6Focus = FocusNode();

  // Timer for resend functionality
  Timer? timer;

  @override
  void onClose() {
    phoneController.dispose();
    otp1Controller.dispose();
    otp2Controller.dispose();
    otp3Controller.dispose();
    otp4Controller.dispose();
    otp5Controller.dispose();
    otp6Controller.dispose();
    otp1Focus.dispose();
    otp2Focus.dispose();
    otp3Focus.dispose();
    otp4Focus.dispose();
    otp5Focus.dispose();
    otp6Focus.dispose();
    timer?.cancel();
    super.onClose();
  }

  // Get complete OTP
  String get completeOTP {
    return otp1Controller.text +
        otp2Controller.text +
        otp3Controller.text +
        otp4Controller.text +
        otp5Controller.text +
        otp6Controller.text;
  }

  // Clear OTP fields
  void clearOTP() {
    otp1Controller.clear();
    otp2Controller.clear();
    otp3Controller.clear();
    otp4Controller.clear();
    otp5Controller.clear();
    otp6Controller.clear();
  }

  // Start countdown timer
  void startTimer() {
    timerSeconds.value = 30;
    canResend.value = false;

    timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (timerSeconds.value > 0) {
        timerSeconds.value--;
      } else {
        canResend.value = true;
        timer.cancel();
      }
    });
  }

  // Send OTP to phone number - MANUAL VERIFICATION ONLY
  Future<void> sendOTP() async {
    // Validate phone number before setting isLoading
    phoneNumber.value = phoneController.text.trim();
    if (phoneNumber.value.isEmpty || phoneNumber.value.length < 10) {
      Get.snackbar("Error", "Please enter a valid 10-digit phone number.");
      return;
    }

    try {
      isLoading.value = true;

      String formattedPhone = phoneNumber.value;
      if (!formattedPhone.startsWith('+')) {
        formattedPhone = '+91$formattedPhone';
      }

      await FirebaseAuth.instance.verifyPhoneNumber(
        phoneNumber: formattedPhone,
        timeout: const Duration(seconds: 120),
        // DISABLED: Auto-verification - force manual OTP entry
        verificationCompleted: (phoneAuthCredential) async {
          // Do nothing - user must manually enter OTP
          log("Auto-verification disabled. User must enter OTP manually.");
        },
        verificationFailed: (FirebaseAuthException e) {
          log("Verification Failed: ${e.message}");
          isLoading.value = false;

          String errorMessage = "Phone verification failed";
          if (e.code == 'too-many-requests') {
            errorMessage =
                "Too many requests. Please try again after some time.";
          } else if (e.code == 'invalid-phone-number') {
            errorMessage =
                "Invalid phone number format. Please check and try again.";
          } else {
            errorMessage = e.message ?? "Verification failed. Try again.";
          }

          Get.snackbar("Error", errorMessage);
        },
        codeSent: (String verificationIdReceived, int? resendToken) {
          verificationId.value = verificationIdReceived;
          isLoading.value = false;
          startTimer();
          // Navigate to OTP screen
          Get.to(() => const OtpScreen());
          Get.snackbar(
            'Success',
            'OTP sent to ${phoneController.text}',
            snackPosition: SnackPosition.BOTTOM,
            backgroundColor: Colors.green.shade100,
            colorText: Colors.green.shade800,
          );
        },
        codeAutoRetrievalTimeout: (String verificationIdReceived) {
          print('Auto retrieval timeout');
          verificationId.value = verificationIdReceived;
          isLoading.value = false;
        },
        forceResendingToken: null,
      );
    } catch (e) {
      isLoading.value = false;
      print('Error sending OTP: $e');
      Get.snackbar(
        'Error',
        'Failed to send OTP. Please try again.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.shade100,
        colorText: Colors.red.shade800,
      );
    }
  }

  // Verify OTP - Manual entry only
  Future<void> verifyOTP() async {
    String otp = completeOTP;
    if (otp.length != 6) {
      Get.snackbar(
        'Error',
        'Please enter complete 6-digit OTP',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.shade100,
        colorText: Colors.red.shade800,
      );
      return;
    }

    isLoading.value = true;

    try {
      PhoneAuthCredential credential = PhoneAuthProvider.credential(
        verificationId: verificationId.value,
        smsCode: otp,
      );

      await signInWithCredential(credential);
    } catch (e) {
      isLoading.value = false;
      Get.snackbar(
        'Error',
        'Invalid OTP. Please try again.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.shade100,
        colorText: Colors.red.shade800,
      );
    }
  }

  Future<void> signInWithCredential(PhoneAuthCredential credential) async {
    try {
      UserCredential userCredential =
          await _auth.signInWithCredential(credential);
      User? user = userCredential.user;

      if (user != null) {
        // Show success message
        Get.snackbar(
          'Success',
          'Phone number verified successfully!',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.green.shade100,
          colorText: Colors.green.shade800,
        );

        // First, check if user exists by UID
        final userDoc = await _firestore
            .collection('Users')
            .where('uid', isEqualTo: user.uid)
            .limit(1)
            .get();

        if (userDoc.docs.isEmpty) {
          print('User not found in Firestore by UID');

          // Check if Firebase user has email (for phone auth, this will usually be null)
          if (user.email == null || user.email!.isEmpty) {
            print('No email found in Firebase Auth, navigating to email setup');
            isLoading.value = false;
            // If email is not set, navigate to email setup screen
            Get.off(() => EmailSetup(
                phoneNumber: user.phoneNumber ?? '', disableSkip: true));
          } else {
            print(
                'Email found in Firebase Auth: ${user.email}, checking if user exists by email');
            // Check if user exists by email
            final getUserDoc = await _firestore
                .collection('Users')
                .where('email', isEqualTo: user.email)
                .limit(1)
                .get();

            if (getUserDoc.docs.isNotEmpty) {
              print('User found by email, updating contact number');
              // User exists by email, update contact number
              await getUserDoc.docs.first.reference.update({
                'contact_number': user.phoneNumber,
                'uid': user.uid,
              });
              print('User signed in with phone number: ${user.phoneNumber}');
              isLoading.value = false;
              Get.offAll(() => const CheckingAuth());
            } else {
              print(
                  'User not found by email either, navigating to email setup');
              isLoading.value = false;
              // User doesn't exist by email either, go to email setup
              Get.off(() => EmailSetup(
                  phoneNumber: user.phoneNumber ?? '', disableSkip: true));
            }
          }
        } else {
          print(
              'User found in Firestore by UID, checking if email exists in document');
          // User document exists, check if email field exists and is not empty
          final userData = userDoc.docs.first.data();
          final String? userEmail = userData['email'];

          if (userEmail == null || userEmail.isEmpty) {
            print(
                'Email not found in user document, navigating to email setup');
            isLoading.value = false;
            // Email doesn't exist in Firestore document, navigate to email setup
            Get.off(() => EmailSetup(
                phoneNumber: user.phoneNumber ?? '', disableSkip: true));
          } else {
            print(
                'Email found in user document: $userEmail, proceeding to app');
            isLoading.value = false;
            // Both phone and email exist, navigate to home
            Get.offAll(() => const CheckingAuth());
          }
        }
      } else {
        print('User is null after sign-in');
        isLoading.value = false;
        Get.snackbar(
          'Error',
          'Authentication failed. Please try again.',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red.shade100,
          colorText: Colors.red.shade800,
        );
      }
    } catch (e) {
      isLoading.value = false;
      print('Sign in with credential error: $e');

      String errorMessage = 'Authentication failed. Please try again.';
      if (e is FirebaseAuthException) {
        switch (e.code) {
          case 'invalid-verification-code':
            errorMessage = 'Invalid verification code';
            break;
          case 'invalid-verification-id':
            errorMessage = 'Invalid verification ID';
            break;
          default:
            errorMessage = e.message ?? 'Authentication failed';
        }
      }

      Get.snackbar(
        'Authentication Error',
        errorMessage,
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.shade100,
        colorText: Colors.red.shade800,
      );
    }
  }

  Future<void> emailSetup() async {
    try {
      final User? user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        String email = emailController.text.trim();

        // Update or create user document in Firestore
        final userDoc = await FirebaseFirestore.instance
            .collection('Users')
            .where('uid', isEqualTo: user.uid)
            .limit(1)
            .get();

        if (userDoc.docs.isNotEmpty) {
          // Update existing document
          await userDoc.docs.first.reference.update({
            'email': email,
            'updated_at': FieldValue.serverTimestamp(),
          });
          print('Updated existing user document with email: $email');
        } else {
          // Create new document
          await FirebaseFirestore.instance
              .collection('Users')
              .doc(user.uid)
              .set({
            'uid': user.uid,
            'email': email,
            'contact_number': user.phoneNumber ?? '',
            'user_type': 'User',
            'supercoin': 1000,
            'city': '',
            'name': user.displayName ?? '',
            'profile_pic_Url': user.photoURL ?? '',
            'created_at': FieldValue.serverTimestamp(),
            'updated_at': FieldValue.serverTimestamp(),
            'dob': '',
            'gender': '',
            'fav_sport': '',
          });
          print('Created new user document with email: $email');
        }

        Get.offAll(() => const CheckingAuth());
      }
    } catch (e) {
      print('Email setup error: $e');
      Get.snackbar(
        "Error",
        "Failed to setup email. Please try again.",
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }

  // Resend OTP
  Future<void> resendOTP() async {
    if (canResend.value) {
      clearOTP();
      await sendOTP();
    }
  }
}
