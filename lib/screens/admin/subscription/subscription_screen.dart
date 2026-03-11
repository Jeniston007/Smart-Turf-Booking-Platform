import 'package:turf/screens/admin/subscription/create_main_subscription.dart';
import 'package:turf/screens/admin/subscription/edit_main_subscription.dart';
import 'package:turf/screens/admin/subscription/subscription_service.dart';
// import 'package:turf/screens/admin/subscription/user_subscriptions/user_subscription_screen.dart';
import 'package:turf/screens/admin/templates/subscription_template.dart';
import 'package:turf/screens/routes/admin_menu_list.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class SubscriptionMainScreen extends StatelessWidget {
  SubscriptionMainScreen({super.key});

  final MainSubscriptionService _subscriptionService =
      MainSubscriptionService();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        double totalWidth = constraints.maxWidth;
        bool isMobile = totalWidth < 600;
        bool isTablet = totalWidth >= 600 && totalWidth < 1024;
        bool isDesktop = totalWidth >= 1024;

        return Scaffold(
          drawer: totalWidth < 800
              ? const Drawer(
                  width: 250,
                  child: AdminMenuList(),
                )
              : null,
          floatingActionButton: FloatingActionButton(
            onPressed: () {
              Get.to(const CreateMainSubscription());
            },
            child: const Icon(FluentIcons.add_24_regular),
          ),
          appBar: AppBar(
            title: Text(
              "Subscription",
              style: TextStyle(fontSize: isMobile ? 18 : 22),
            ),
          ),
          body: Padding(
            padding: EdgeInsets.all(isMobile ? 8.0 : 12.0),
            child: StreamBuilder<List<SubscriptionTemplate>>(
                stream: _subscriptionService.fetchSubscriptionStream(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return Center(child: Text('Error: ${snapshot.error}'));
                  }

                  final subsData = snapshot.data!;

                  if (snapshot.data!.isEmpty) {
                    return Center(
                      child: Text(
                        'No Subscription found',
                        style: CustomTextStyle.labelMedium(context).copyWith(
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                    );
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: isMobile ? 8.0 : 16.0,
                          vertical: 8.0,
                        ),
                        child: Text(
                          'Available Subscriptions',
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(
                                fontWeight: FontWeight.bold,
                                fontSize: isMobile ? 18 : 24,
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                        ),
                      ),
                      SizedBox(height: isMobile ? 8 : 16),
                      Expanded(
                        child: SizedBox(
                          height: isMobile ? 500 : 550,
                          child: PageView.builder(
                            controller: PageController(
                              viewportFraction: isMobile
                                  ? 0.85
                                  : isTablet
                                      ? 0.5
                                      : totalWidth < 1400
                                          ? 0.35
                                          : 0.3,
                            ),
                            padEnds: true,
                            itemCount: subsData.length,
                            itemBuilder: (context, index) {
                              return Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: isMobile ? 4.0 : 8.0,
                                  vertical: 8.0,
                                ),
                                child: SubscriptionCard(
                                  subsDocId: subsData[index].subsId,
                                  subscriptionName: subsData[index].subsName,
                                  price: subsData[index].price.toString(),
                                  features: subsData[index].features,
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ],
                  );
                }),
          ),
        );
      },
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

  final MainSubscriptionService _service = MainSubscriptionService();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        bool isCompact = constraints.maxWidth < 300;

        return ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 200, maxHeight: 600),
          child: Container(
            padding: EdgeInsets.all(isCompact ? 16 : 20),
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
            child: Stack(children: [
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.subscriptionName,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontSize: isCompact ? 16 : 18,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).textTheme.titleMedium?.color,
                        ),
                  ),
                  SizedBox(height: isCompact ? 8 : 10),
                  Text(
                    "Starts at",
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontSize: isCompact ? 12 : 14,
                          color: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.color
                              ?.withOpacity(0.8),
                        ),
                  ),
                  SizedBox(height: isCompact ? 4 : 5),
                  RichText(
                    text: TextSpan(
                      style: TextStyle(
                        color: Colors.black,
                        fontSize: isCompact ? 14 : 16,
                      ),
                      children: [
                        TextSpan(
                          text: "\$${widget.price}",
                          style: TextStyle(
                            fontSize: isCompact ? 20 : 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        TextSpan(
                          text: isCompact ? "/mo" : " per month/user",
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: isCompact ? 8 : 10),
                  const Divider(),
                  SizedBox(height: isCompact ? 8 : 10),
                  Text(
                    "Free, forever",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: isCompact ? 13 : 14,
                    ),
                  ),
                  SizedBox(height: isCompact ? 8 : 10),
                  Flexible(
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: widget.features.length,
                      itemBuilder: (context, index) {
                        return Padding(
                          padding: EdgeInsets.only(bottom: isCompact ? 4 : 5),
                          child: Row(
                            children: [
                              Icon(
                                Icons.check,
                                color: Colors.green,
                                size: isCompact ? 16 : 18,
                              ),
                              SizedBox(width: isCompact ? 6 : 8),
                              Expanded(
                                child: Text(
                                  widget.features[index],
                                  style: TextStyle(
                                    fontSize: isCompact ? 12 : 14,
                                  ),
                                ),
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
                    Get.to(EditMainSubscription(
                        subsDocId: widget.subsDocId,
                        subsName: widget.subscriptionName));
                  },
                  child: SizedBox(
                    height: isCompact ? 40 : 50,
                    width: isCompact ? 40 : 50,
                    child: CircleAvatar(
                      radius: isCompact ? 20 : 25,
                      backgroundColor: const Color.fromARGB(255, 255, 255, 255)
                          .withOpacity(0.2),
                      child: Icon(
                        Icons.edit_rounded,
                        color: const Color.fromARGB(255, 0, 0, 0),
                        size: isCompact ? 18 : 24,
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: isCompact ? 10 : 20,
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
                    height: isCompact ? 40 : 50,
                    width: isCompact ? 40 : 50,
                    child: CircleAvatar(
                      radius: isCompact ? 20 : 25,
                      backgroundColor: Colors.grey.withOpacity(0.4),
                      child: Icon(
                        Icons.delete_rounded,
                        color: Colors.red,
                        size: isCompact ? 18 : 24,
                      ),
                    ),
                  ),
                ),
              )
            ]),
          ),
        );
      },
    );
  }
}
