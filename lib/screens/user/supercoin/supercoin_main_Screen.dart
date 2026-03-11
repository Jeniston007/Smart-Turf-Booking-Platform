import 'dart:async';
import 'dart:convert';
import 'dart:ui';
import 'package:turf/components/loading_progress_indicator.dart';
import 'package:turf/components/network_check/network_status_helper.dart';
import 'package:turf/components/network_check/network_widget.dart';
import 'package:turf/screens/user/supercoin/history_screen.dart';
import 'package:turf/screens/user/supercoin/supercoin.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:turf/theme/theme_handler.dart';
import 'package:turf/widgets/back_button.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_cashfree_pg_sdk/api/cfpayment/cfwebcheckoutpayment.dart';
import 'package:flutter_cashfree_pg_sdk/api/cfpaymentgateway/cfpaymentgatewayservice.dart';
import 'package:flutter_cashfree_pg_sdk/api/cfsession/cfsession.dart';
import 'package:flutter_cashfree_pg_sdk/utils/cfenums.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:http/http.dart' as http;
import 'package:swipeable_button_view/swipeable_button_view.dart';

class SupercoinMainScreen extends StatefulWidget {
  final String? userId;

  const SupercoinMainScreen({super.key, this.userId});

  @override
  State<SupercoinMainScreen> createState() => _SupercoinMainScreenState();
}

class _SupercoinMainScreenState extends State<SupercoinMainScreen>
    with SingleTickerProviderStateMixin {
  User? get currentUser => FirebaseAuth.instance.currentUser;
  double amount = 1.00;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;
  bool _isLoading = true;
  String? _errorMessage;
  String? userId;
  String? _userEmail;
  String? _userPhone;

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  final String cloudFunctionUrl =
      'https://us-central1-turf.cloudfunctions.net/createOrderToken';

  void _initializeUserData() {
    // Use the passed userId or use current user UID as fallback
    if (widget.userId != null) {
      userId = widget.userId;
    } else {
      userId = currentUser!.uid;
    }

    // Validate and set email with proper fallback
    _userEmail = currentUser!.email;
    if (_userEmail == null || _userEmail!.isEmpty) {
      _userEmail = 'user_${currentUser!.uid}@turf.com';
      print("⚠️ Email was null, using fallback: $_userEmail");
    }

    // Validate and set phone number with proper fallback
    _userPhone = currentUser!.phoneNumber;
    if (_userPhone == null || _userPhone!.isEmpty) {
      // Use a valid Indian phone number format as fallback
      _userPhone = '9876543210';
      print("⚠️ Phone was null, using fallback: $_userPhone");
    }

    print("✅ Final user data:");
    print("   User ID: $userId");
    print("   Email: $_userEmail");
    print("   Phone: $_userPhone");

    setState(() {
      _isLoading = false;
    });
  }

  Future<String?> fetchOrderToken(double amount) async {
    try {
      // Validate all required fields
      if (userId == null || _userEmail == null || _userPhone == null) {
        print("❌ Missing user data:");
        print("   User ID: $userId");
        print("   Email: $_userEmail");
        print("   Phone: $_userPhone");
        if (mounted) {
          showSnackbar(
              "User information incomplete. Please check your profile.");
        }
        return null;
      }

      // Validate amount
      if (amount <= 0.49) {
        if (mounted) {
          showSnackbar('Invalid payment amount. Please select a valid amount.');
        }
        return null;
      }

      // Prepare request body
      final Map<String, dynamic> requestBody = {
        "amount": amount,
        "customer_id": userId!,
        "customer_email": _userEmail!,
        "customer_phone": _userPhone!,
      };

      print("🔄 Making request to Cloud Function:");
      print("   URL: $cloudFunctionUrl");
      print("   Body: $requestBody");

      final response = await http
          .post(
            Uri.parse(cloudFunctionUrl),
            headers: {
              "Content-Type": "application/json",
              "Accept": "application/json",
            },
            body: jsonEncode(requestBody),
          )
          .timeout(const Duration(seconds: 30));

      print("📡 Response status: ${response.statusCode}");
      print("📡 Response body: ${response.body}");

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final sessionId = data["payment_session_id"];

        if (sessionId != null && sessionId is String) {
          print("✅ Order token received: ${sessionId.substring(0, 20)}...");
          return sessionId;
        } else {
          print("❌ Invalid session ID in response: $sessionId");
          if (mounted) {
            showSnackbar("Invalid response from payment server.");
          }
          return null;
        }
      } else {
        print("⚠️ HTTP Error ${response.statusCode}: ${response.body}");
        if (mounted) {
          showSnackbar("Payment service error. Please try again.");
        }
        return null;
      }
    } on http.ClientException catch (e) {
      print("❌ Network error: $e");
      if (mounted) {
        showSnackbar("Network error. Please check your internet connection.");
      }
      return null;
    } on TimeoutException catch (e) {
      print("❌ Request timeout: $e");
      if (mounted) {
        showSnackbar("Request timeout. Please try again.");
      }
      return null;
    } catch (e) {
      print("❌ Unexpected error fetching order token: $e");
      if (mounted) {
        showSnackbar("Unexpected error occurred. Please try again.");
      }
      return null;
    }
  }

  void initiatePayment() async {
    if (!mounted) return;

    if (currentUser == null) {
      showSnackbar("Please login to continue");
      return;
    }

    // Re-validate user data
    if (userId == null || _userEmail == null || _userPhone == null) {
      _initializeUserData();
      showSnackbar("Please wait while we load your information...");
      return;
    }

    print("🔄 Fetching order token for amount: $amount");

    String? sessionId = await fetchOrderToken(amount);

    if (sessionId == null) {
      print("⚠️ Failed to get session ID");
      return;
    }

    print("✅ Session ID received: ${sessionId.substring(0, 20)}...");

    try {
      var session = CFSessionBuilder()
          .setEnvironment(CFEnvironment.PRODUCTION)
          .setOrderId('order_${DateTime.now().millisecondsSinceEpoch}')
          .setPaymentSessionId(sessionId)
          .build();

      var cfWebCheckout =
          CFWebCheckoutPaymentBuilder().setSession(session).build();
      var cfPaymentGateway = CFPaymentGatewayService();

      cfPaymentGateway.setCallback((orderId) {
        print("✅ Payment Successful: $orderId");
        if (mounted) {
          showSnackbar("Payment Successful: $orderId");
          _handlePaymentSuccess(orderId);
        }
      }, (error, orderId) {
        print("❌ Payment Failed: $error");
        if (mounted) {
          _handlePaymentError(orderId, error as String);
        }
      });

      print("🚀 Initiating payment...");
      cfPaymentGateway.doPayment(cfWebCheckout);
    } catch (e) {
      print("❌ Payment Initiation Error: $e");
      if (mounted) {
        showSnackbar("Payment initialization failed: $e");
      }
    }
  }

  void _handlePaymentSuccess(String orderId) async {
    if (!mounted) return;

    try {
      if (currentUser == null || userId == null) {
        print("❌ Error: User not authenticated in _handlePaymentSuccess");
        showSnackbar("Error: Please login again to process payment.");
        return;
      }

      int coinsEarned = _calculateCoinsEarned(amount);

      await FirebaseFirestore.instance.collection('Payments').add({
        'amount': amount,
        'date': Timestamp.now(),
        'supercoin': coinsEarned,
        'buyer_id': userId,
        'payment_id': orderId,
        'type': 'supercoin',
        'status': 'Success',
        'email': currentUser!.email,
        'contact_number': currentUser!.phoneNumber,
      });

      await _updateUserSupercoin(coinsEarned);

      print("✅ Payment details saved to Firestore.");
      if (mounted) {
        showSnackbar("🎉 SuperCoins added successfully!");
      }
    } catch (e) {
      print("❌ Error in _handlePaymentSuccess: $e");
      if (mounted) {
        showSnackbar(
            "Payment successful but failed to update coins. Please contact support.");
      }
    }
  }

  Future<void> _updateUserSupercoin(int coins) async {
    if (!mounted) return;

    try {
      if (userId == null) {
        print("❌ userId is null, cannot update coins");
        showSnackbar("Error: User not found. Please restart the app.");
        return;
      }

      print("🔄 Updating supercoin for userId: $userId");

      final userDoc = await FirebaseFirestore.instance
          .collection('Users')
          .doc(userId)
          .get();

      if (!userDoc.exists) {
        print("❌ User document not found");
        if (mounted) {
          showSnackbar("Error: User not found");
        }
        return;
      }

      int currentSupercoin = 0;
      try {
        var supercoinField = userDoc.get('supercoin');
        if (supercoinField is int) {
          currentSupercoin = supercoinField;
        } else if (supercoinField is String) {
          currentSupercoin = int.tryParse(supercoinField) ?? 0;
        }
      } catch (e) {
        print("⚠️ supercoin field not found or invalid, defaulting to 0");
        currentSupercoin = 0;
      }

      int updatedSupercoin = currentSupercoin + coins;

      await FirebaseFirestore.instance.collection('Users').doc(userId).update({
        'supercoin': updatedSupercoin,
      });

      print(
          "✅ Coins updated successfully: $currentSupercoin → $updatedSupercoin (+$coins)");
    } catch (e) {
      print("❌ Error in _updateUserSupercoin: $e");
      if (mounted) {
        showSnackbar("Failed to update coins: $e");
      }
    }
  }

  void _handlePaymentError(String? orderId, String error) async {
    if (!mounted) return;

    try {
      await FirebaseFirestore.instance.collection('Payments').add({
        'amount': amount,
        'date': Timestamp.now(),
        'buyer_id': userId,
        'payment_id': orderId ?? 'N/A',
        'type': 'supercoin',
        'status': 'Failed',
        'error_message': error,
        'email': currentUser!.email,
        'contact_number': currentUser!.phoneNumber,
      });

      print("❌ Payment failed details saved to Firestore.");
      if (mounted) {
        showSnackbar("Payment failed: $error");
      }
    } catch (e) {
      print("❌ Error saving failed payment: $e");
    }
  }

  void showSnackbar(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  void initState() {
    super.initState();
    print("🔍 Initializing SupercoinMainScreen");
    print("👤 Current User UID: ${currentUser!.uid}");
    print("📧 Current User Email: ${currentUser!.email}");
    print("📱 Current User Phone: ${currentUser!.phoneNumber}");
    print("🆔 Passed User ID: ${widget.userId}");

    _initializeUserData();

    // Initialize animations
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeIn),
    );
    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
    );

    // Use the passed userId or use current user UID as fallback
    if (widget.userId != null) {
      setState(() {
        userId = widget.userId;
        _isLoading = false;
      });
    } else {
      // If no userId passed, use current user UID
      setState(() {
        userId = currentUser!.uid;
        _isLoading = false;
      });
    }
    _animationController.forward();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<ConnectivityResult>(
      stream: NetworkHelper.connectivityStream.map(
          (list) => list.isNotEmpty ? list.first : ConnectivityResult.none),
      builder: (context, connectivitySnapshot) {
        final isOnline = connectivitySnapshot.data != ConnectivityResult.none;

        if (!isOnline) {
          return _buildOfflineUI();
        }

        try {
          return _buildPageScreenUI(context);
        } catch (e, stackTrace) {
          print("❌ Error building SupercoinScreen: $e");
          print("Stack trace: $stackTrace");
          return _buildErrorUI(e.toString());
        }
      },
    );
  }

  Widget _buildErrorUI(String error) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text('Error', style: TextStyle(color: Colors.white)),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 80, color: Colors.red),
              const SizedBox(height: 20),
              const Text(
                'Something went wrong',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                error,
                style: const TextStyle(color: Colors.white70),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 30),
              ElevatedButton(
                onPressed: () {
                  setState(() {
                    _isLoading = true;
                    _errorMessage = null;
                  });
                  // Just reload the screen
                  setState(() {
                    _isLoading = false;
                  });
                },
                child: const Text('Retry'),
              ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Go Back',
                    style: TextStyle(color: Colors.white70)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOfflineUI() {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            NoWifiIcon(
                size: 150,
                color: Theme.of(context).colorScheme.primary.withOpacity(0.5)),
            const SizedBox(height: 20),
            Text(
              'No Internet Connection',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: Theme.of(context).colorScheme.tertiary,
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 10),
            Text('Please check your network settings',
                style: Theme.of(context).textTheme.bodyLarge!.copyWith(
                      color: Theme.of(context).colorScheme.tertiary,
                    )),
            const SizedBox(height: 20),
            FilledButton.icon(
              icon: const Icon(Icons.refresh),
              label: const Text('Retry Connection'),
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.tertiary,
                foregroundColor: Theme.of(context).colorScheme.onTertiary,
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
              onPressed: () async {
                final result = await Connectivity().checkConnectivity();
                if (result != ConnectivityResult.none && mounted) {
                  setState(() {
                    _isLoading = false;
                  });
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPageScreenUI(BuildContext context) {
    final effectiveUserId = userId;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        leading: const BackButtonWidget(),
        title: Text(
          'SuperCoins',
          style: CustomTextStyle.titleLarge(context).copyWith(
            color: Theme.of(context).colorScheme.onSurface,
            fontWeight: FontWeight.bold,
            fontSize: 24,
            fontFamily: 'Poppins',
          ),
        ),
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: LoadingProgressIndicator())
          : _errorMessage != null
              ? _buildErrorState()
              : effectiveUserId == null
                  ? _buildUserNotFoundState()
                  : FadeTransition(
                      opacity: _fadeAnimation,
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        child: Column(
                          children: [
                            const SizedBox(height: 20),
                            ScaleTransition(
                              scale: _scaleAnimation,
                              child: _buildBalanceCard(context),
                            ),
                            const SizedBox(height: 30),
                            _buildDenominationsSection(context),
                            const SizedBox(height: 30),
                            _buildHistorySection(context),
                          ],
                        ),
                      ),
                    ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 80,
              color: Theme.of(context).colorScheme.error,
            ),
            const SizedBox(height: 20),
            Text(
              "Unable to Load Data",
              style: CustomTextStyle.titleLarge(context).copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              _errorMessage ?? "Unknown error occurred",
              style: CustomTextStyle.bodyMedium(context),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              icon: const Icon(Icons.refresh),
              label: const Text("Retry"),
              onPressed: () {
                setState(() {
                  _isLoading = false;
                  _errorMessage = null;
                });
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUserNotFoundState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.person_off_outlined,
            size: 80,
            color: Theme.of(context).colorScheme.error,
          ),
          const SizedBox(height: 20),
          Text(
            "Unable to Load Account",
            style: CustomTextStyle.titleLarge(context),
          ),
          const SizedBox(height: 10),
          Text(
            "Please try again or contact support",
            style: CustomTextStyle.bodyMedium(context),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: () {
              setState(() {
                _isLoading = false;
              });
            },
            child: const Text("Retry"),
          ),
        ],
      ),
    );
  }

  Widget _buildBalanceCard(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(30),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 15.0, sigmaY: 15.0),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(30),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(30),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      ThemeHandler.aprimaryColorWithAlpha(context),
                      ThemeHandler.aprimaryColorWithAlpha(context)
                          .withOpacity(0.8),
                    ],
                  ),
                  border: Border.all(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withOpacity(0.1),
                    width: 1.5,
                  ),
                ),
                child: Column(
                  children: [
                    Text(
                      "Your Balance",
                      style: CustomTextStyle.bodyMedium(context).copyWith(
                        color: Theme.of(context).brightness == Brightness.dark
                            ? Colors.white
                            : Colors.black,
                        letterSpacing: 1.2,
                        fontWeight: FontWeight.bold,
                        fontSize: 24,
                        fontFamily: 'Poppins',
                      ),
                    ),
                    const SizedBox(height: 15),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            shape: BoxShape.circle,
                          ),
                          child: Image.network(
                            'https://static.vecteezy.com/system/resources/previews/024/043/960/original/money-coins-clipart-transparent-background-free-png.png',
                            width: 60,
                            height: 60,
                          ),
                        ),
                        const SizedBox(width: 15),
                        SupercoinBalance(userId: userId)
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            top: -20,
            right: -20,
            child: Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color.fromARGB(255, 255, 193, 5).withOpacity(0.1),
              ),
            ),
          ),
          Positioned(
            bottom: -30,
            left: -30,
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.orange.withOpacity(0.1),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDenominationsSection(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 30),
          child: Row(
            children: [
              Container(
                width: 4,
                height: 24,
                decoration: BoxDecoration(
                  color: const Color.fromARGB(255, 255, 193, 5),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                "Quick Recharge",
                style: CustomTextStyle.titleMedium(context).copyWith(
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.onSurface,
                  fontSize: 20,
                  fontFamily: 'Poppins',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          physics: const BouncingScrollPhysics(),
          child: Row(
            children: [
              _buildEnhancedCoinAmount('25'),
              _buildEnhancedCoinAmount('50'),
              _buildEnhancedCoinAmount('100'),
              _buildEnhancedCoinAmount('500'),
              _buildEnhancedCoinAmount('1000'),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildEnhancedCoinAmount(String amounts) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: GestureDetector(
        onTap: () {
          if (userId == null) {
            showSnackbar("Please wait while we load your account details");
            return;
          }

          int coins = _calculateCoinsForAmount(double.parse(amounts));
          showPaymentBottomSheet(
            context,
            amountcal: amounts,
            coins: coins.toString(),
          );
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                ThemeHandler.aprimaryColorWithAlpha(context),
                ThemeHandler.aprimaryColorWithAlpha(context).withOpacity(0.7),
              ],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.3),
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: ThemeHandler.aprimaryColorWithAlpha(context)
                    .withOpacity(0.3),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            children: [
              Text(
                '₹$amounts',
                style: CustomTextStyle.titleMedium(context).copyWith(
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${_calculateCoinsForAmount(double.parse(amounts))} coins',
                style: CustomTextStyle.bodySmall(context).copyWith(
                  color: const Color.fromARGB(255, 255, 193, 5),
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                  fontFamily: 'Poppins',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  int _calculateCoinsForAmount(double amount) {
    if (amount == 25.0) {
      return 12;
    }
    return (amount / 2).floor();
  }

  int _calculateCoinsEarned(double amount) {
    return _calculateCoinsForAmount(amount);
  }

  Widget _buildHistorySection(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 30),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 4,
                    height: 24,
                    decoration: BoxDecoration(
                      color: const Color.fromARGB(255, 255, 193, 5),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    "Recent Transactions",
                    style: CustomTextStyle.titleMedium(context).copyWith(
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onSurface,
                      fontSize: 20,
                      fontFamily: 'Poppins',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.35,
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('Payments')
                .where('type', isEqualTo: 'supercoin')
                .where('buyer_id', isEqualTo: userId)
                .limit(3)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: LoadingProgressIndicator());
              }
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.history,
                        size: 80,
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withOpacity(0.3),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        "No Transactions Yet",
                        style: CustomTextStyle.bodyLarge(context).copyWith(
                          fontWeight: FontWeight.w600,
                          color: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withOpacity(0.6),
                          fontSize: 20,
                          fontFamily: 'Poppins',
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        "Start by recharging your SuperCoins",
                        style: CustomTextStyle.bodySmall(context).copyWith(
                          color: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withOpacity(0.5),
                          fontSize: 16,
                          fontFamily: 'Poppins',
                        ),
                      ),
                    ],
                  ),
                );
              }

              var payments = snapshot.data!.docs;

              return ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                physics: const BouncingScrollPhysics(),
                itemCount: payments.length,
                itemBuilder: (context, index) {
                  Supercoin coin = Supercoin.fromFirestore(payments[index]);

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 15),
                    child: GestureDetector(
                      onTap: () {
                        int displayCoins = _calculateCoinsEarned(coin.amount);

                        Map<String, dynamic> transaction = {
                          'supercoin': displayCoins,
                          'amount': coin.amount,
                          'date': coin.date.toDate().toString().split(' ')[0],
                          'time': _formatFirebaseTimestamp(coin.date),
                          'type': 'supercoin',
                          'buyer_id': coin.buyerId,
                          'payment_id': coin.paymentId,
                        };
                        _showTransactionDetails(context, transaction);
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                            colors: [
                              ThemeHandler.aprimaryColorWithAlpha(context),
                              ThemeHandler.aprimaryColorWithAlpha(context)
                                  .withOpacity(0.7),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withOpacity(0.1),
                            width: 1,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color:
                                  ThemeHandler.aprimaryColorWithAlpha(context)
                                      .withOpacity(0.2),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(15),
                                ),
                                child: Image.network(
                                  'https://static.vecteezy.com/system/resources/previews/024/043/960/original/money-coins-clipart-transparent-background-free-png.png',
                                  width: 35,
                                  height: 35,
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color.fromARGB(
                                                    255, 255, 193, 5)
                                                .withOpacity(0.3),
                                            borderRadius:
                                                BorderRadius.circular(8),
                                          ),
                                          child: Text(
                                            "${_calculateCoinsForAmount(coin.amount)} Coins",
                                            style: CustomTextStyle.bodySmall(
                                                    context)
                                                .copyWith(
                                              fontWeight: FontWeight.bold,
                                              color: const Color.fromARGB(
                                                  255, 255, 193, 5),
                                              fontSize: 14,
                                              fontFamily: 'Poppins',
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      _formatFirebaseTimestamp(coin.date),
                                      style: CustomTextStyle.bodySmall(context)
                                          .copyWith(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface
                                            .withOpacity(0.6),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    "₹${coin.amount}",
                                    style: CustomTextStyle.titleMedium(context)
                                        .copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface,
                                      fontSize: 20,
                                      fontFamily: 'Poppins',
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.green.withOpacity(0.2),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      "Success",
                                      style: CustomTextStyle.bodySmall(context)
                                          .copyWith(
                                        color: Colors.green,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 14,
                                        fontFamily: 'Poppins',
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
        const SizedBox(height: 20),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: GestureDetector(
            onTap: () => Get.to(() => HistorySupercoinScreen(userID: userId!)),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    ThemeHandler.aprimaryColorWithAlpha(context),
                    ThemeHandler.aprimaryColorWithAlpha(context)
                        .withOpacity(0.8),
                  ],
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color:
                      Theme.of(context).colorScheme.onSurface.withOpacity(0.2),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: ThemeHandler.aprimaryColorWithAlpha(context)
                        .withOpacity(0.3),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    "View All Transactions",
                    style: CustomTextStyle.bodyLarge(context).copyWith(
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onSurface,
                      fontSize: 20,
                      fontFamily: 'Poppins',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    Icons.arrow_forward_ios,
                    size: 16,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 30),
      ],
    );
  }

  String _formatFirebaseTimestamp(Timestamp timestamp) {
    try {
      DateTime dateTime = timestamp.toDate();
      return DateFormat('h:mm a').format(dateTime);
    } catch (e) {
      return "N/A";
    }
  }

  void _showTransactionDetails(
      BuildContext context, Map<String, dynamic> transaction) {
    showModalBottomSheet(
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      context: context,
      builder: (BuildContext context) {
        return Container(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.onSurface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 50,
                  height: 5,
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade400,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        const Color.fromARGB(255, 255, 193, 5).withOpacity(0.2),
                        Colors.orange.withOpacity(0.1),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    children: [
                      Icon(Icons.receipt_long,
                          size: 50,
                          color: Theme.of(context).colorScheme.surface),
                      const SizedBox(height: 12),
                      Text(
                        "Transaction Details",
                        style: CustomTextStyle.titleLarge(context).copyWith(
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.surface,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                _buildDetailRow(
                    context,
                    Icons.monetization_on,
                    "Supercoin Earned",
                    "${transaction['supercoin']}",
                    Colors.orange),
                _buildDetailRow(context, Icons.attach_money, "Amount",
                    "₹${transaction['amount']}", Colors.green),
                _buildDetailRow(context, Icons.calendar_today, "Date",
                    transaction['date'].toString(), Colors.blue),
                _buildDetailRow(context, Icons.access_time, "Time",
                    transaction['time'].toString(), Colors.purple),
                _buildDetailRow(context, Icons.category, "Type",
                    transaction['type'], Colors.teal),
                _buildDetailRow(context, Icons.payment, "Payment ID",
                    transaction['payment_id'], Colors.red),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor:
                          ThemeHandler.aprimaryColorWithAlpha(context),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                      elevation: 0,
                    ),
                    onPressed: () => Navigator.pop(context),
                    child: Text(
                      "Close",
                      style: CustomTextStyle.bodyLarge(context).copyWith(
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.surface,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildDetailRow(BuildContext context, IconData icon, String label,
      String value, Color iconColor) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: ThemeHandler.aprimaryColorWithAlpha(context).withOpacity(0.3),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: iconColor.withOpacity(0.2),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: iconColor, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: CustomTextStyle.bodySmall(context).copyWith(
                      color: Theme.of(context)
                          .colorScheme
                          .surface
                          .withOpacity(0.7),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    style: CustomTextStyle.bodyMedium(context).copyWith(
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.surface,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void showPaymentBottomSheet(
    BuildContext context, {
    required String amountcal,
    required String coins,
  }) {
    bool isFinished = false;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return Container(
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.onSurface,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(30)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(28.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 50,
                      height: 5,
                      margin: const EdgeInsets.only(bottom: 20),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade400,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            const Color.fromARGB(255, 176, 5, 255)
                                .withOpacity(0.2),
                            const Color.fromARGB(255, 176, 5, 255)
                                .withOpacity(0.1),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Column(
                        children: [
                          Icon(Icons.shopping_cart_checkout,
                              size: 50,
                              color: Theme.of(context).colorScheme.surface),
                          const SizedBox(height: 12),
                          Text(
                            "Confirm Your Purchase",
                            style: CustomTextStyle.titleLarge(context).copyWith(
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).colorScheme.surface,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: ThemeHandler.aprimaryColorWithAlpha(context)
                            .withOpacity(0.3),
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                "Amount to Pay",
                                style: CustomTextStyle.bodyMedium(context)
                                    .copyWith(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .surface
                                      .withOpacity(0.8),
                                ),
                              ),
                              Text(
                                "₹ $amountcal",
                                style: CustomTextStyle.titleMedium(context)
                                    .copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: Theme.of(context).colorScheme.surface,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Divider(
                              color: Theme.of(context)
                                  .colorScheme
                                  .surface
                                  .withOpacity(0.2)),
                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                "Coins to Receive",
                                style: CustomTextStyle.bodyMedium(context)
                                    .copyWith(
                                  color: Theme.of(context).colorScheme.surface,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: Colors.green.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.add_circle,
                                        color: Colors.green, size: 18),
                                    const SizedBox(width: 4),
                                    Text(
                                      "$coins Coins",
                                      style: CustomTextStyle.bodyMedium(context)
                                          .copyWith(
                                        fontWeight: FontWeight.bold,
                                        color: Colors.green,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 30),
                    SwipeableButtonView(
                      buttonText: "Swipe to Pay",
                      buttonWidget:
                          const Icon(Icons.arrow_forward, color: Colors.white),
                      activeColor: const Color.fromARGB(255, 188, 5, 255),
                      isFinished: isFinished,
                      onWaitingProcess: () {
                        Future.delayed(const Duration(seconds: 1), () {
                          setState(() {
                            isFinished = true;
                          });
                        });
                      },
                      onFinish: () {
                        Navigator.pop(context);
                        amount = double.tryParse(amountcal) ?? 1.00;
                        initiatePayment();
                        setState(() {
                          isFinished = false;
                        });
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class SupercoinBalance extends StatelessWidget {
  final String? userId;

  const SupercoinBalance({super.key, required this.userId});

  @override
  Widget build(BuildContext context) {
    if (userId == null) {
      return _buildBalanceContainer(
          context, "0", const Color.fromARGB(255, 255, 193, 5));
    }

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('Users')
          .doc(userId!)
          .snapshots(),
      builder: (context, userSnapshot) {
        if (userSnapshot.connectionState == ConnectionState.waiting) {
          return _buildBalanceContainer(context, "Loading...", Colors.grey);
        }

        if (userSnapshot.hasError) {
          return _buildBalanceContainer(context, "Error", Colors.red);
        }

        if (!userSnapshot.hasData || !userSnapshot.data!.exists) {
          return _buildBalanceContainer(
              context, "0", const Color.fromARGB(255, 255, 193, 5));
        }

        try {
          var userData = userSnapshot.data!;
          var supercoinValue = userData['supercoin'];

          String totalSupercoins = '0';
          if (supercoinValue != null) {
            totalSupercoins = supercoinValue.toString();
          }

          return _buildBalanceContainer(
              context, totalSupercoins, const Color.fromARGB(255, 255, 193, 5));
        } catch (e) {
          return _buildBalanceContainer(
              context, "0", const Color.fromARGB(255, 255, 193, 5));
        }
      },
    );
  }

  Widget _buildBalanceContainer(
      BuildContext context, String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: color.withOpacity(0.3),
          width: 2,
        ),
      ),
      child: Text(
        text,
        style: CustomTextStyle.displaySmall(context).copyWith(
          fontWeight: FontWeight.bold,
          color: color,
          fontSize: 20,
          fontFamily: 'Poppins',
          shadows: [
            Shadow(
              color: color.withOpacity(0.5),
              blurRadius: 10,
            ),
          ],
        ),
      ),
    );
  }
}
