import 'package:turf/otp_module/otp_screen.dart';
import 'package:turf/screens/admin/settings/privacy_policy_screen.dart';
import 'package:turf/screens/services/auth_services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:turf/screens/admin/settings/terms_conditions_screen.dart';

class SigninScreen extends StatefulWidget {
  const SigninScreen({super.key});

  @override
  State<SigninScreen> createState() => _SigninScreenState();
}

class _SigninScreenState extends State<SigninScreen> {
  bool _isLoading = false;
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _obscureText = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> signin(String email, String password) async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
      });

      try {
        UserCredential userCredential = await FirebaseAuth.instance
            .signInWithEmailAndPassword(email: email, password: password);

        String uid = userCredential.user!.uid;

        final userDocRef =
            FirebaseFirestore.instance.collection('Users').doc(uid);
        debugPrint('-----Sign-in Successful-----');
        print("✅ User signed in: ${userCredential.user?.email}");

        final userDoc = await userDocRef.get();
        if (!userDoc.exists) {
          debugPrint('User document does not exist');
        } else {
          debugPrint('-----User data already exists in Firestore-----');
        }

        Get.offAllNamed('/checkingAuth');
      } on FirebaseAuthException catch (e) {
        String errorMessage = '';
        if (e.code == 'user-not-found') {
          errorMessage =
              'User not located. Please verify the details and try again.';
        } else if (e.code == 'wrong-password') {
          errorMessage =
              'Access denied. The password you provided is incorrect.';
        } else if (e.code == 'invalid-email') {
          errorMessage = 'The email address is not valid.';
        } else {
          errorMessage = 'Email or Password invalid.';
        }
        showErrorSnackBar(errorMessage);
      } catch (e) {
        showErrorSnackBar('An unexpected error occurred. Please try again.');
      } finally {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // Add this method to check if phone number exists
  Future<bool> _checkPhoneNumberExists(String phoneNumber) async {
    try {
      // Normalize phone number format (remove spaces, add country code if needed)
      String normalizedPhone = phoneNumber.trim();

      // Query Firestore to check if any user has this phone number
      final querySnapshot = await FirebaseFirestore.instance
          .collection('Users')
          .where('contact_number', isEqualTo: normalizedPhone)
          .limit(1)
          .get();

      return querySnapshot.docs.isNotEmpty;
    } catch (e) {
      debugPrint("Error checking phone number existence: $e");
      return false;
    }
  }

  void showErrorSnackBar(String message) {
    Get.snackbar(
      "Error",
      message,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: Colors.red,
      colorText: Colors.white,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment(-0.044, -0.999),
                end: Alignment(0.044, 0.999),
                colors: [
                  Color(0xFF3D0064),
                  Color(0xFF25003D),
                ],
                stops: [0.0212, 0.3154],
              ),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 300,
            child: Container(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment.center,
                  radius: 0.8,
                  colors: [
                    const Color(0xFF8400D8),
                    const Color(0xFF460072).withOpacity(0),
                  ],
                  stops: const [0.0, 1.0],
                ),
              ),
            ),
          ),
          SafeArea(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(
                      color: Colors.white,
                    ),
                  )
                : Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24.0),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 20),
                          Row(
                            children: [
                              Container(
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: IconButton(
                                  icon: const Icon(
                                    Icons.arrow_back,
                                    color: Colors.white,
                                  ),
                                  onPressed: () {
                                    Get.back();
                                  },
                                ),
                              ),
                              const Expanded(
                                child: Center(
                                  child: Text(
                                    'Login',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 34,
                                      fontWeight: FontWeight.bold,
                                      fontFamily: 'Poppins',
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 48),
                            ],
                          ),
                          const SizedBox(height: 40),

                          // Email Field
                          const Text(
                            'Email',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                              fontFamily: 'Poppins',
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: _emailController,
                            style: const TextStyle(
                                color: Colors.black87, fontFamily: 'Poppins'),
                            decoration: InputDecoration(
                              filled: true,
                              fillColor: Colors.white,
                              prefixIcon: const Icon(
                                FluentIcons.mail_16_filled,
                                color: Colors.black54,
                              ),
                              hintText: 'Enter your Email',
                              hintStyle: TextStyle(
                                color: Colors.grey[600],
                                fontFamily: 'Poppins',
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none,
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 16,
                              ),
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Please enter your email';
                              }
                              if (!RegExp(r'^[^@]+@[^@]+\.[^@]+')
                                  .hasMatch(value)) {
                                return 'Please enter a valid email';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),

                          // Password Field
                          const Text(
                            'Password',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                              fontFamily: 'Poppins',
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: _passwordController,
                            obscureText: _obscureText,
                            style: const TextStyle(
                              color: Colors.black87,
                              fontFamily: 'Poppins',
                            ),
                            decoration: InputDecoration(
                              filled: true,
                              fillColor: Colors.white,
                              prefixIcon: const Icon(
                                FluentIcons.lock_closed_16_filled,
                                color: Colors.black54,
                              ),
                              hintText: 'Enter your Password',
                              hintStyle: TextStyle(
                                  color: Colors.grey[600],
                                  fontFamily: 'Poppins'),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _obscureText
                                      ? Icons.visibility_off
                                      : Icons.visibility,
                                  color: Colors.black54,
                                ),
                                onPressed: () {
                                  setState(() {
                                    _obscureText = !_obscureText;
                                  });
                                },
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none,
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 16,
                              ),
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Please enter your password';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 12),

                          // Forgot Password
                          Align(
                            alignment: Alignment.centerLeft,
                            child: GestureDetector(
                              onTap: () => Get.toNamed("/forgotpassword"),
                              child: const Text(
                                'Forgot Password?',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  fontFamily: 'Poppins',
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),

                          // Login Button
                          SizedBox(
                            width: double.infinity,
                            height: 56,
                            child: ElevatedButton(
                              onPressed: _isLoading
                                  ? null
                                  : () {
                                      signin(
                                        _emailController.text.trim(),
                                        _passwordController.text.trim(),
                                      );
                                    },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF8400D8),
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                elevation: 0,
                              ),
                              child: _isLoading
                                  ? const SizedBox(
                                      height: 20,
                                      width: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Text(
                                      'Login',
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w600,
                                        fontFamily: 'Poppins',
                                      ),
                                    ),
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Or divider
                          Row(
                            children: [
                              Expanded(
                                child: Container(
                                  height: 1,
                                  color: Colors.white.withOpacity(0.3),
                                ),
                              ),
                              const Padding(
                                padding: EdgeInsets.symmetric(horizontal: 16),
                                child: Text(
                                  'or',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                    fontFamily: 'Poppins',
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Container(
                                  height: 1,
                                  color: Colors.white.withOpacity(0.3),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // Google Sign In & Phone Sign In
                          if (defaultTargetPlatform == TargetPlatform.iOS ||
                              defaultTargetPlatform == TargetPlatform.android ||
                              defaultTargetPlatform == TargetPlatform.macOS)
                            Column(
                              children: [
                                // Google Sign-In Button
                                SizedBox(
                                  width: double.infinity,
                                  height: 56,
                                  child: ElevatedButton.icon(
                                    onPressed: _isLoading
                                        ? null
                                        : () async {
                                            setState(() {
                                              _isLoading = true;
                                            });
                                            await AuthServices()
                                                .signInwithGoogle(context);
                                            setState(() {
                                              _isLoading = false;
                                            });
                                          },
                                    icon: Image.asset(
                                      'assets/google-icon.png',
                                      height: 24,
                                      width: 24,
                                    ),
                                    label: _isLoading
                                        ? const SizedBox(
                                            height: 20,
                                            width: 20,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.black87,
                                            ),
                                          )
                                        : const Text(
                                            'Continue with Google',
                                            style: TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w500,
                                              fontFamily: 'Poppins',
                                              color: Colors.black87,
                                            ),
                                          ),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.white,
                                      foregroundColor: Colors.black87,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      elevation: 0,
                                    ),
                                  ),
                                ),
                                // const SizedBox(height: 20),
                                // Sign in with Phone Number Button
                                // SizedBox(
                                //   width: double.infinity,
                                //   height: 56,
                                //   child: OutlinedButton(
                                //     onPressed: _isLoading ? null : () {
                                //       // Navigate directly to OTP screen (older version)
                                //       Get.to(() => const TestOtpScreen());
                                //     },
                                //     style: OutlinedButton.styleFrom(
                                //       foregroundColor: Colors.white,
                                //       backgroundColor: const Color(0xFF8400D8),
                                //       side: const BorderSide(
                                //         color: Color(0xFF8400D8),
                                //         width: 1.5,
                                //       ),
                                //       shape: RoundedRectangleBorder(
                                //         borderRadius: BorderRadius.circular(12),
                                //       ),
                                //     ),
                                //     child: const Row(
                                //       mainAxisAlignment: MainAxisAlignment.center,
                                //       children: [
                                //         Icon(
                                //           Icons.phone,
                                //           size: 20.0,
                                //           color: Colors.white,
                                //         ),
                                //         SizedBox(width: 8),
                                //         Text(
                                //           'Sign in with Phone Number',
                                //           style: TextStyle(
                                //             fontSize: 16,
                                //             fontWeight: FontWeight.w500,
                                //             fontFamily: 'Poppins',
                                //           ),
                                //         ),
                                //       ],
                                //     ),
                                //   ),
                                // ),
                              ],
                            ),
                          const SizedBox(height: 20),

                          // Sign Up Link
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Text(
                                "Don't have an account? ",
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w500,
                                  fontFamily: 'Poppins',
                                ),
                              ),
                              GestureDetector(
                                onTap: () {
                                  Get.toNamed("/signup");
                                },
                                child: const Text(
                                  'Sign Up',
                                  style: TextStyle(
                                    color: Color(0xFFD9B0F3),
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    fontFamily: 'Poppins',
                                    decoration: TextDecoration.underline,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),

                          // Terms and Privacy
                          Center(
                            child: RichText(
                              textAlign: TextAlign.center,
                              text: TextSpan(
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                  fontFamily: 'Poppins',
                                ),
                                children: [
                                  const TextSpan(
                                    text: 'By Continuing, you agree to the\n',
                                    style: TextStyle(
                                      fontFamily: 'Poppins',
                                    ),
                                  ),
                                  WidgetSpan(
                                    child: GestureDetector(
                                      onTap: () {
                                        Get.to(() =>
                                            const TermsConditionsScreen());
                                      },
                                      child: const Text(
                                        'Terms of Service',
                                        style: TextStyle(
                                          color: Color(0xFFD9B0F3),
                                          fontSize: 13,
                                          fontWeight: FontWeight.bold,
                                          fontFamily: 'Poppins',
                                          decoration: TextDecoration.underline,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const TextSpan(
                                    text: ' and ',
                                    style: TextStyle(
                                      fontFamily: 'Poppins',
                                    ),
                                  ),
                                  WidgetSpan(
                                    child: GestureDetector(
                                      onTap: () {
                                        Get.to(
                                            () => const PrivacyPolicyScreen());
                                      },
                                      child: const Text(
                                        'Privacy Policy',
                                        style: TextStyle(
                                          color: Color(0xFFD9B0F3),
                                          fontSize: 13,
                                          fontWeight: FontWeight.bold,
                                          fontFamily: 'Poppins',
                                          decoration: TextDecoration.underline,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                        ],
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  // New method to handle phone login navigation with validation
  Future<void> _navigateToPhoneLogin() async {
    // Show dialog to enter phone number first
    String? phoneNumber = await showDialog<String>(
      context: context,
      builder: (BuildContext context) {
        TextEditingController phoneController = TextEditingController();
        return AlertDialog(
          title: const Text('Enter Phone Number'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  hintText: 'Enter your phone number',
                  prefixText: '+91 ',
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'We will send an OTP to this number',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                if (phoneController.text.isNotEmpty) {
                  Navigator.pop(context, phoneController.text);
                }
              },
              child: const Text('Continue'),
            ),
          ],
        );
      },
    );

    if (phoneNumber != null && phoneNumber.isNotEmpty) {
      setState(() {
        _isLoading = true;
      });

      try {
        // Check if phone number exists in the database
        bool phoneExists = await _checkPhoneNumberExists('+91$phoneNumber');

        if (phoneExists) {
          // Phone number exists, proceed to OTP verification
          Get.to(() => TestOtpScreen());
        } else {
          // Phone number doesn't exist
          showErrorSnackBar(
              'This phone number is not registered. Please sign up first.');
        }
      } catch (e) {
        showErrorSnackBar('Error checking phone number. Please try again.');
      } finally {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }
}
