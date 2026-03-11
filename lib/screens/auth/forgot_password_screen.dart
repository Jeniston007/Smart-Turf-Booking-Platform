import 'package:turf/theme/app_color.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:get/get.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final TextEditingController emailController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final double totalWidth = MediaQuery.of(context).size.width;
    final double totalHeight = MediaQuery.of(context).size.height;

    return Scaffold(
      body: Center(
        child: Row(
          children: [
            Expanded(
              flex: 1,
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    Center(
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          // Background Image
                          SizedBox(
                            height: 100,
                            width: totalWidth * 1,
                            child: SvgPicture.asset(
                              'assets/svg/header.svg',
                              fit: BoxFit.cover,
                            ),
                          ),

                          Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                "Forgot Password",
                                style: CustomTextStyle.titleMedium(
                                  context,
                                ).copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.white,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Enter your email and reset your password.',
                                style: CustomTextStyle.titleSmall(context)
                                    .copyWith(
                                  color: AppColors.grayLight,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Container(
                      decoration: BoxDecoration(
                        color: Theme.of(
                          context,
                        ).colorScheme.surface,
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(12),
                          topRight: Radius.circular(12),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.only(
                          left: 25.0,
                          right: 25.0,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Center(
                              child: SizedBox(
                                width: 400,
                                height: 300,
                                child: SvgPicture.asset(
                                  'assets/svg/forgot_password.svg',
                                  fit: BoxFit.contain,
                                ),
                              ),
                            ),
                            const SizedBox(height: 20),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Text('Forgot Password?',
                                    style: CustomTextStyle.titleLarge(context)
                                        .copyWith(
                                            fontWeight: FontWeight.bold,
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onSurface)),
                                const SizedBox(height: 8),
                                Text(
                                  'Enter your email and reset your password.',
                                  style: CustomTextStyle.titleSmall(context)
                                      .copyWith(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onSurface),
                                ),
                                const SizedBox(height: 30),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      "Email",
                                      style:
                                          CustomTextStyle.labelMedium(context)
                                              .copyWith(
                                                  color: Theme.of(context)
                                                      .colorScheme
                                                      .onSurface),
                                    ),
                                    const SizedBox(height: 8),
                                    TextFormField(
                                      controller: emailController,
                                      cursorColor: AppColors.tertiary3,
                                      decoration: InputDecoration(
                                        filled: true,
                                        fillColor: Colors.grey[200],
                                        prefixIcon: const Icon(
                                          FluentIcons
                                              .mail_16_filled, // Filled email icon
                                          size: 24,
                                          color: AppColors
                                              .tertiary3, // Set icon color to tertiary3
                                        ),
                                        hintText: 'Enter your email',
                                        border: InputBorder.none,
                                        enabledBorder: OutlineInputBorder(
                                          borderSide: BorderSide.none,
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        focusedBorder: OutlineInputBorder(
                                          borderSide: BorderSide.none,
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 30),
                                SizedBox(
                                  width: totalWidth * 1,
                                  child: ElevatedButton(
                                    onPressed: () async {
                                      final email = emailController.text.trim();

                                      if (email.isEmpty) {
                                        Get.snackbar(
                                          "Error",
                                          "Please enter your email.",
                                          snackPosition: SnackPosition.BOTTOM,
                                          backgroundColor: Colors.red,
                                          colorText: Colors.white,
                                        );
                                        return;
                                      }

                                      try {
                                        await FirebaseAuth.instance
                                            .sendPasswordResetEmail(
                                                email: email);
                                        Get.snackbar(
                                          "Success",
                                          "Password reset email has been sent. Check your inbox.",
                                          snackPosition: SnackPosition.BOTTOM,
                                          backgroundColor: Colors.green,
                                          colorText: Colors.white,
                                        );
                                      } catch (e) {
                                        Get.snackbar(
                                          "Error",
                                          "Failed to send reset email: ${e.toString()}",
                                          snackPosition: SnackPosition.BOTTOM,
                                          backgroundColor: Colors.red,
                                          colorText: Colors.white,
                                        );
                                      }
                                    },
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.tertiary3,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 22),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                    child: const Text('Reset Password'),
                                  ),
                                ),
                                const SizedBox(height: 30),
                                TextButton(
                                  onPressed: () {
                                    Get.offNamed("/signin");
                                  },
                                  child: Text(
                                    'Go back to Sign In',
                                    style: CustomTextStyle.labelMedium(
                                      context,
                                    ).copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onSurface,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (totalWidth > 800)
              Expanded(
                flex: 1,
                child: SizedBox(
                  height: totalHeight,
                  child: Image.network(
                    'https://cdn.dribbble.com/userupload/4484435/file/original-d1771a9f5254d1572b4248a3e75a524b.jpg?resize=1600x1200&vertical=center',
                    fit: BoxFit.cover,
                  ),
                ),
              )
          ],
        ),
      ),
    );
  }
}
