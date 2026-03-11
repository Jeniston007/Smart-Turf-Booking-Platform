import 'package:turf/components/loading_progress_indicator.dart';
import 'package:turf/screens/owner/analysis_module/controllers/coupon_owner_handler.dart';
import 'package:turf/screens/owner/turf_coupon/own_tcoupon_add_screen.dart';
import 'package:turf/screens/owner/turf_coupon/own_tcoupon_listing_screen.dart';
import 'package:turf/theme/app_color.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:turf/theme/gradiant_elevated_button.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class OwnerCouponCard extends StatelessWidget {
  final DocumentSnapshot turfId;

  const OwnerCouponCard({super.key, required this.turfId});

  @override
  Widget build(BuildContext context) {
    OwnerCouponHandlerController controller =
        Get.put(OwnerCouponHandlerController());

    // Fetch on build
    controller.fetchCouponsByTurfId(turfId.id);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceDim,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Coupon Creation',
                style: CustomTextStyle.bodyMedium(context).copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontWeight: FontWeight.bold),
              ),
              GradientButton(
                onPressed: () {
                  Get.to(() => AddUpdateOwnerTurfCouponScreen(docId: turfId));
                },
                widget: const Text(
                  '+ Create a coupon',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          Text(
            'Your Coupons',
            style: CustomTextStyle.bodyMedium(context).copyWith(
                color: Theme.of(context).colorScheme.onSurface,
                fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),

          // Coupon Box
          Obx(() {
            final list = controller.couponList;
            if (controller.isLoading.value) {
              return const Center(child: LoadingProgressIndicator());
            } else if (list.isEmpty) {
              return Text(
                "No coupons",
                style: CustomTextStyle.bodyMedium(context).copyWith(
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              );
            }

            final coupon = list.first;

            return Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceDim,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  Text(
                    "${coupon.discount.toInt()}%",
                    style: CustomTextStyle.bodyMedium(context).copyWith(
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  Text(
                    "off",
                    style: CustomTextStyle.bodyMedium(context).copyWith(
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  Text(
                    "on",
                    style: CustomTextStyle.bodyMedium(context).copyWith(
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  Text(
                    coupon.type,
                    style: CustomTextStyle.bodyMedium(context).copyWith(
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
            );
          }),

          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () {
                Get.to(() => OwnerCouponListScreen(docId: turfId));
              },
              child: Text(
                "Show all",
                style: CustomTextStyle.bodyMedium(context).copyWith(
                  color: AppColors.tertiary3,
                ),
              ),
            ),
          )
        ],
      ),
    );
  }
}
