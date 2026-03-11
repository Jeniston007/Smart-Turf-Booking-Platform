import 'package:turf/screens/owner/analysis_module/controllers/analysis_turf_handler.dart';
import 'package:turf/theme/app_color.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class MainContainer extends StatelessWidget {
  const MainContainer({super.key});

  @override
  Widget build(BuildContext context) {
    return GetBuilder<TrufRevenueAndCustomerAnalysisController>(
        builder: (controller) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(30),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "Overview",
                  style: CustomTextStyle.titleMedium(context).copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Container(
                  height: 40,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.tertiary3,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: controller.selectedRange.value,
                      icon: Icon(Icons.arrow_drop_down,
                          color: Theme.of(context).colorScheme.onSurface),
                      style: const TextStyle(fontSize: 12),
                      dropdownColor: Theme.of(context).colorScheme.surface,
                      items: ['This Month', 'Last 2 Months', 'Last 3 Months']
                          .map((String value) => DropdownMenuItem<String>(
                                value: value,
                                child: Text(
                                  value,
                                  style: TextStyle(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface),
                                ),
                              ))
                          .toList(),
                      onChanged: (newValue) {
                        controller.selectedRange.value = newValue!;
                        controller.analyzeRevenueAndCustomers();
                      },
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),

            // Grid
            GridView.count(
              shrinkWrap: true,
              crossAxisCount: 2,
              mainAxisSpacing: 16,
              crossAxisSpacing: 16,
              childAspectRatio: 0.9,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                BoxContainerComponent(
                  title: "Revenue this",
                  subTitle: "month",
                  amount:
                      "₹${controller.currentMonthRevenue.value.toStringAsFixed(2)}",
                  percentage: controller.revenueChangePercentage.value
                      .toStringAsFixed(0),
                ),
                BoxContainerComponent(
                  title: "Customers past => this",
                  subTitle: "Month",
                  amount:
                      '${controller.pastMonthCustomerCount.value.toStringAsFixed(0)} => ${controller.currentMonthCustomerCount.value.toString()}',
                  percentage: controller.customerChangePercentage.value
                      .toStringAsFixed(0),
                ),
                BoxContainerComponent(
                  title: "Last month revenue After",
                  subTitle: "month",
                  amount:
                      "₹${controller.pastMonthRevenue.value.toStringAsFixed(2)}",
                  percentage: '',
                ),
                BoxContainerComponent(
                  title: "Expected revenue for",
                  subTitle: controller.predictedValue['month'] ?? "-",
                  amount:
                      "₹${(controller.predictedValue['revenue'] as num? ?? 0).toStringAsFixed(2)}",
                  percentage: '',
                ),
              ],
            ),
          ],
        ),
      );
    });
  }
}

class BoxContainerComponent extends StatelessWidget {
  final String title;
  final String subTitle;
  final String amount;
  final String percentage;

  const BoxContainerComponent({
    super.key,
    required this.title,
    required this.subTitle,
    required this.amount,
    required this.percentage,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.tertiary3,
        borderRadius: BorderRadius.circular(25),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(amount,
              style: CustomTextStyle.titleMedium(context).copyWith(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              )),
          const SizedBox(height: 4),
          percentage != ''
              ? double.tryParse(percentage) != null
                  ? double.parse(percentage) == 100
                      ? const Text(
                          "↑ 100%+",
                          style: TextStyle(color: Colors.greenAccent),
                        )
                      : double.parse(percentage) >= 0
                          ? Text(
                              "↑ $percentage%",
                              style: const TextStyle(color: Colors.greenAccent),
                            )
                          : Text(
                              "↓ ${percentage.replaceFirst('-', '')}%",
                              style: const TextStyle(color: Colors.redAccent),
                            )
                  : const SizedBox()
              : const SizedBox(),
          Text(
            title,
            style: CustomTextStyle.titleSmall(context).copyWith(
              color: Colors.white,
              // fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            subTitle,
            style: CustomTextStyle.titleSmall(context).copyWith(
              color: Colors.white,
              //fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
