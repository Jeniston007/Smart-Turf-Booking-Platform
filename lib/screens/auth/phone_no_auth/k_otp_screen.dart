import 'package:turf/screens/auth/phone_no_auth/phone_no_auth_controller.dart';
import 'package:turf/theme/app_color.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

class OtpScreen extends StatelessWidget {
  const OtpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final PhoneNoAuthController authController =
        Get.find<PhoneNoAuthController>();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          "OTP Verification",
          style: CustomTextStyle.bodyLarge(context).copyWith(
            color: Theme.of(context).colorScheme.onSurface,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SafeArea(
        child: SizedBox(
          width: double.infinity,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SingleChildScrollView(
              child: Column(
                children: [
                  const SizedBox(height: 16),
                  Text("OTP Verification",
                      style: CustomTextStyle.bodyMedium(context).copyWith(
                          color: Theme.of(context).colorScheme.onSurface,
                          fontWeight: FontWeight.bold,
                          fontSize: 20)),
                  const SizedBox(height: 8),
                  Obx(() => Text(
                        "We sent your code to ${authController.phoneNumber.value}\nThis code will expire in 00:${authController.timerSeconds.value.toString().padLeft(2, '0')}",
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Color(0xFF757575)),
                      )),
                  SizedBox(height: MediaQuery.of(context).size.height * 0.1),
                  const OtpForm(),
                  SizedBox(height: MediaQuery.of(context).size.height * 0.2),
                  Obx(() => TextButton(
                        onPressed: authController.canResend.value
                            ? authController.resendOTP
                            : null,
                        child: Text(
                          authController.canResend.value
                              ? "Resend OTP Code"
                              : "Resend in ${authController.timerSeconds.value}s",
                          style: TextStyle(
                            color: authController.canResend.value
                                ? AppColors.tertiary3
                                : const Color(0xFF757575),
                          ),
                        ),
                      )),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

const authOutlineInputBorder = OutlineInputBorder(
  borderSide: BorderSide(color: Color(0xFF757575)),
  borderRadius: BorderRadius.all(Radius.circular(12)),
);

class OtpForm extends StatelessWidget {
  const OtpForm({super.key});

  @override
  Widget build(BuildContext context) {
    final PhoneNoAuthController authController =
        Get.find<PhoneNoAuthController>();

    return Form(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // First OTP field
                SizedBox(
                  height: 64,
                  width: 48,
                  child: TextFormField(
                    controller: authController.otp1Controller,
                    focusNode: authController.otp1Focus,
                    onChanged: (value) {
                      if (value.isNotEmpty) {
                        authController.otp2Focus.requestFocus();
                      }
                    },
                    textInputAction: TextInputAction.next,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      LengthLimitingTextInputFormatter(1),
                      FilteringTextInputFormatter.digitsOnly,
                    ],
                    style: Theme.of(context).textTheme.titleLarge,
                    textAlign: TextAlign.center,
                    decoration: InputDecoration(
                      hintText: "0",
                      hintStyle: const TextStyle(color: Color(0xFF757575)),
                      border: authOutlineInputBorder,
                      enabledBorder: authOutlineInputBorder,
                      focusedBorder: authOutlineInputBorder.copyWith(
                        borderSide:
                            const BorderSide(color: AppColors.tertiary3),
                      ),
                    ),
                  ),
                ),
                // Second OTP field
                SizedBox(
                  height: 64,
                  width: 48,
                  child: TextFormField(
                    controller: authController.otp2Controller,
                    focusNode: authController.otp2Focus,
                    onChanged: (value) {
                      if (value.isNotEmpty) {
                        authController.otp3Focus.requestFocus();
                      } else {
                        authController.otp1Focus.requestFocus();
                      }
                    },
                    textInputAction: TextInputAction.next,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      LengthLimitingTextInputFormatter(1),
                      FilteringTextInputFormatter.digitsOnly,
                    ],
                    style: Theme.of(context).textTheme.titleLarge,
                    textAlign: TextAlign.center,
                    decoration: InputDecoration(
                      hintText: "0",
                      hintStyle: const TextStyle(color: Color(0xFF757575)),
                      border: authOutlineInputBorder,
                      enabledBorder: authOutlineInputBorder,
                      focusedBorder: authOutlineInputBorder.copyWith(
                        borderSide:
                            const BorderSide(color: AppColors.tertiary3),
                      ),
                    ),
                  ),
                ),
                // Third OTP field
                SizedBox(
                  height: 64,
                  width: 48,
                  child: TextFormField(
                    controller: authController.otp3Controller,
                    focusNode: authController.otp3Focus,
                    onChanged: (value) {
                      if (value.isNotEmpty) {
                        authController.otp4Focus.requestFocus();
                      } else {
                        authController.otp2Focus.requestFocus();
                      }
                    },
                    textInputAction: TextInputAction.next,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      LengthLimitingTextInputFormatter(1),
                      FilteringTextInputFormatter.digitsOnly,
                    ],
                    style: Theme.of(context).textTheme.titleLarge,
                    textAlign: TextAlign.center,
                    decoration: InputDecoration(
                      hintText: "0",
                      hintStyle: const TextStyle(color: Color(0xFF757575)),
                      border: authOutlineInputBorder,
                      enabledBorder: authOutlineInputBorder,
                      focusedBorder: authOutlineInputBorder.copyWith(
                        borderSide:
                            const BorderSide(color: AppColors.tertiary3),
                      ),
                    ),
                  ),
                ),
                // Fourth OTP field
                SizedBox(
                  height: 64,
                  width: 48,
                  child: TextFormField(
                    controller: authController.otp4Controller,
                    focusNode: authController.otp4Focus,
                    onChanged: (value) {
                      if (value.isNotEmpty) {
                        authController.otp5Focus.requestFocus();
                      } else {
                        authController.otp3Focus.requestFocus();
                      }
                    },
                    textInputAction: TextInputAction.next,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      LengthLimitingTextInputFormatter(1),
                      FilteringTextInputFormatter.digitsOnly,
                    ],
                    style: Theme.of(context).textTheme.titleLarge,
                    textAlign: TextAlign.center,
                    decoration: InputDecoration(
                      hintText: "0",
                      hintStyle: const TextStyle(color: Color(0xFF757575)),
                      border: authOutlineInputBorder,
                      enabledBorder: authOutlineInputBorder,
                      focusedBorder: authOutlineInputBorder.copyWith(
                        borderSide:
                            const BorderSide(color: AppColors.tertiary3),
                      ),
                    ),
                  ),
                ),
                // Fifth OTP field
                SizedBox(
                  height: 64,
                  width: 48,
                  child: TextFormField(
                    controller: authController.otp5Controller,
                    focusNode: authController.otp5Focus,
                    onChanged: (value) {
                      if (value.isNotEmpty) {
                        authController.otp6Focus.requestFocus();
                      } else {
                        authController.otp4Focus.requestFocus();
                      }
                    },
                    textInputAction: TextInputAction.next,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      LengthLimitingTextInputFormatter(1),
                      FilteringTextInputFormatter.digitsOnly,
                    ],
                    style: Theme.of(context).textTheme.titleLarge,
                    textAlign: TextAlign.center,
                    decoration: InputDecoration(
                      hintText: "0",
                      hintStyle: const TextStyle(color: Color(0xFF757575)),
                      border: authOutlineInputBorder,
                      enabledBorder: authOutlineInputBorder,
                      focusedBorder: authOutlineInputBorder.copyWith(
                        borderSide:
                            const BorderSide(color: AppColors.tertiary3),
                      ),
                    ),
                  ),
                ),
                // Sixth OTP field
                SizedBox(
                  height: 64,
                  width: 48,
                  child: TextFormField(
                    controller: authController.otp6Controller,
                    focusNode: authController.otp6Focus,
                    onChanged: (value) {
                      if (value.isEmpty) {
                        authController.otp5Focus.requestFocus();
                      } else {
                        // Auto verify when all 6 digits are entered
                        if (authController.completeOTP.length == 6) {
                          authController.verifyOTP();
                        }
                      }
                    },
                    textInputAction: TextInputAction.done,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      LengthLimitingTextInputFormatter(1),
                      FilteringTextInputFormatter.digitsOnly,
                    ],
                    style: Theme.of(context).textTheme.titleLarge,
                    textAlign: TextAlign.center,
                    decoration: InputDecoration(
                      hintText: "0",
                      hintStyle: const TextStyle(color: Color(0xFF757575)),
                      border: authOutlineInputBorder,
                      enabledBorder: authOutlineInputBorder,
                      focusedBorder: authOutlineInputBorder.copyWith(
                        borderSide:
                            const BorderSide(color: AppColors.tertiary3),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Obx(() => ElevatedButton(
                onPressed: authController.isLoading.value
                    ? null
                    : authController.verifyOTP,
                style: ElevatedButton.styleFrom(
                  elevation: 0,
                  backgroundColor: AppColors.tertiary3,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 48),
                  shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.all(Radius.circular(16)),
                  ),
                ),
                child: authController.isLoading.value
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text("Verify OTP"),
              )),
        ],
      ),
    );
  }
}
