// Marketing/Promotion Screen
import 'package:turf/screens/admin/6Marking_Promotion/company_coupon_management/coupon_listing_screen.dart';
import 'package:turf/screens/admin/6Marking_Promotion/marketing_subscription/marketing_subscription.dart';
import 'package:turf/screens/routes/admin_menu_list.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class MarketingPromotionScreen extends StatefulWidget {
  const MarketingPromotionScreen({super.key});

  @override
  State<MarketingPromotionScreen> createState() =>
      _MarketingPromotionScreenState();
}

class _MarketingPromotionScreenState extends State<MarketingPromotionScreen> {
  @override
  Widget build(BuildContext context) {
    double totalWidth = MediaQuery.of(context).size.width;

    return Scaffold(
        drawer: totalWidth < 800
            ? const Drawer(
                width: 250,
                child: AdminMenuList(),
              )
            : null,
        appBar: AppBar(
          title: const Text("Marketing & Promotion"),
        ),
        body: Column(
          children: [
            ListTile(
              leading: const Icon(Icons.local_offer),
              title: const Text('Manage Coupons'),
              subtitle: const Text('Company coupons here'),
              trailing: const Icon(Icons.arrow_forward),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => CouponListScreen(),
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.subscriptions_rounded),
              title: const Text('Marketing Subscription'),
              trailing: const Icon(Icons.arrow_forward),
              onTap: () {
                Get.to(MarketingSubscriptionScreen());
              },
            ),
          ],
        ));
  }
}
