import 'dart:convert';

import 'package:turf/components/loading_progress_indicator.dart';
import 'package:turf/firebase/firebase_service.dart';
import 'package:turf/screens/admin/templates/subscription_template.dart';
import 'package:turf/screens/owner/subscription/subscription_service.dart';
import 'package:turf/widgets/scaffold_gradient.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_cashfree_pg_sdk/api/cfpayment/cfwebcheckoutpayment.dart';
import 'package:flutter_cashfree_pg_sdk/api/cfpaymentgateway/cfpaymentgatewayservice.dart';
import 'package:flutter_cashfree_pg_sdk/api/cfsession/cfsession.dart';
import 'package:flutter_cashfree_pg_sdk/utils/cfenums.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:turf/widgets/back_button.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;

class OwnerSubscriptionScreen extends StatefulWidget {
  const OwnerSubscriptionScreen({super.key, required this.turfId});

  final String turfId;

  @override
  State<OwnerSubscriptionScreen> createState() =>
      _OwnerSubscriptionScreenState();
}

class _OwnerSubscriptionScreenState extends State<OwnerSubscriptionScreen> {
  final OwnerSubscriptionService _subscriptionService =
      OwnerSubscriptionService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(gradient: scaffoldGradient(context)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(
              height: 20,
            ),
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Row(
                spacing: 16,
                children: [
                  const BackButtonWidget(),
                  Text(
                    'Subscription',
                    style: CustomTextStyle.bodyLarge(context).copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
            Center(
              child: SizedBox(
                height: 500,
                child: FutureBuilder<List<SubscriptionTemplate>>(
                    future: _subscriptionService.getSubscriptionData(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: LoadingProgressIndicator());
                      }
                      if (snapshot.hasError) {
                        return const Center(
                          child: Text('Error'),
                        );
                      }
                      if (snapshot.hasData && snapshot.data != null) {
                        final subsData = snapshot.data!;
                        return ListView.builder(
                            shrinkWrap: true,
                            scrollDirection: Axis.horizontal,
                            itemCount: subsData.length,
                            itemBuilder: (context, index) {
                              return Padding(
                                padding: const EdgeInsets.all(8.0),
                                child: SubscriptionCard(
                                  turfId: widget.turfId,
                                  subscriptionName: subsData[index].subsName,
                                  features: subsData[index].features,
                                  price: double.parse(
                                      subsData[index].price.toString()),
                                ),
                              );
                            });
                      }
                      return const Center(
                        child: Text('Something went wrong'),
                      );
                    }),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SubscriptionCard extends StatefulWidget {
  final String subscriptionName;
  final double price;
  final List<String> features;
  final String turfId;

  const SubscriptionCard({
    super.key,
    required this.subscriptionName,
    required this.price,
    required this.features,
    required this.turfId,
  });

  @override
  // ignore: library_private_types_in_public_api
  _SubscriptionCardState createState() => _SubscriptionCardState();
}

class _SubscriptionCardState extends State<SubscriptionCard> {
  bool isButtonHovered = false;
  final OwnerSubscriptionService ownerSubscriptionService =
      OwnerSubscriptionService();
  final UserDataReferance userDataReferance = UserDataReferance();

  final CFPaymentGatewayService _cfPaymentGatewayService =
      CFPaymentGatewayService();

  final String cloudFunctionUrl =
      'https://us-central1-turf.cloudfunctions.net/createOrderToken';

  final _formKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  Future<bool?> _showAddPhoneBottomSheet(User user) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom,
              top: 20,
              left: 20,
              right: 20),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Add Your Phone Number',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: '10-digit mobile number',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter your phone number';
                    }
                    if (value.length != 10) {
                      return 'Please enter a valid 10-digit number';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () async {
                    if (_formKey.currentState!.validate()) {
                      final querySnapshot = await FirebaseFirestore.instance
                          .collection('Users')
                          .where('email', isEqualTo: user.email)
                          .limit(1)
                          .get();

                      if (querySnapshot.docs.isNotEmpty) {
                        final userDocId = querySnapshot.docs.first.id;
                        await FirebaseFirestore.instance
                            .collection('Users')
                            .doc(userDocId)
                            .update({'contact_number': _phoneController.text});

                        Navigator.pop(context, true);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Phone number saved!')),
                        );
                      } else {
                        Navigator.pop(context, false);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text('Could not find user profile.')),
                        );
                      }
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.deepPurpleAccent,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: const Text(
                    'Save and Continue',
                    style: TextStyle(color: Colors.black),
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<String?> fetchOrderToken(
      double amount, String customerId, String email, String phone) async {
    try {
      final response = await http.post(
        Uri.parse(cloudFunctionUrl),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "amount": amount,
          "customer_id": customerId,
          "customer_email": email,
          "customer_phone": phone,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data["payment_session_id"];
      } else {
        print("⚠️ Failed to get order token: ${response.body}");
        showSnackbar("Failed to fetch order token. Try again.");
        return null;
      }
    } catch (e) {
      print("❌ Error fetching order token: $e");
      showSnackbar("Network error. Please check your internet connection.");
      return null;
    }
  }

  void showSnackbar(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void initiatePayment() async {
    print("🔄 Fetching order token...");

    User? user = FirebaseAuth.instance.currentUser;

    if (user == null || user.email == null) {
      print("❌ User not logged in or missing details.");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("User details missing.")),
      );
      return;
    }

    String email = user.email!;
    String userId = user.uid;
    String contactNo = "";

    bool isActiveSubscription =
        await ownerSubscriptionService.validateIsSubscription(
            turfDocId: widget.turfId,
            ownerEmail: user.email!,
            subsName: widget.subscriptionName);

    if (isActiveSubscription) {
      Get.snackbar('Error', 'Owner subscription is already exist',
          snackPosition: SnackPosition.BOTTOM);
      print('${widget.subscriptionName} subscription is already exists');
      return;
    }

    try {
      var querySnapshot = await FirebaseFirestore.instance
          .collection('Users')
          .where('email', isEqualTo: email)
          .limit(1)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        contactNo = querySnapshot.docs.first.data()['contact_number'] ?? "";
      }
    } catch (e) {
      print("❌ Error fetching user contact number: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error fetching user contact number: $e")),
      );
      return;
    }

    // Ensure contact number is available
    if (contactNo.isEmpty) {
      print("❌ Contact number not found for user. Showing bottom sheet.");
      final bool? numberAdded = await _showAddPhoneBottomSheet(user);

      if (numberAdded == true) {
        initiatePayment();
      }
      return;
    }

    String? sessionId =
        await fetchOrderToken(widget.price, userId, email, contactNo);

    if (sessionId == null) {
      print("⚠️ Failed to get session ID");
      return;
    }

    print("✅ Session ID received: $sessionId");

    try {
      var session = CFSessionBuilder()
          .setEnvironment(
              CFEnvironment.PRODUCTION) // Use SANDBOX for live payments
          .setOrderId(
              'order_${DateTime.now().millisecondsSinceEpoch}') // Unique order ID
          .setPaymentSessionId(sessionId)
          .build();

      var cfWebCheckout =
          CFWebCheckoutPaymentBuilder().setSession(session).build();
      var cfPaymentGateway = CFPaymentGatewayService();

      /// Success & Failure Callbacks
      cfPaymentGateway.setCallback((orderId) {
        print("✅ Payment Successful: $orderId");
        showSnackbar("Payment Successful: $orderId");
        ownerSubscriptionService
            .createOrUpdateOwnerSubscription(
          subsName: widget.subscriptionName,
          ownerEmail: ownerSubscriptionService.currentUser.email!,
          turfDocId: widget.turfId,
        )
            .whenComplete(() {
          Get.snackbar('Success',
              'Owner Subscription is created or updated successfully',
              snackPosition: SnackPosition.BOTTOM);
        });
      }, (error, orderId) {
        print("❌ Payment Failed: $error");
        showSnackbar("Payment Failed: $error");
      });

      print("🚀 Initiating payment...");
      cfPaymentGateway.doPayment(cfWebCheckout);
    } catch (e) {
      print("❌ Payment Error: $e");
      showSnackbar("Payment Error: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    final String formattedPrice = widget.price.toStringAsFixed(2);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 180, maxHeight: 500),
      child: Container(
        padding: const EdgeInsets.only(left: 16, right: 16, top: 16, bottom: 8),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
              stops: [0.1, 0.6],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.green, Colors.white]),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              // ignore: deprecated_member_use
              color: Colors.black.withOpacity(0.1),
              blurRadius: 10,
              spreadRadius: 2,
            ),
          ],
        ),
        width: 300, // Adjust width as needed
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.subscriptionName,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Text(
              "Starts at",
              style: TextStyle(fontSize: 14, color: Colors.grey[700]),
            ),
            const SizedBox(height: 5),
            RichText(
              text: TextSpan(
                style: const TextStyle(color: Colors.black, fontSize: 16),
                children: [
                  TextSpan(
                    text: "₹ $formattedPrice",
                    style: const TextStyle(
                        fontSize: 24, fontWeight: FontWeight.bold),
                  ),
                  const TextSpan(text: " per month/user"),
                ],
              ),
            ),
            const SizedBox(height: 10),
            MouseRegion(
              onEnter: (_) => setState(() => isButtonHovered = true),
              onExit: (_) => setState(() => isButtonHovered = false),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 500),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  gradient: isButtonHovered
                      ? const LinearGradient(
                          colors: [Colors.white, Colors.transparent])
                      : null,
                ),
                child: ElevatedButton(
                  onPressed: () async {
                    initiatePayment();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor:
                        isButtonHovered ? Colors.transparent : Colors.white24,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 45),
                    shadowColor: Colors.transparent,
                  ),
                  child: const Text("Get started"),
                ),
              ),
            ),
            const SizedBox(height: 15),
            const Divider(),
            const SizedBox(height: 10),
            const Text(
              "Free, forever",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            // Column(
            //   crossAxisAlignment: CrossAxisAlignment.start,
            //   children: widget.features.map((feature) {
            //     return ;
            //   }).toList(),
            // ),
            Expanded(
              child: ListView.builder(
                  itemCount: widget.features.length,
                  itemBuilder: (context, index) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 5),
                      child: Row(
                        children: [
                          const Icon(Icons.check,
                              color: Colors.green, size: 18),
                          const SizedBox(width: 8),
                          Expanded(
                              child: Text(widget.features[index],
                                  style: const TextStyle(fontSize: 14))),
                        ],
                      ),
                    );
                  }),
            )
          ],
        ),
      ),
    );
  }
}
