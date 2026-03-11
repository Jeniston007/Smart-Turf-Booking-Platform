import 'package:turf/screens/admin/6Marking_Promotion/marketing_subscription/create_subscription.dart';
import 'package:turf/screens/admin/6Marking_Promotion/marketing_subscription/edit_subscription.dart';
import 'package:turf/screens/admin/6Marking_Promotion/marketing_subscription/service.dart';
import 'package:turf/screens/admin/templates/marketing_subscription_template.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:turf/widgets/back_button.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class MarketingSubscriptionScreen extends StatelessWidget {
  MarketingSubscriptionScreen({super.key});

  final MarketingSubscriptionService _service = MarketingSubscriptionService();

  @override
  Widget build(BuildContext context) {
    double totalWidth = MediaQuery.of(context).size.width;
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Get.to(const CreateMarketingSubscriptionScreen());
        },
        child: Text(
          'Create',
          style: CustomTextStyle.bodyMedium(context).copyWith(
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
      ),
      body: Column(
        children: [
          const SizedBox(height: 40),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              spacing: 8,
              children: [
                const BackButtonWidget(),
                Text(
                  'Subscription',
                  style: CustomTextStyle.bodyLarge(context).copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: StreamBuilder<List<MarketingSubscriptionTemplate>>(
                stream: _service.fetchSubscriptionStream(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return Center(child: Text('Error: ${snapshot.error}'));
                  }

                  final subsData = snapshot.data ?? [];

                  if (subsData.isEmpty) {
                    return Center(
                      child: Text(
                        'No Subscription found',
                        style: CustomTextStyle.labelMedium(context).copyWith(
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                    );
                  }

                  return GridView.builder(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: totalWidth < 800 ? 2 : 3,
                        mainAxisSpacing: 8,
                        crossAxisSpacing: 8,
                        childAspectRatio: 0.1,
                        mainAxisExtent: totalWidth < 800
                            ? MediaQuery.sizeOf(context).width * .9
                            : MediaQuery.sizeOf(context).width * .3),
                    itemCount: subsData.length,
                    scrollDirection: Axis.vertical,
                    itemBuilder: (context, index) {
                      return SubscriptionCard(
                        subsDocId: subsData[index].subsId,
                        subscriptionName: subsData[index].subsName,
                        price: subsData[index].price.toString(),
                        features: subsData[index].features,
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class SubscriptionCard extends StatefulWidget {
  final String subsDocId;
  final String subscriptionName;
  final String price;
  final List<String> features;

  const SubscriptionCard({
    super.key,
    required this.subscriptionName,
    required this.price,
    required this.features,
    required this.subsDocId,
  });

  @override
  _SubscriptionCardState createState() => _SubscriptionCardState();
}

class _SubscriptionCardState extends State<SubscriptionCard> {
  bool isButtonHovered = false;

  final MarketingSubscriptionService _service = MarketingSubscriptionService();

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 200, maxHeight: 500),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            stops: [0.1, 0.6],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.green, Colors.white],
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 10,
              spreadRadius: 2,
            ),
          ],
        ),
        width: 200,
        child: Stack(children: [
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.subscriptionName,
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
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
              const Divider(),
              const SizedBox(height: 10),
              const Text(
                "Free, forever",
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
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
          Align(
            alignment: Alignment.topRight,
            child: GestureDetector(
              onTap: () {
                Get.to(EditMarketingSubscriptionScreen(
                    subsDocId: widget.subsDocId,
                    subsName: widget.subscriptionName));
              },
              child: SizedBox(
                height: 50,
                child: CircleAvatar(
                  radius: 50,
                  backgroundColor: Colors.grey.withOpacity(0.2),
                  child: const Icon(Icons.edit_rounded, color: Colors.blueGrey),
                ),
              ),
            ),
          ),
          Positioned(
            bottom: 20,
            right: 0,
            child: GestureDetector(
              onTap: () {
                _service.showWarningDialog(
                    context: context,
                    callback: () async {
                      await _service.deleteSubscription(widget.subsDocId);
                    });
              },
              child: SizedBox(
                height: 50,
                child: CircleAvatar(
                  radius: 50,
                  backgroundColor: Colors.grey.withOpacity(0.4),
                  child: const Icon(Icons.delete_rounded, color: Colors.red),
                ),
              ),
            ),
          )
        ]),
      ),
    );
  }
}
