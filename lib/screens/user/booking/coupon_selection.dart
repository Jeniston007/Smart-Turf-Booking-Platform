import 'package:turf/screens/admin/templates/coupon_template.dart';
import 'package:turf/screens/user/booking/controller_coupon.dart';
import 'package:turf/theme/app_color.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:turf/widgets/back_button.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class CouponSelectionScreen extends StatefulWidget {
  const CouponSelectionScreen({super.key});

  @override
  State<CouponSelectionScreen> createState() => _CouponSelectionScreenState();
}

class _CouponSelectionScreenState extends State<CouponSelectionScreen> {
  late CouponController controller;
  @override
  void initState() {
    super.initState();
    controller = Get.put(CouponController(context));
  }

  @override
  Widget build(BuildContext context) {
    print("This is rebuild and has been called");
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.tertiary3,
        leading: const BackButtonWidget(color: Colors.white),
        title: Text(
          'Select Coupons',
          style: CustomTextStyle.titleMedium(context).copyWith(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          Obx(() => DropdownButton<String>(
                value: controller.selectedFilter.value,
                icon: const Icon(Icons.arrow_drop_down, color: Colors.white),
                elevation: 2,
                underline: Container(height: 0),
                borderRadius: BorderRadius.circular(10),
                // Fixed alignment with selectedItemBuilder
                selectedItemBuilder: (BuildContext context) {
                  return ['All', 'Flat', 'Discount'].map<Widget>((String item) {
                    return Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        item,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    );
                  }).toList();
                },
                dropdownColor: Theme.of(context).colorScheme.onSecondary,
                items: [
                  DropdownMenuItem(
                    value: 'All',
                    child: Text(
                      'All',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                  ),
                  DropdownMenuItem(
                    value: 'Flat',
                    child: Text(
                      'Flat',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                  ),
                  DropdownMenuItem(
                    value: 'Discount',
                    child: Text(
                      'Discount',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                  ),
                ],
                onChanged: (value) {
                  if (value != null) {
                    controller.selectedFilter.value = value;
                  }
                },
              )),
        ],
      ),
      body: Obx(() {
        var filtered = controller.filteredCoupons;
        return ListView.builder(
          scrollDirection: Axis.vertical,
          padding: const EdgeInsets.all(8),
          itemCount: filtered.length,
          itemBuilder: (context, index) {
            return couponCardComponent(filtered[index]);
          },
        );
      }),
    );
  }

  Widget couponCardComponent(Coupon currentCoupon) {
    return Obx(() {
      bool isSelected = controller.selectedCoupons.contains(currentCoupon);

      // All coupons are now selectable - no disabling
      bool canSelect = true;

      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4.0, vertical: 4.0),
        child: Container(
          width: 220,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected
                  ? Colors.green
                  : Theme.of(context).colorScheme.primary.withOpacity(0.5),
            ),
            color: isSelected
                ? Colors.green.withAlpha(30)
                : Theme.of(context).colorScheme.surface,
            boxShadow: [
              BoxShadow(
                color: Theme.of(context).colorScheme.shadow.withOpacity(0.1),
                spreadRadius: 1,
                blurRadius: 6,
                offset: const Offset(0, 2),
              )
            ],
          ),
          child: Stack(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Material(
                  color: isSelected
                      ? Colors.green.withAlpha(30)
                      : Theme.of(context).colorScheme.surfaceContainerHigh,
                  child: InkWell(
                    onTap: () {
                      controller.toggleSelection(currentCoupon);
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.all(12.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            currentCoupon.couponName.toUpperCase(),
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: isSelected
                                      ? Colors.green
                                      : Theme.of(context).colorScheme.primary,
                                ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            currentCoupon.type == "Flat"
                                ? 'Flat ₹${currentCoupon.discount} OFF'
                                : 'Flat ${currentCoupon.discount}% OFF',
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color:
                                      Theme.of(context).colorScheme.onSurface,
                                ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                isSelected ? "Selected" : "Tap to Apply",
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: isSelected
                                          ? Colors.green
                                          : Theme.of(context)
                                              .colorScheme
                                              .onSurface,
                                    ),
                              ),
                              Icon(
                                Icons.discount_rounded,
                                size: 28,
                                color: isSelected
                                    ? Colors.green
                                    : Theme.of(context).colorScheme.primary,
                              ),
                            ],
                          )
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              currentCoupon.isCompany
                  ? Positioned(
                      top: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.deepPurple,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          "Platform",
                          style:
                              Theme.of(context).textTheme.labelSmall?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                        ),
                      ),
                    )
                  : const SizedBox.shrink()
            ],
          ),
        ),
      );
    });
  }
}
