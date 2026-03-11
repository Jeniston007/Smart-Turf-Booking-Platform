import 'package:turf/theme/app_text_theme.dart';
import 'package:turf/widgets/back_button.dart';
import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';

class PrizesDetailsScreen extends StatefulWidget {
  const PrizesDetailsScreen({super.key});

  @override
  State<PrizesDetailsScreen> createState() => _PrizesDetailsScreenState();
}

class _PrizesDetailsScreenState extends State<PrizesDetailsScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
        bottomNavigationBar: Container(
          height: 70,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainer,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "Starting from \n ₹1000",
                  style: CustomTextStyle.labelLarge(context).copyWith(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontWeight: FontWeight.bold),
                ),
                GestureDetector(
                  onTap: () {},
                  child: Container(
                    height: 30,
                    width: 99,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: const Color.fromARGB(255, 100, 29, 175),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Text(
                      "Book now",
                      style: CustomTextStyle.labelLarge(context).copyWith(
                          color: Theme.of(context).colorScheme.onSurface,
                          fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        appBar: AppBar(
          leading: const BackButtonWidget(),
          title: Text(
            "Prizes & Details",
            style: CustomTextStyle.bodyLarge(context).copyWith(
              color: Theme.of(context).colorScheme.onSurface,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        body: Padding(
            padding: const EdgeInsets.all(25.0),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                "Prizes",
                style: CustomTextStyle.titleMedium(context).copyWith(
                  color: Theme.of(context).colorScheme.onSurface,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              Column(
                spacing: 15,
                children: [
                  _buildPrizeRow("1st Prize", "₹ 50,000"),
                  const Divider(color: Colors.grey),
                  _buildPrizeRow("2st Prize", "₹ 20,000"),
                  const Divider(color: Colors.grey),
                  _buildPrizeRow(
                      "3st Prize", "₹ 10,000"), // Keeping typo as shown
                  const Divider(color: Colors.grey),
                ],
              ),
              const SizedBox(height: 20),
              Text(
                "Total Prize Money",
                style: CustomTextStyle.titleMedium(context).copyWith(
                  color: Theme.of(context).colorScheme.onSurface,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 20),
              GestureDetector(
                onTap: () {},
                child: Container(
                  height: 38,
                  width: double.infinity,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceContainer,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Text(
                    "₹ 2,00,000",
                    style: CustomTextStyle.labelLarge(context).copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(
                height: 25,
              ),
              GestureDetector(
                onTap: () {},
                child: Container(
                  height: 38,
                  width: double.infinity,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: const Color.fromARGB(255, 100, 29, 175),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Text(
                    "Book Your Team",
                    style: CustomTextStyle.labelLarge(context).copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(
                height: 40,
              ),
              Text(
                "Build & Book\nYour team with up!",
                style: CustomTextStyle.labelLarge(context).copyWith(
                  color: Theme.of(context).colorScheme.onSurface,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ])));
  }

  Widget _buildPrizeRow(String title, String amount) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: CustomTextStyle.labelLarge(context).copyWith(
            color: Theme.of(context).colorScheme.onSurface,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          amount,
          style: CustomTextStyle.labelLarge(context).copyWith(
            color: Theme.of(context).colorScheme.onSurface,
            fontWeight: FontWeight.bold,
          ),
        ),
        const Icon(
          FluentIcons.trophy_24_regular,
          color: Colors.amber,
          size: 35,
        ),
      ],
    );
  }
}
