import 'package:turf/theme/app_text_theme.dart';
import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';

class CouponAppliedSuccessfulScreen extends StatefulWidget {
  const CouponAppliedSuccessfulScreen(
      {super.key, required this.isCoupon, required this.couponCode});

  final bool isCoupon;
  final String couponCode;

  @override
  State<CouponAppliedSuccessfulScreen> createState() =>
      _CouponAppliedSuccessfulScreenState();
}

class _CouponAppliedSuccessfulScreenState
    extends State<CouponAppliedSuccessfulScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 700),
      vsync: this,
    );
    _scaleAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.bounceOut,
    );
    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeIn,
    );
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final String couponAction = widget.isCoupon ? 'Created' : 'Updated';

    return Scaffold(
      appBar: AppBar(),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            FadeTransition(
              opacity: _fadeAnimation,
              child: ScaleTransition(
                scale: _scaleAnimation,
                child: Stack(children: [
                  Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(100),
                      color: Theme.of(context).colorScheme.surfaceContainer,
                    ),
                  ),
                  Positioned(
                    top: 20,
                    left: 20,
                    child: Container(
                      width: 70,
                      height: 70,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(100),
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(
                    width: 100,
                    height: 100,
                    child: Icon(
                      FluentIcons.checkmark_circle_24_filled,
                      color: Color.fromARGB(255, 79, 210, 83),
                      size: 100,
                    ),
                  ),
                ]),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Coupon $couponAction',
              style: CustomTextStyle.bodyMedium(context).copyWith(
                color: Theme.of(context).colorScheme.onSurface,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              'Successfully',
              style: CustomTextStyle.bodyMedium(context).copyWith(
                color: Theme.of(context).colorScheme.onSurface,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              '#${widget.couponCode}',
              style: CustomTextStyle.bodyMedium(context).copyWith(
                color: Theme.of(context).colorScheme.onSurface,
              ),
            )
          ],
        ),
      ),
    );
  }
}
