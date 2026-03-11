import 'package:turf/screens/user/supercoin/supercoin_main_Screen.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:turf/theme/theme_handler.dart';
import 'package:turf/widgets/scaffold_gradient.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class ClaimSupercoinGuideScreen extends StatelessWidget {
  const ClaimSupercoinGuideScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final List<String> steps = [
      'Go to the Profile Page.',
      'Tap on "Claim Supercoin".',
      'You will see a list of plans like 25, 50, 100...',
      'Click on your preferred plan.',
      'A bottom sheet will open showing the amount and coin details.',
      'Click on "Proceed to Pay".',
      'After completing the payment, coins will be added to your balance.',
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'How to Claim Supercoins',
          style: CustomTextStyle.titleMedium(context).copyWith(
            fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
      ),
      body: Column(
        children: [
          // Buy Super Coin Button
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: () {
                  // Navigate to SupercoinMainScreen
                  Get.to(() => const SupercoinMainScreen());
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: ThemeHandler.aprimaryColorWithAlpha(context),
                  foregroundColor: Theme.of(context).colorScheme.onPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                  elevation: 4,
                  shadowColor: ThemeHandler.aprimaryColorWithAlpha(context)
                      .withOpacity(0.3),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.shopping_cart_checkout,
                      color: Theme.of(context).colorScheme.onPrimary,
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'Buy Super Coins',
                      style: CustomTextStyle.titleMedium(context).copyWith(
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.onPrimary,
                        fontSize: 18,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Divider
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Divider(
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.3),
              thickness: 1,
            ),
          ),

          // Guide Title
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text(
              'Step-by-Step Guide',
              style: CustomTextStyle.titleLarge(context).copyWith(
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ),

          // Steps List
          Expanded(
            child: Center(
              child: Container(
                decoration: BoxDecoration(gradient: scaffoldGradient(context)),
                width: MediaQuery.of(context).size.width,
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: CustomPaint(
                  painter: StepLinePainter(steps.length),
                  child: ListView.builder(
                    itemCount: steps.length,
                    itemBuilder: (context, index) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(
                            vertical: 16, horizontal: 10),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Column(
                              children: [
                                CircleAvatar(
                                  radius: 20,
                                  backgroundColor: Colors.purple.shade100,
                                  child: Text(
                                    '${index + 1}',
                                    style: CustomTextStyle.titleMedium(context)
                                        .copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: Colors.deepPurple,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                    color: ThemeHandler.aprimaryColorWithAlpha(
                                        context),
                                    borderRadius: const BorderRadius.all(
                                        Radius.circular(18))),
                                child: Text(
                                  steps[index],
                                  style: CustomTextStyle.titleMedium(context)
                                      .copyWith(
                                    fontWeight: FontWeight.bold,
                                    color:
                                        Theme.of(context).colorScheme.onSurface,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class StepLinePainter extends CustomPainter {
  final int stepCount;

  StepLinePainter(this.stepCount);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.purple.shade200
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    double circleSpacing = 120.0;
    double x = 30;

    for (int i = 0; i < stepCount - 2; i++) {
      double y1 = circleSpacing * i + 20;
      double y2 = circleSpacing * (i + 1) + 30;
      canvas.drawLine(Offset(x, y1), Offset(x, y2), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
