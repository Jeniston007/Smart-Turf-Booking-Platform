import 'package:turf/components/loading_progress_indicator.dart';
import 'package:turf/screens/admin/templates/marketing_subscription_template.dart';
import 'package:turf/screens/owner/marketing_subscription/owner_marketing_service.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:turf/widgets/back_button.dart';
import 'package:turf/widgets/scaffold_gradient.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class MarketingSubscriptionScreen extends StatefulWidget {
  const MarketingSubscriptionScreen({super.key, required this.turfId});

  final String turfId;

  @override
  State<MarketingSubscriptionScreen> createState() =>
      _MarketingSubscriptionScreenState();
}

class _MarketingSubscriptionScreenState
    extends State<MarketingSubscriptionScreen> {
  final OwnerMarketingService _ownerMarketingService = OwnerMarketingService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(gradient: scaffoldGradient(context)),
        child: Column(
          children: [
            const SizedBox(
              height: 30,
            ),
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Row(
                spacing: 8,
                children: [
                  const BackButtonWidget(),
                  Text(
                    'Marketing Subscription',
                    style: CustomTextStyle.bodyLarge(context).copyWith(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            Center(
              child: SizedBox(
                height: 500,
                child: FutureBuilder<List<MarketingSubscriptionTemplate>>(
                    future: _ownerMarketingService.getSubscriptionData(),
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
  OwnerMarketingService ownerMarketingService = OwnerMarketingService();

  void _activateMarketingSubscription() async {
    User? user = FirebaseAuth.instance.currentUser;
    String? email = user!.email;
    if (email != null) {
      bool isActivated = await ownerMarketingService.validateIsSubscription(
          turfDocId: widget.turfId,
          ownerEmail: email,
          subsName: widget.subscriptionName);
      print(isActivated);

      if (isActivated) {
        setState(() {
          Get.snackbar(
              'Warning', 'It\'s already in the list of active subscriptions',
              snackPosition: SnackPosition.BOTTOM);
        });
        return;
      }
      await ownerMarketingService.createOrUpdateOwnerMarketingSubscription(
          turfDocId: widget.turfId,
          subsName: widget.subscriptionName,
          ownerEmail: email);
      Get.snackbar(
          'Success', 'Owner Marketing Subscription activated successfully',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.green.shade300);
      Get.back();
    }
  }

  @override
  Widget build(BuildContext context) {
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
                    text: "\$${widget.price}",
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
                  onPressed: () {
                    _activateMarketingSubscription();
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
            Expanded(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: widget.features.length,
                itemBuilder: (context, index) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 5),
                    child: Row(
                      children: [
                        const Icon(Icons.check, color: Colors.green, size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(widget.features[index],
                              style: const TextStyle(fontSize: 14)),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
