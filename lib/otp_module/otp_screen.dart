import 'dart:async';
import 'package:turf/screens/auth/checking_auth.dart';
import 'package:turf/screens/auth/phone_no_auth/email_setup.dart';
import 'package:turf/screens/services/auth_services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/route_manager.dart';

class TestOtpScreen extends StatefulWidget {
  const TestOtpScreen({super.key});

  @override
  _TestOtpScreenState createState() => _TestOtpScreenState();
}

class _TestOtpScreenState extends State<TestOtpScreen>
    with TickerProviderStateMixin {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  String phoneNumber = '';
  String verificationId = '';
  String otpCode = '';
  bool isCodeSent = false;
  bool isLoading = false;
  bool isVerifying = false;

  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();

  bool get _isMounted => mounted;

  // Animation controllers
  late AnimationController _fadeController;
  late AnimationController _slideController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  final _scaffoldKey = GlobalKey<ScaffoldMessengerState>();

  void showSnack(String message, {bool isError = false}) {
    if (!_isMounted) return;

    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade600 : Colors.green.shade600,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
        duration: Duration(seconds: isError ? 4 : 2),
      ),
    );
  }

  void resetOtpState() {
    _safeSetState(() {
      isCodeSent = false;
      verificationId = '';
      otpCode = '';
      _otpController.clear();
      isLoading = false;
      isVerifying = false;
    });
  }

  Future<void> signInWithCredential(PhoneAuthCredential credential) async {
    try {
      UserCredential userCredential =
          await _auth.signInWithCredential(credential);
      User? user = userCredential.user;

      if (user != null) {
        _safeSetState(() {
          isVerifying = false;
        });

        await handleUserAfterSignIn(user);
      } else {
        _safeSetState(() {
          isVerifying = false;
        });
        if (_isMounted) {
          showSnack("Authentication failed. Please try again.", isError: true);
        }
      }
    } catch (e) {
      _safeSetState(() {
        isVerifying = false;
      });

      String errorMessage = 'Authentication failed. Please try again.';

      if (e is FirebaseAuthException) {
        switch (e.code) {
          case 'invalid-verification-code':
            errorMessage = 'Invalid verification code';
            break;
          case 'invalid-verification-id':
            errorMessage = 'Invalid verification ID';
            break;
          case 'credential-already-in-use':
            errorMessage = 'This phone number is already in use';
            break;
          case 'operation-not-allowed':
            errorMessage = 'Phone authentication is not enabled';
            break;
          case 'quota-exceeded':
            errorMessage = 'SMS quota exceeded. Please try again later';
            break;
          case 'too-many-requests':
            errorMessage = 'Too many attempts. Please try again later.';
            break;
          default:
            errorMessage = e.message ?? 'Authentication failed';
        }
      }

      if (_isMounted) {
        showSnack(errorMessage, isError: true);
      }
    }
  }

  Future<void> handleUserAfterSignIn(User user) async {
    try {
      final usersRef = FirebaseFirestore.instance.collection('Users');

      final userDoc =
          await usersRef.where('uid', isEqualTo: user.uid).limit(1).get();

      if (userDoc.docs.isEmpty) {
        QuerySnapshot? existingEmailDoc;
        if (user.email != null && user.email!.isNotEmpty) {
          existingEmailDoc = await usersRef
              .where('email', isEqualTo: user.email)
              .limit(1)
              .get();
        }

        if (existingEmailDoc != null && existingEmailDoc.docs.isNotEmpty) {
          await existingEmailDoc.docs.first.reference.update({
            'contact_number': user.phoneNumber,
            'uid': user.uid,
          });
          debugPrint(
              'User updated with phone number and UID (matched by email)');

          if (_isMounted) {
            ScaffoldMessenger.of(context).clearSnackBars();
          }
          Get.offAll(() => const CheckingAuth());
        } else {
          if (user.email == null || user.email!.isEmpty) {
            debugPrint(
                'No existing doc, navigating to email setup for new phone user');

            if (_isMounted) {
              ScaffoldMessenger.of(context).clearSnackBars();
            }
            Get.off(() => EmailSetup(
                phoneNumber: user.phoneNumber ?? '', disableSkip: true));
          } else {
            debugPrint('No existing doc, creating minimal document.');

            await usersRef.doc(user.uid).set({
              'uid': user.uid,
              'email': user.email,
              'contact_number': user.phoneNumber ?? '',
              'name': user.displayName ?? '',
              'username':
                  user.displayName?.replaceAll(' ', '').toLowerCase() ?? '',
              'profile_pic_Url': user.photoURL ?? '',
              'supercoin': 1000,
              'user_type': 'User',
              'city': '',
              'created_at': Timestamp.now(),
              'updated_at': Timestamp.now(),
              'dob': '',
              'gender': '',
              'fav_sport': '',
            });

            if (_isMounted) {
              ScaffoldMessenger.of(context).clearSnackBars();
            }
            Get.offAll(() => const CheckingAuth());
          }
        }
      } else {
        final userData = userDoc.docs.first.data();
        final String? userEmail = userData['email'];

        if (userEmail == null || userEmail.isEmpty) {
          debugPrint(
              'Email field missing in user document, navigating to email setup');

          if (_isMounted) {
            ScaffoldMessenger.of(context).clearSnackBars();
          }
          Get.off(() => EmailSetup(
              phoneNumber: user.phoneNumber ?? '', disableSkip: true));
        } else {
          debugPrint(
              'Email exists in user document: $userEmail, proceeding to app');

          if (_isMounted) {
            ScaffoldMessenger.of(context).clearSnackBars();
          }
          Get.offAll(() => const CheckingAuth());
        }
      }
    } catch (e) {
      if (_isMounted) {
        showSnack("Error processing user data: $e", isError: true);
      }
      debugPrint("Error processing user data: $e");
    }
  }

  @override
  void initState() {
    super.initState();

    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _slideController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeIn),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _slideController, curve: Curves.easeOut));

    _fadeController.forward();
    _slideController.forward();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _slideController.dispose();
    _phoneController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  void _safeSetState(VoidCallback fn) {
    if (_isMounted) {
      setState(fn);
    }
  }

  Future<void> sendOTP() async {
    if (phoneNumber.trim().isEmpty || phoneNumber.length < 10) {
      showSnack("Enter a valid phone number", isError: true);
      return;
    }

    _safeSetState(() {
      isLoading = true;
    });

    try {
      await _auth.verifyPhoneNumber(
        phoneNumber:
            phoneNumber.startsWith('+') ? phoneNumber : '+91$phoneNumber',
        verificationCompleted: (PhoneAuthCredential credential) async {
          try {
            await signInWithCredential(credential);
          } catch (e) {
            if (_isMounted) {
              showSnack("Auto verification failed", isError: true);
            }
          }
          _safeSetState(() {
            isLoading = false;
            isCodeSent = false;
          });
        },
        verificationFailed: (FirebaseAuthException e) {
          _safeSetState(() => isLoading = false);
          if (_isMounted) {
            showSnack("Verification Failed: ${e.message}", isError: true);
          }
        },
        codeSent: (String verId, int? resendToken) {
          _safeSetState(() {
            verificationId = verId;
            isCodeSent = true;
            isLoading = false;
          });
          if (_isMounted) {
            showSnack("OTP Sent Successfully");
          }
        },
        codeAutoRetrievalTimeout: (String verId) {
          debugPrint('Auto-retrieval timeout');
          _safeSetState(() {
            verificationId = verId;
            isLoading = false;
          });
        },
        timeout: const Duration(seconds: 60),
      );
    } catch (e) {
      _safeSetState(() => isLoading = false);
      if (_isMounted) {
        showSnack("Error sending OTP: $e", isError: true);
      }
    }
  }

  Future<void> verifyOTP() async {
    if (otpCode.trim().length != 6) {
      showSnack("Enter a valid 6-digit OTP", isError: true);
      return;
    }

    _safeSetState(() => isVerifying = true);

    try {
      PhoneAuthCredential credential = PhoneAuthProvider.credential(
        verificationId: verificationId,
        smsCode: otpCode,
      );

      await signInWithCredential(credential);
    } catch (e) {
      _safeSetState(() => isVerifying = false);
      if (_isMounted) {
        showSnack("Invalid OTP. Try again.", isError: true);
      }
    }
  }

  // ... (build method remains exactly the same)
  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final double keyboardHeight = MediaQuery.of(context).viewInsets.bottom;
    final bool keyboardVisible = keyboardHeight > 0;

    return Scaffold(
      key: _scaffoldKey,
      body: Stack(
        children: [
          // Base linear gradient
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment(-0.044, -0.999),
                end: Alignment(0.044, 0.999),
                colors: [
                  Color(0xFF3D0064),
                  Color(0xFF25003D),
                ],
              ),
            ),
          ),

          // Subtle radial highlight at the top
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 340,
            child: Container(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0.0, -0.6),
                  radius: 0.9,
                  colors: [
                    const Color(0xFF8400D8),
                    const Color(0xFF460072).withOpacity(0),
                  ],
                  stops: const [0.0, 1.0],
                ),
              ),
            ),
          ),

          // Background image - positioned behind card
          AnimatedPositioned(
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeInOut,
            top: 10,
            left: 0,
            right: 0,
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 400),
              opacity: keyboardVisible ? 0.15 : 1.0,
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: SlideTransition(
                  position: _slideAnimation,
                  child: Container(
                    height: screenHeight * 0.60,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Stack(
                      children: [
                        // Sports people image - fixed position
                        Positioned.fill(
                          child: Image.asset(
                            'assets/sports/image-removebg-preview (4) 1.png',
                            fit: BoxFit.contain,
                            errorBuilder: (context, error, stackTrace) =>
                                const Icon(Icons.sports,
                                    size: 80, color: Colors.white70),
                          ),
                        ),

                        // Top badge - moved down
                        Positioned(
                          top: 50,
                          left: 0,
                          right: 0,
                          child: Center(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 20, vertical: 10),
                              decoration: BoxDecoration(
                                color: const Color(0xFF8E24AA),
                                borderRadius: BorderRadius.circular(25),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFF8E24AA)
                                        .withOpacity(0.4),
                                    blurRadius: 12,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: const Text(
                                "Book your Turf Soon! ⚽",
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                  fontFamily: 'Poppins',
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Main content
          SafeArea(
            child: isLoading && !isCodeSent
                ? const Center(
                    child: CircularProgressIndicator(
                      color: Colors.white,
                    ),
                  )
                : Column(
                    children: [
                      Expanded(
                        child: Container(
                          width: double.infinity,
                          margin: EdgeInsets.only(
                            top:
                                keyboardHeight == 0 ? screenHeight * 0.38 : 220,
                          ),
                          padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              begin: Alignment(-0.044, -0.999),
                              end: Alignment(0.044, 0.999),
                              colors: [
                                Color(0xFF7902C4),
                                Color(0xFF11001C),
                              ],
                            ),
                            borderRadius: const BorderRadius.only(
                              topLeft: Radius.circular(32),
                              topRight: Radius.circular(32),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.3),
                                blurRadius: 20,
                                offset: const Offset(0, -5),
                              ),
                            ],
                          ),
                          child: SingleChildScrollView(
                            physics: const BouncingScrollPhysics(),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                // Progress indicator
                                Center(
                                  child: Container(
                                    width: 100,
                                    height: 4,
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.3),
                                      borderRadius: BorderRadius.circular(2),
                                    ),
                                    child: Row(
                                      children: [
                                        AnimatedContainer(
                                          duration:
                                              const Duration(milliseconds: 300),
                                          width: isCodeSent ? 100 : 50,
                                          height: 4,
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius:
                                                BorderRadius.circular(2),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),

                                const SizedBox(height: 14),

                                // Title
                                const Center(
                                  child: Text(
                                    'Just one step away!',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      fontFamily: 'Poppins',
                                    ),
                                  ),
                                ),

                                const SizedBox(height: 18),

                                // Animated content switcher
                                AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 400),
                                  transitionBuilder: (Widget child,
                                      Animation<double> animation) {
                                    return FadeTransition(
                                      opacity: animation,
                                      child: SlideTransition(
                                        position: Tween<Offset>(
                                          begin: const Offset(0.1, 0),
                                          end: Offset.zero,
                                        ).animate(animation),
                                        child: child,
                                      ),
                                    );
                                  },
                                  child: !isCodeSent
                                      ? _buildPhoneInputSection()
                                      : _buildOtpInputSection(),
                                ),

                                const SizedBox(height: 12),

                                // Divider
                                Row(
                                  children: [
                                    Expanded(
                                      child: Container(
                                        height: 1,
                                        color: Colors.white.withOpacity(0.3),
                                      ),
                                    ),
                                    const Padding(
                                      padding:
                                          EdgeInsets.symmetric(horizontal: 12),
                                      child: Text(
                                        'or continue with',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 12,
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

                                // Social buttons
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    _buildSocialButton(
                                      onTap: () async {
                                        _safeSetState(() => isLoading = true);
                                        await AuthServices()
                                            .signInwithGoogle(context)
                                            .whenComplete(
                                              () => _safeSetState(
                                                  () => isLoading = false),
                                            );
                                      },
                                      child: Image.asset(
                                        'assets/google-icon.png',
                                        height: 22,
                                        errorBuilder:
                                            (context, error, stackTrace) =>
                                                const Icon(Icons.g_mobiledata,
                                                    size: 28,
                                                    color: Colors.black87),
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    _buildSocialButton(
                                      onTap: () => Get.toNamed("/signin"),
                                      child: const Icon(
                                        Icons.email_outlined,
                                        size: 22,
                                        color: Colors.black87,
                                      ),
                                    ),
                                  ],
                                ),

                                const SizedBox(height: 16),

                                // Create account link
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Text(
                                      "Don't have an account, ",
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 15,
                                        fontFamily: 'Poppins',
                                      ),
                                    ),
                                    GestureDetector(
                                      onTap: () => Get.toNamed("/signup"),
                                      child: const Text(
                                        'Create an Account',
                                        style: TextStyle(
                                          color: Color(0XFFD9B0F3),
                                          fontSize: 15,
                                          fontWeight: FontWeight.bold,
                                          decorationColor: Colors.white,
                                          fontFamily: 'Poppins',
                                        ),
                                      ),
                                    ),
                                  ],
                                ),

                                const SizedBox(height: 10),

                                // Terms
                                RichText(
                                  textAlign: TextAlign.center,
                                  text: const TextSpan(
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 13,
                                      fontFamily: 'Poppins',
                                      height: 1.4,
                                    ),
                                    children: [
                                      TextSpan(
                                          text:
                                              'By Continuing, you agree to the \n'),
                                      TextSpan(
                                        text: 'Terms of Service',
                                        style: TextStyle(
                                          decoration: TextDecoration.underline,
                                          fontWeight: FontWeight.w600,
                                          color: Color(0XFFD9B0F3),
                                        ),
                                      ),
                                      TextSpan(text: ' and '),
                                      TextSpan(
                                        text: 'Privacy Policy',
                                        style: TextStyle(
                                          decoration: TextDecoration.underline,
                                          fontWeight: FontWeight.w600,
                                          color: Color(0XFFD9B0F3),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildPhoneInputSection() {
    return Column(
      key: const ValueKey('phone'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Align(
          alignment: Alignment.centerLeft,
          child: Text(
            'Phone Number',
            style: TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w600,
              fontFamily: 'Poppins',
            ),
          ),
        ),
        const SizedBox(height: 8),

        // Phone input container
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Row(
            children: [
              // +91 + flag
              Row(
                children: [
                  const Text(
                    '+91',
                    style: TextStyle(
                      fontSize: 15,
                      color: Colors.black87,
                      fontWeight: FontWeight.w600,
                      fontFamily: 'Poppins',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    width: 20,
                    height: 14,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(2),
                      gradient: const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0xFFFF9933),
                          Colors.white,
                          Color(0xFF138808),
                        ],
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(width: 12),

              // Divider
              Container(width: 1, height: 36, color: Colors.grey[200]),
              const SizedBox(width: 12),

              // Input
              Expanded(
                child: TextField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  style: const TextStyle(
                    fontSize: 15,
                    color: Colors.black87,
                    fontFamily: 'Poppins',
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: 'Enter your Phone Number',
                    hintStyle: TextStyle(
                      color: Colors.grey[400],
                      fontSize: 14,
                      fontFamily: 'Poppins',
                    ),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    counterText: '',
                  ),
                  onChanged: (value) => phoneNumber = value,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // Get OTP button
        SizedBox(
          height: 50,
          child: ElevatedButton(
            onPressed: isLoading ? null : sendOTP,
            style: ElevatedButton.styleFrom(
              elevation: 4,
              backgroundColor: const Color(0xFF9C27B0),
              foregroundColor: Colors.white,
              disabledBackgroundColor: const Color(0xFF9C27B0).withOpacity(0.6),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: isLoading
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2.5,
                    ),
                  )
                : const Text(
                    'Get OTP',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      fontFamily: 'Poppins',
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildOtpInputSection() {
    return Column(
      key: const ValueKey('otp'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Align(
          alignment: Alignment.centerLeft,
          child: Text(
            'Enter OTP',
            style: TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w600,
              fontFamily: 'Poppins',
            ),
          ),
        ),
        const SizedBox(height: 8),

        // OTP input
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: TextField(
            controller: _otpController,
            keyboardType: TextInputType.number,
            maxLength: 6,
            style: const TextStyle(
              fontSize: 20,
              color: Colors.black87,
              fontWeight: FontWeight.w600,
              letterSpacing: 8,
              fontFamily: 'Poppins',
            ),
            textAlign: TextAlign.center,
            decoration: InputDecoration(
              hintText: '● ● ● ● ● ●',
              hintStyle: TextStyle(
                color: Colors.grey[300],
                fontSize: 20,
                letterSpacing: 8,
              ),
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              counterText: '',
            ),
            onChanged: (value) => otpCode = value,
          ),
        ),
        const SizedBox(height: 16),

        // Verify button
        SizedBox(
          height: 50,
          child: ElevatedButton(
            onPressed: isVerifying ? null : verifyOTP,
            style: ElevatedButton.styleFrom(
              elevation: 4,
              backgroundColor: const Color(0xFF9C27B0),
              foregroundColor: Colors.white,
              disabledBackgroundColor: const Color(0xFF9C27B0).withOpacity(0.6),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: isVerifying
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2.5,
                    ),
                  )
                : const Text(
                    'Verify OTP',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      fontFamily: 'Poppins',
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 4),

        // Resend button
        TextButton(
          onPressed: isLoading
              ? null
              : () {
                  resetOtpState();
                  Future.delayed(
                    const Duration(milliseconds: 100),
                    () => sendOTP(),
                  );
                },
          child: Text(
            "Resend OTP",
            style: TextStyle(
              color: isLoading ? Colors.white38 : Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: 13,
              fontFamily: 'Poppins',
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSocialButton({
    required VoidCallback onTap,
    required Widget child,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 6,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Center(child: child),
      ),
    );
  }
}
