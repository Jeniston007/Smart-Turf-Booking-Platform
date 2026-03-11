import 'package:turf/screens/auth/phone_no_auth/phone_no_auth_controller.dart';
import 'package:turf/theme/app_color.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

class PhoneInputScreen extends StatelessWidget {
  const PhoneInputScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Use Get.lazyPut to ensure single instance
    Get.lazyPut(() => PhoneNoAuthController());
    final PhoneNoAuthController authController =
        Get.find<PhoneNoAuthController>();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          "Phone No Verification",
          style: CustomTextStyle.bodyLarge(context).copyWith(
            fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: SizedBox(
            width: double.infinity,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    const SizedBox(height: 16),
                    Text(
                      "Enter Phone Number",
                      style: CustomTextStyle.bodyLarge(context).copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "We'll send you a verification code",
                      textAlign: TextAlign.center,
                      style: CustomTextStyle.bodyMedium(context).copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    SizedBox(height: MediaQuery.of(context).size.height * 0.05),
                    TextFormField(
                      controller: authController.phoneController,
                      keyboardType: TextInputType.phone,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(10),
                      ],
                      cursorColor: AppColors.tertiary3,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: Colors.grey[200],
                        prefixIcon: const Icon(
                          FluentIcons.call_16_filled, // Filled email icon
                          size: 24,
                          color: AppColors
                              .tertiary3, // Set icon color to tertiary3
                        ),
                        prefixText: '+91 ',
                        hintText: 'Enter your phone number',
                        border: InputBorder.none,
                        enabledBorder: OutlineInputBorder(
                          borderSide: BorderSide.none,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderSide: BorderSide.none,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter phone number';
                        }
                        if (value.length != 10 ||
                            !RegExp(r'^[6-9]\d{9}$').hasMatch(value)) {
                          return 'Enter valid 10-digit mobile number';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 24),
                    Obx(() => ElevatedButton(
                          onPressed: authController.isLoading.value
                              ? null
                              : authController.sendOTP,
                          style: ElevatedButton.styleFrom(
                            elevation: 0,
                            backgroundColor: AppColors.tertiary3,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(double.infinity, 48),
                            shape: const RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.all(Radius.circular(16)),
                            ),
                          ),
                          child: authController.isLoading.value
                              ? const CircularProgressIndicator(
                                  color: Colors.white)
                              : const Text("Send OTP"),
                        )),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
